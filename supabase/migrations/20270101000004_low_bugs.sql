-- The low bugs of docs/BUG_REPORT.md: blocks, text nobody can see, things sent at the same
-- moment, photos of reported posts, and long names.

-- ---------------------------------------------------------------------------
-- Muting: refusing it told people that they were blocked.
-- ---------------------------------------------------------------------------
alter policy user_mutes_own on public.user_mutes with check (muter_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Blocks cover reviews, and what the other one writes into an order.
-- ---------------------------------------------------------------------------
create or replace view public.provider_reviews as
  select r.order_id, o.provider_id, o.title, c.display_name as customer_name, r.stars, r.body, r.reply, r.created_at
  from public.service_reviews r
  join public.service_orders o on o.id = r.order_id
  join public.user_profiles c on c.user_id = o.customer_id
  join public.user_profiles p on p.user_id = o.provider_id
  where private.can_see_author(o.customer_id)
    and (o.provider_id = (select auth.uid())
         or ((p.privacy_settings -> 'show_rating') is distinct from 'false'::jsonb
             and exists (select 1 from public.service_listings l
                         where l.provider_id = o.provider_id and private.can_view_service(l.id))));

-- Only for the one who blocked. The other one would otherwise learn about it here.
create or replace view public.my_orders as
  select o.id, o.listing_id, o.title, o.note, o.preferred_day, o.preferred_part, o.status, o.amount,
         case when o.provider_id = (select auth.uid()) or not b.blocked then o.included end as included,
         o.quotes, o.quoted_at + interval '7 days' as quote_until, o.scheduled_at,
         -- It was given with the last step.
         case when not b.blocked
                or (select h.actor_id from public.service_order_history h
                    where h.order_id = o.id order by h.id desc limit 1) = (select auth.uid())
              then o.reason end as reason,
         o.created_at, o.changed_at, o.provider_id = (select auth.uid()) as selling,
         x.user_id as other_id, x.display_name as other_name, x.avatar_path as other_avatar, x.neighbourhood as other_area,
         r.stars, r.body as review,
         case when o.provider_id = (select auth.uid()) or not b.blocked then r.reply end as reply,
         (select jsonb_agg(jsonb_build_object('status', h.status, 'at', h.created_at, 'mine', h.actor_id = (select auth.uid()))
                           order by h.id)
          from public.service_order_history h where h.order_id = o.id) as steps,
         case when o.customer_id = (select auth.uid()) then x.work_days end as work_days
  from public.service_orders o
  join public.user_profiles x
    on x.user_id = case when o.provider_id = (select auth.uid()) then o.customer_id else o.provider_id end
  cross join lateral (select exists (select 1 from public.user_blocks u
                                     where u.blocker_id = (select auth.uid()) and u.blocked_id = x.user_id) as blocked) b
  left join public.service_reviews r
    on r.order_id = o.id and (o.customer_id = (select auth.uid()) or not b.blocked)
  where (select auth.uid()) in (o.customer_id, o.provider_id);

-- ---------------------------------------------------------------------------
-- Text needs something that can be seen. The app has the same list, see core/data/text.dart.
-- ---------------------------------------------------------------------------
create function private.has_text(p_text text) returns boolean
language sql immutable set search_path = '' as $$
  select p_text ~ ('[^\s\u0001-\u0020\u007F-\u00A0\u00AD\u034F\u061C\u115F\u1160\u1680\u17B4\u17B5\u180B-\u180F'
    || '\u2000-\u200F\u2028-\u202F\u205F-\u206F\u2800\u3000\u3164\uFE00-\uFE0F\uFEFF\uFFA0\U000E0000-\U000E0FFF]');
$$;
revoke execute on function private.has_text(text) from public, anon;
grant execute on function private.has_text(text) to authenticated;

alter table public.posts
  add constraint posts_body_seen check (private.has_text(body));
alter table public.post_comments
  add constraint post_comments_body_seen check (private.has_text(body));
alter table public.help_requests
  add constraint help_requests_title_seen check (private.has_text(title)),
  add constraint help_requests_body_seen check (private.has_text(body)),
  add constraint help_requests_address_seen check (private.has_text(address));
alter table public.help_responses
  add constraint help_responses_message_seen check (private.has_text(message));
alter table public.events
  add constraint events_title_seen check (private.has_text(title)),
  add constraint events_body_seen check (private.has_text(body)),
  add constraint events_area_seen check (private.has_text(area)),
  add constraint events_address_seen check (private.has_text(address));
alter table public.event_comments
  add constraint event_comments_body_seen check (private.has_text(body));
alter table public.messages
  add constraint messages_body_seen check (private.has_text(body));
alter table public.service_listings
  add constraint service_listings_title_seen check (private.has_text(title)),
  add constraint service_listings_body_seen check (private.has_text(body));
alter table public.service_orders
  add constraint service_orders_note_seen check (private.has_text(note)),
  add constraint service_orders_included_seen check (private.has_text(included)),
  add constraint service_orders_reason_seen check (private.has_text(reason));
alter table public.service_reviews
  add constraint service_reviews_body_seen check (private.has_text(body)),
  add constraint service_reviews_reply_seen check (private.has_text(reply));
alter table public.user_profiles
  add constraint user_profiles_full_name_seen check (private.has_text(full_name));

-- ---------------------------------------------------------------------------
-- Names: whatever sign-up sends, cut to what fits.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION private.set_shown_name()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  words text[];
begin
  -- Sign-up only fills in display_name.
  new.full_name := coalesce(new.full_name, new.display_name);
  words := regexp_split_to_array(btrim(new.full_name), '\s+');
  new.display_name := case
    -- Compared as jsonb: people write this value themselves, and a cast could fail.
    when new.privacy_settings -> 'show_full_name' = 'true'::jsonb or cardinality(words) = 1
      then new.full_name
    else left(words[1], 76) || ' ' || upper(left(words[cardinality(words)], 1)) || '.'
  end;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.users (id) values (new.id);
  insert into public.user_profiles (user_id, display_name)
  values (
    new.id,
    left(case
      when private.has_text(new.raw_user_meta_data ->> 'display_name') then btrim(new.raw_user_meta_data ->> 'display_name')
      when private.has_text(split_part(new.email, '@', 1)) then split_part(new.email, '@', 1)
      else 'Neighbour'
    end, 80)
  );
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.take_sign_up_name()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  update public.user_profiles
  set full_name = left(btrim(new.raw_user_meta_data ->> 'display_name'), 80)
  where user_id = new.id and private.has_text(new.raw_user_meta_data ->> 'display_name');
  return new;
end;
$function$;

-- ---------------------------------------------------------------------------
-- The same thing sent several times at the same moment.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.request_service(p_id uuid, p_listing uuid, p_day date, p_part text, p_price integer, p_note text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  me uuid := auth.uid();
  l public.service_listings;
begin
  -- One at a time: the same request again waits for the first, and many at once would all
  -- see a count below the limit.
  perform 1 from public.users u where u.id = me for no key update;
  if exists (select 1 from public.service_orders o where o.id = p_id and o.customer_id = me) then
    return; -- got through the first time
  end if;
  select * into l from public.service_listings x
  where x.id = p_listing and x.active and x.provider_id <> me and private.can_view_service(x.id);
  if not found then
    raise exception 'this service is not available' using errcode = 'insufficient_privilege';
  end if;
  -- The order takes the price of the service, so it must be the one the customer saw.
  if p_price is distinct from l.price then
    raise exception 'the price has changed' using errcode = 'object_not_in_prerequisite_state';
  end if;
  -- A day of slack, because it can be another day where the customer is.
  if p_day not between current_date - 1 and current_date + 366
     or not exists (select 1 from public.user_profiles p
                    where p.user_id = l.provider_id and extract(isodow from p_day) = any (p.work_days)) then
    raise exception 'not a working day' using errcode = 'check_violation';
  end if;
  if (select count(*) from public.service_orders o
      where o.customer_id = me and o.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'too many requests today' using errcode = 'PT429';
  end if;
  insert into public.service_orders
    (id, listing_id, provider_id, customer_id, title, note, preferred_day, preferred_part, amount)
  values (p_id, l.id, l.provider_id, me, l.title, p_note, p_day, p_part, l.price);
  perform private.tell(array[l.provider_id], 'requested', 'order', p_id, me);
end;
$function$;

CREATE OR REPLACE FUNCTION public.reply_to_review(p_order uuid, p_text text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  buyer uuid;
begin
  if p_text is null then
    raise exception 'write something' using errcode = 'check_violation';
  end if;
  -- The second of two at once waits here, and then finds the first reply.
  update public.service_reviews r set reply = p_text
  from public.service_orders o
  where r.order_id = p_order and r.reply is null and o.id = r.order_id and o.provider_id = auth.uid()
  returning o.customer_id into buyer;
  if not found then
    raise exception 'there is nothing to answer' using errcode = 'object_not_in_prerequisite_state';
  end if;
  -- Makes the other phone load the order again.
  update public.service_orders set changed_at = now() where id = p_order;
  perform private.tell(array[buyer], 'replied', 'order', p_order, auth.uid());
end;
$function$;

-- ---------------------------------------------------------------------------
-- Reports: one open report per person and thing, and the photos stay to be looked at.
-- ---------------------------------------------------------------------------
-- Copies made so far are closed; the first one stays open.
update public.reports r set status = 'dismissed'
where r.status = 'open' and exists (
  select 1 from public.reports f
  where f.status = 'open' and f.reporter_id = r.reporter_id and f.target_type = r.target_type and f.target_id = r.target_id
    and (f.created_at, f.id) < (r.created_at, r.id));
create unique index reports_open_once on public.reports (reporter_id, target_type, target_id) where status = 'open';

-- Gone with the account, because its posts are gone then.
create function private.reported_photo(p_path text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.reports r
    where r.status = 'open' and (r.target_type, r.target_id) in (
      select 'post', p.id from public.posts p where p.media_paths @> array[p_path]
      union all select 'help', h.id from public.help_requests h where h.media_paths @> array[p_path]
      union all select 'event', e.id from public.events e where e.cover_path = p_path
      union all select 'service', l.id from public.service_listings l where l.media_paths @> array[p_path]));
$$;
revoke execute on function private.reported_photo(text) from public, anon;
grant execute on function private.reported_photo(text) to authenticated;

alter policy photos_delete_own on storage.objects using (
  bucket_id = 'photos'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and not private.reported_photo(name));

-- Neither by taking it out of the post.
create function private.keep_reported_photos() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.reports r where r.target_type = 'post' and r.target_id = old.id and r.status = 'open') then
    raise exception 'the photos of this post stay for now' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
revoke execute on function private.keep_reported_photos() from public, anon, authenticated;
create trigger posts_keep_reported_photos before update of media_paths on public.posts
  for each row when (old.media_paths is distinct from new.media_paths) execute function private.keep_reported_photos();

-- The app deletes the last photos right after the account.
CREATE OR REPLACE FUNCTION public.delete_my_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
               and (storage.foldername(o.name))[1] = auth.uid()::text
               and not private.reported_photo(o.name)) then
    raise exception 'delete your photos first' using errcode = 'object_in_use';
  end if;
  delete from auth.users where id = auth.uid();
end;
$function$;
