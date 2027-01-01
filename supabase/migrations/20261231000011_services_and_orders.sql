-- Neighbourly: services, orders with quotes, and reviews. Neighbours pay each other directly;
-- no money goes through the app.

-- ---------------------------------------------------------------------------
-- Services. They are offered from where the provider's area is now, so moving moves them.
-- ---------------------------------------------------------------------------
alter table public.user_profiles
  add column work_days smallint[] not null default '{1,2,3,4,5,6,7}' -- 1 is Monday
    check (work_days <@ '{1,2,3,4,5,6,7}'::smallint[]);
grant select (work_days), update (work_days) on public.user_profiles to authenticated;

create table public.service_listings (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid not null default auth.uid() references public.user_profiles (user_id) on delete cascade,
  title text not null check (char_length(title) between 1 and 80),
  category text not null check (category in ('Electrician', 'Plumber', 'Home tutor', 'Mechanic', 'Home chef',
                                             'Cleaning', 'Beautician', 'Freelancer / design')),
  body text not null check (char_length(body) between 1 and 500),
  price integer check (price between 1 and 10000000), -- whole rupees; null: quote on request
  radius_km smallint not null check (radius_km between 1 and 20),
  media_paths text[] not null default '{}' check (cardinality(media_paths) <= 4),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  deleted_at timestamptz,
  check (private.owns_paths(provider_id, media_paths))
);
create index service_listings_provider_idx on public.service_listings (provider_id);
create index service_listings_active_idx on public.service_listings (created_at desc) where active and deleted_at is null;
alter table public.service_listings enable row level security;
create policy service_listings_own on public.service_listings
  for all to authenticated
  using (provider_id = (select auth.uid()))
  with check (provider_id = (select auth.uid())
              and exists (select 1 from public.user_profiles p
                          where p.user_id = (select auth.uid()) and p.loc_lat is not null));
revoke all on public.service_listings from anon, authenticated;
grant select (id, provider_id),
      insert (title, category, body, price, radius_km, media_paths, active),
      update (title, category, body, price, radius_km, active, deleted_at)
  on public.service_listings to authenticated;

-- Seen by people inside their own radius and the one of the service.
create function private.can_view_service(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.service_listings l
    join public.user_profiles p on p.user_id = l.provider_id
    where l.id = p_id and l.deleted_at is null
      and (l.provider_id = (select auth.uid())
           or (l.active
               and public.within_my_radius(p.loc_lat, p.loc_lng)
               and public.distance_from_me(p.loc_lat, p.loc_lng) <= l.radius_km
               and private.can_see_author(l.provider_id))));
$$;
revoke execute on function private.can_view_service(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Orders. Only the functions below write them.
-- ---------------------------------------------------------------------------
create table public.service_orders (
  id uuid primary key, -- chosen by the app, so sending again is harmless
  listing_id uuid references public.service_listings (id) on delete set null,
  provider_id uuid not null references public.user_profiles (user_id) on delete cascade,
  customer_id uuid not null references public.user_profiles (user_id) on delete cascade,
  title text not null, -- as it was when it was requested
  note text check (char_length(note) between 1 and 500),
  preferred_day date not null,
  preferred_part text not null check (preferred_part in ('morning', 'afternoon', 'evening')),
  status text not null default 'requested'
    check (status in ('requested', 'quoted', 'accepted', 'scheduled', 'in_progress', 'completed', 'reviewed',
                      'declined', 'cancelled')),
  amount integer check (amount between 1 and 10000000), -- whole rupees
  included text check (char_length(included) between 1 and 160),
  quotes smallint not null default 0,
  quoted_at timestamptz,
  scheduled_at timestamptz,
  reason text check (char_length(reason) between 1 and 200), -- for declining or cancelling
  created_at timestamptz not null default now(),
  changed_at timestamptz not null default now(),
  check (customer_id <> provider_id),
  check (status <> 'quoted' or amount is not null)
);
create index service_orders_customer_idx on public.service_orders (customer_id, created_at desc);
create index service_orders_provider_idx on public.service_orders (provider_id, created_at desc);
create index service_orders_listing_idx on public.service_orders (listing_id);
alter table public.service_orders enable row level security;
-- Only needed for live updates; the app reads my_orders.
create policy service_orders_select_party on public.service_orders
  for select to authenticated
  using ((select auth.uid()) in (customer_id, provider_id));
revoke all on public.service_orders from anon, authenticated;
grant select on public.service_orders to authenticated;

-- What happened when, and who did it.
create table public.service_order_history (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.service_orders (id) on delete cascade,
  status text not null,
  actor_id uuid references public.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index service_order_history_order_idx on public.service_order_history (order_id);
create index service_order_history_actor_idx on public.service_order_history (actor_id);
alter table public.service_order_history enable row level security;
revoke all on public.service_order_history from anon, authenticated;

create table public.service_reviews (
  order_id uuid primary key references public.service_orders (id) on delete cascade,
  stars smallint not null check (stars between 1 and 5),
  body text not null check (char_length(body) between 20 and 800),
  hire_again boolean,
  reply text check (char_length(reply) between 1 and 300),
  created_at timestamptz not null default now()
);
alter table public.service_reviews enable row level security;
revoke all on public.service_reviews from anon, authenticated;

create function private.record_order()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.service_order_history (order_id, status, actor_id)
  values (new.id, new.status, auth.uid());
  return null;
end;
$$;
revoke execute on function private.record_order() from public, anon, authenticated;
create trigger service_orders_record_new
  after insert on public.service_orders
  for each row execute function private.record_order();
create trigger service_orders_record_change
  after update on public.service_orders
  for each row when (old.status <> new.status or old.quotes <> new.quotes)
  execute function private.record_order();

alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind in ('comment', 'offer', 'chosen', 'thanked', 'joined', 'place', 'changed', 'cancelled',
                  'requested', 'quoted', 'accepted', 'declined', 'scheduled', 'in_progress', 'completed',
                  'reviewed', 'replied'));
alter table public.notifications drop constraint notifications_item_type_check;
alter table public.notifications add constraint notifications_item_type_check
  check (item_type in ('post', 'help', 'event', 'order'));

create function public.request_service(p_id uuid, p_listing uuid, p_day date, p_part text, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  l public.service_listings;
begin
  if exists (select 1 from public.service_orders o where o.id = p_id and o.customer_id = me) then
    return; -- got through the first time
  end if;
  select * into l from public.service_listings x
  where x.id = p_listing and x.active and x.provider_id <> me and private.can_view_service(x.id);
  if not found then
    raise exception 'this service is not available' using errcode = 'insufficient_privilege';
  end if;
  -- A day of slack, because it can be another day where the customer is.
  if p_day not between current_date - 1 and current_date + 366
     or not exists (select 1 from public.user_profiles p
                    where p.user_id = l.provider_id and extract(isodow from p_day) = any (p.work_days)) then
    raise exception 'not a working day' using errcode = 'check_violation';
  end if;
  -- One at a time, or many at once would all see a count below the limit.
  perform 1 from public.users u where u.id = me for no key update;
  if (select count(*) from public.service_orders o
      where o.customer_id = me and o.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'too many requests today' using errcode = 'PT429';
  end if;
  insert into public.service_orders
    (id, listing_id, provider_id, customer_id, title, note, preferred_day, preferred_part, amount)
  values (p_id, l.id, l.provider_id, me, l.title, p_note, p_day, p_part, l.price);
  perform private.tell(array[l.provider_id], 'requested', 'order', p_id, me);
end;
$$;

-- Every step after the request. Steps that are not possible (any more) change nothing.
create function public.order_act(
  p_order uuid, p_action text, p_amount integer default null, p_text text default null, p_at timestamptz default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  o public.service_orders;
  seller boolean;
  next text;
begin
  select * into o from public.service_orders x
  where x.id = p_order and me in (x.customer_id, x.provider_id) for update;
  if not found then
    raise exception 'not your order' using errcode = 'insufficient_privilege';
  end if;
  seller := o.provider_id = me;
  next := case
    -- A quote can be changed once.
    when p_action = 'quote' and seller and o.status in ('requested', 'quoted') and o.quotes < 2 then 'quoted'
    when p_action = 'accept' and seller and o.status = 'requested' and o.amount is not null then 'accepted'
    -- The customer says which amount, in case the quote changed while they were looking at it.
    when p_action = 'accept' and not seller and o.status = 'quoted' and p_amount = o.amount
         and o.quoted_at > now() - interval '7 days' then 'accepted'
    when p_action = 'decline' and o.status = case when seller then 'requested' else 'quoted' end then 'declined'
    when p_action = 'cancel' and (o.status in ('quoted', 'accepted', 'scheduled')
                                  or (o.status = 'requested' and not seller)) then 'cancelled'
    when p_action = 'schedule' and not seller and o.status = 'accepted'
         and p_at between now() and now() + interval '366 days' then 'scheduled'
    when p_action = 'start' and seller and o.status = 'scheduled' then 'in_progress'
    -- Also when the provider forgot to say that they started.
    when p_action = 'complete' and (o.status = 'in_progress'
                                    or (o.status = 'scheduled' and o.scheduled_at <= now())) then 'completed'
  end;
  if next is null then
    raise exception 'this order has changed' using errcode = 'object_not_in_prerequisite_state';
  end if;
  update public.service_orders x set
    status = next,
    changed_at = now(),
    amount = case when next = 'quoted' then p_amount else x.amount end,
    included = case when next = 'quoted' then p_text else x.included end,
    quotes = x.quotes + (next = 'quoted')::integer,
    quoted_at = case when next = 'quoted' then now() else x.quoted_at end,
    scheduled_at = case when next = 'scheduled' then p_at else x.scheduled_at end,
    reason = case when next in ('declined', 'cancelled') then p_text else x.reason end
  where x.id = o.id;
  perform private.tell(array[case when seller then o.customer_id else o.provider_id end], next, 'order', o.id, me);
end;
$$;

create function public.review_order(p_order uuid, p_stars integer, p_body text, p_again boolean default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  seller uuid;
begin
  update public.service_orders o set status = 'reviewed', changed_at = now()
  where o.id = p_order and o.customer_id = auth.uid() and o.status = 'completed'
  returning o.provider_id into seller;
  if not found then
    raise exception 'this order has changed' using errcode = 'object_not_in_prerequisite_state';
  end if;
  insert into public.service_reviews (order_id, stars, body, hire_again) values (p_order, p_stars, p_body, p_again);
  perform private.tell(array[seller], 'reviewed', 'order', p_order, auth.uid());
end;
$$;

create function public.reply_to_review(p_order uuid, p_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  buyer uuid;
begin
  -- changed_at makes the other phone load the order again.
  update public.service_orders o set changed_at = now()
  where o.id = p_order and o.provider_id = auth.uid()
    and exists (select 1 from public.service_reviews r where r.order_id = o.id and r.reply is null)
  returning o.customer_id into buyer;
  if not found then
    raise exception 'there is nothing to answer' using errcode = 'object_not_in_prerequisite_state';
  end if;
  update public.service_reviews set reply = p_text where order_id = p_order;
  if p_text is null then
    raise exception 'write something' using errcode = 'check_violation';
  end if;
  perform private.tell(array[buyer], 'replied', 'order', p_order, auth.uid());
end;
$$;

revoke execute on function public.request_service(uuid, uuid, date, text, text),
                           public.order_act(uuid, text, integer, text, timestamptz),
                           public.review_order(uuid, integer, text, boolean),
                           public.reply_to_review(uuid, text) from public, anon;
grant execute on function public.request_service(uuid, uuid, date, text, text),
                          public.order_act(uuid, text, integer, text, timestamptz),
                          public.review_order(uuid, integer, text, boolean),
                          public.reply_to_review(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- What the app reads. Ratings are worked out on read, so they cannot drift.
-- ---------------------------------------------------------------------------
-- Reviews of oneself, and of providers with a service one can see. Whoever switched off
-- "Show my rating" shows none.
create view public.provider_reviews as
  select r.order_id, o.provider_id, o.title, c.display_name as customer_name,
         r.stars, r.body, r.reply, r.created_at
  from public.service_reviews r
  join public.service_orders o on o.id = r.order_id
  join public.user_profiles c on c.user_id = o.customer_id
  join public.user_profiles p on p.user_id = o.provider_id
  where o.provider_id = (select auth.uid())
     or (p.privacy_settings -> 'show_rating' is distinct from 'false'::jsonb
         and exists (select 1 from public.service_listings l
                     where l.provider_id = o.provider_id and private.can_view_service(l.id)));

create view public.nearby_services as
  select l.id, l.provider_id, l.title, l.category, l.body, l.price, l.radius_km, l.media_paths, l.active,
         l.created_at,
         p.display_name as provider_name, p.avatar_path as provider_avatar, p.neighbourhood as area, p.work_days,
         case when l.provider_id = (select auth.uid()) then 0::numeric
              else greatest(public.distance_from_me(p.loc_lat, p.loc_lng), 0.1) end as distance_km,
         s.rating, s.reviews,
         case when l.provider_id = (select auth.uid())
              then (select count(*) from public.service_orders o where o.listing_id = l.id)::integer end as requests
  from public.service_listings l
  join public.user_profiles p on p.user_id = l.provider_id
  cross join lateral (
    select round(avg(r.stars), 1) as rating, count(*)::integer as reviews
    from public.service_reviews r join public.service_orders o on o.id = r.order_id
    where o.provider_id = l.provider_id
      and (l.provider_id = (select auth.uid())
           or p.privacy_settings -> 'show_rating' is distinct from 'false'::jsonb)
  ) s
  where private.can_view_service(l.id);

create view public.my_orders as
  select o.id, o.listing_id, o.title, o.note, o.preferred_day, o.preferred_part, o.status, o.amount, o.included,
         o.quotes, o.quoted_at + interval '7 days' as quote_until, o.scheduled_at, o.reason,
         o.created_at, o.changed_at,
         o.provider_id = (select auth.uid()) as selling,
         x.user_id as other_id, x.display_name as other_name, x.avatar_path as other_avatar, x.neighbourhood as other_area,
         r.stars, r.body as review, r.reply,
         (select jsonb_agg(jsonb_build_object('status', h.status, 'at', h.created_at,
                                              'mine', h.actor_id = (select auth.uid())) order by h.id)
          from public.service_order_history h where h.order_id = o.id) as steps
  from public.service_orders o
  join public.user_profiles x
    on x.user_id = case when o.provider_id = (select auth.uid()) then o.customer_id else o.provider_id end
  left join public.service_reviews r on r.order_id = o.id
  where (select auth.uid()) in (o.customer_id, o.provider_id);

revoke all on public.provider_reviews, public.nearby_services, public.my_orders from public, anon, authenticated;
grant select on public.provider_reviews, public.nearby_services, public.my_orders to authenticated;

alter publication supabase_realtime add table public.service_orders;

-- ---------------------------------------------------------------------------
-- What was there before, now also for services and orders
-- ---------------------------------------------------------------------------
alter table public.conversations drop constraint conversations_about_type_check;
alter table public.conversations add constraint conversations_about_type_check
  check (about_type in ('post', 'help', 'event', 'order'));
alter table public.reports drop constraint reports_target_type_check;
alter table public.reports add constraint reports_target_type_check
  check (target_type in ('post', 'comment', 'user', 'help', 'event', 'conversation', 'service', 'review'));

create or replace function private.shared_by(p_person uuid, p_type text, p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case p_type
    when 'post' then public.can_view_post(p_id) and exists (
      select 1 from public.posts p where p.id = p_id and p.author_id = p_person)
    when 'help' then private.can_view_help(p_id) and exists (
      select 1 from public.help_requests h
      where h.id = p_id
        and (h.author_id = p_person
             or (h.author_id = (select auth.uid()) and exists (
                   select 1 from public.help_responses r
                   where r.request_id = h.id and r.helper_id = p_person))))
    when 'event' then private.can_view_event(p_id) and exists (
      select 1 from public.events e where e.id = p_id and e.author_id = p_person)
    -- Both sides of an order can write about it.
    when 'order' then exists (
      select 1 from public.service_orders o
      where o.id = p_id and (o.customer_id, o.provider_id) in
        (((select auth.uid()), p_person), (p_person, (select auth.uid()))))
    else false
  end;
$$;

create or replace function public.send_message(
  p_id uuid,
  p_to uuid,
  p_body text,
  p_about_type text default null,
  p_about_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  chat uuid;
begin
  if me is null or p_to is null or p_to = me
     or not private.can_see_author(me) or not private.can_see_author(p_to) then
    raise exception 'this person cannot be written to' using errcode = 'insufficient_privilege';
  end if;

  select c.id into chat from public.conversations c
  where c.low_id = least(me, p_to) and c.high_id = greatest(me, p_to);

  if private.shared_by(p_to, p_about_type, p_about_id) then
    -- Orders have their own limit, and a busy provider must be able to write to customers.
    if chat is null and p_about_type <> 'order' then
      -- One at a time, or many at once would all see a count below the limit.
      perform 1 from public.users u where u.id = me for no key update;
      if (select count(*) from public.conversations c
          where me in (c.low_id, c.high_id) and c.started_by = me
            and c.created_at > now() - interval '24 hours') >= 10 then
        -- PostgREST answers this code with HTTP status 429.
        raise exception 'too many new conversations today' using errcode = 'PT429';
      end if;
    end if;
    insert into public.conversations as c (low_id, high_id, about_type, about_id, started_by)
    values (least(me, p_to), greatest(me, p_to), p_about_type, p_about_id,
            case when p_about_type <> 'order' then me end)
    on conflict (low_id, high_id) do update
      set about_type = excluded.about_type, about_id = excluded.about_id
    returning c.id into chat;
  end if;
  if chat is null then
    raise exception 'this person cannot be written to' using errcode = 'insufficient_privilege';
  end if;

  insert into public.messages (id, conversation_id, sender_id, body)
  values (p_id, chat, me, p_body)
  on conflict (id) do nothing;
  return chat;
end;
$$;

create or replace view public.my_conversations as
  select
    c.id, c.about_type, c.about_id,
    o.user_id as other_id,
    o.display_name as other_name,
    o.avatar_path as other_avatar,
    case when c.low_id = o.user_id then c.low_read_at else c.high_read_at end as other_read_at,
    case c.about_type
      when 'post' then (select left(p.body, 80) from public.posts p
                        where p.id = c.about_id and p.deleted_at is null)
      when 'help' then (select h.title from public.help_requests h
                        where h.id = c.about_id and h.deleted_at is null)
      when 'order' then (select s.title from public.service_orders s where s.id = c.about_id)
      else (select e.title from public.events e where e.id = c.about_id)
    end as about_title,
    m.id as last_id,
    m.body as last_body,
    m.sender_id as last_sender_id,
    m.created_at as last_at,
    (select count(*) from public.messages u
     where u.conversation_id = c.id
       and u.sender_id = o.user_id
       and u.created_at > coalesce(
             case when c.low_id = o.user_id then c.high_read_at else c.low_read_at end,
             '-infinity'))::integer as unread
  from public.conversations c
  join public.user_profiles o
    on o.user_id = case when c.low_id = (select auth.uid()) then c.high_id else c.low_id end
  cross join lateral (
    select x.id, x.body, x.sender_id, x.created_at
    from public.messages x where x.conversation_id = c.id
    order by x.created_at desc limit 1
  ) m
  where (select auth.uid()) in (c.low_id, c.high_id)
    and private.can_see_author(o.user_id);


create or replace view public.my_activity as
  select n.id, n.kind, n.item_type, n.item_id, n.read, n.created_at,
         a.display_name as actor_name,
         i.title,
         i.author_id = n.recipient_id as mine
  from public.notifications n
  left join public.user_profiles a on a.user_id = n.actor_id
  cross join lateral (
    select left(p.body, 80) as title, p.author_id from public.posts p
      where n.item_type = 'post' and p.id = n.item_id and public.can_view_post(p.id)
    union all
    select h.title, h.author_id from public.help_requests h
      where n.item_type = 'help' and h.id = n.item_id and private.can_view_help(h.id)
    union all
    select e.title, e.author_id from public.events e
      where n.item_type = 'event' and e.id = n.item_id and private.can_view_event(e.id)
    union all
    select o.title, o.provider_id from public.service_orders o
      where n.item_type = 'order' and o.id = n.item_id
  ) i
  where n.recipient_id = (select auth.uid())
    and (n.actor_id is null or private.can_see_author(n.actor_id))
    -- Still true: not after a comment is deleted, an offer taken back or an event left.
    and (n.item_type = 'order' or case n.kind
      when 'comment' then
        exists (select 1 from public.post_comments c
                where c.post_id = n.item_id and c.author_id = n.actor_id and c.deleted_at is null)
        or exists (select 1 from public.event_comments c
                   where c.event_id = n.item_id and c.author_id = n.actor_id and c.deleted_at is null)
      when 'offer' then
        exists (select 1 from public.help_responses r
                where r.request_id = n.item_id and r.helper_id = n.actor_id)
      when 'joined' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.actor_id)
      when 'place' then
        exists (select 1 from public.nearby_events e
                where e.id = n.item_id and e.my_place between 1 and e.place_limit)
      when 'changed' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.recipient_id)
      when 'cancelled' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.recipient_id)
      else  -- chosen, thanked
        exists (select 1 from public.help_requests h
                where h.id = n.item_id and h.helper_id = n.recipient_id)
    end);


create or replace function private.can_see_photo(p_path text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.posts p
    where p.media_paths @> array[p_path] and public.can_view_post(p.id)
  ) or exists (
    select 1 from public.user_profiles a
    where a.avatar_path = p_path and private.can_see_author(a.user_id)
  ) or exists (
    select 1 from public.help_requests h
    where h.media_paths @> array[p_path] and private.can_view_help(h.id)
  ) or exists (
    select 1 from public.events e
    where e.cover_path = p_path and private.can_view_event(e.id)
  ) or exists (
    select 1 from public.service_listings l
    where l.media_paths @> array[p_path] and private.can_view_service(l.id)
  );
$$;

create or replace function public.my_unused_photos()
returns setof text
language sql
stable
security definer
set search_path = ''
as $$
  select o.name from storage.objects o
  where o.bucket_id = 'photos'
    and (storage.foldername(o.name))[1] = auth.uid()::text
    and o.created_at < now() - interval '1 day'
    and not exists (select 1 from public.user_profiles p
                    where p.user_id = auth.uid() and p.avatar_path = o.name)
    and not exists (select 1 from public.events e
                    where e.author_id = auth.uid() and e.cover_path = o.name)
    and not exists (select 1 from public.posts p
                    where p.author_id = auth.uid() and p.media_paths @> array[o.name]
                      and (p.deleted_at is null
                           or exists (select 1 from public.reports r
                                      where r.target_type = 'post' and r.target_id = p.id and r.status = 'open')))
    and not exists (select 1 from public.help_requests h
                    where h.author_id = auth.uid() and h.media_paths @> array[o.name]
                      and (h.deleted_at is null
                           or exists (select 1 from public.reports r
                                      where r.target_type = 'help' and r.target_id = h.id and r.status = 'open')))
    and not exists (select 1 from public.service_listings l
                    where l.provider_id = auth.uid() and l.media_paths @> array[o.name]
                      and (l.deleted_at is null
                           or exists (select 1 from public.reports r
                                      where r.target_type = 'service' and r.target_id = l.id and r.status = 'open')))
  limit 100;
$$;

-- An order that both sides count on has to be finished or cancelled first.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.service_orders o
             where auth.uid() in (o.customer_id, o.provider_id)
               and o.status in ('accepted', 'scheduled', 'in_progress')) then
    raise exception 'close your orders first' using errcode = 'PT409';
  end if;
  -- Files can only be deleted through the Storage API. Without this check they would
  -- stay behind with nobody left who may remove them.
  if exists (select 1 from storage.objects o
             where o.bucket_id = 'photos'
               and (storage.foldername(o.name))[1] = auth.uid()::text) then
    raise exception 'delete your photos first' using errcode = 'object_in_use';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

create or replace function public.export_my_data()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select private.export_base() || jsonb_build_object(
    'saved_posts', (select coalesce(jsonb_agg(jsonb_build_object('post', f.body, 'saved_at', s.created_at)
                                              order by s.created_at), '[]')
                    from public.saved_posts s left join public.feed_posts f on f.id = s.post_id
                    where s.user_id = auth.uid()),
    'muted_people', (select coalesce(jsonb_agg(jsonb_build_object('name', p.display_name, 'until', m.until)
                                               order by m.created_at), '[]')
                     from public.user_mutes m join public.user_profiles p on p.user_id = m.muted_id
                     where m.muter_id = auth.uid()),
    'services', (select coalesce(jsonb_agg(to_jsonb(l) - 'provider_id' order by l.created_at), '[]')
                 from public.service_listings l where l.provider_id = auth.uid()),
    'orders', (select coalesce(jsonb_agg(to_jsonb(o) - 'other_id' - 'other_avatar' order by o.created_at), '[]')
               from public.my_orders o));
$$;
