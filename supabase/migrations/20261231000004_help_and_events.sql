-- Neighbourly: help requests and events
-- Same rules as posts: seen by people whose radius covers the author's coarse point and
-- who have no block with the author. People already taking part keep seeing them.
-- Exact addresses are optional and only reach the chosen helper or the people going.

-- ---------------------------------------------------------------------------
-- help_requests and the offers to help
-- ---------------------------------------------------------------------------
create table public.help_requests (
  id           uuid primary key default gen_random_uuid(),
  author_id    uuid not null default auth.uid() references public.users (id) on delete cascade,
  title        text not null check (char_length(title) between 1 and 80),
  category     text not null check (category in
                 ('Tools & DIY', 'Moving help', 'Plants & pets', 'Recommendations', 'Household help')),
  body         text not null check (char_length(body) between 1 and 500),
  media_paths  text[] not null default '{}' check (cardinality(media_paths) <= 4),
  -- The app cannot read dates like 'infinity', and one such row would break every list with it.
  preferred_at timestamptz check (preferred_at between '2020-01-01 00:00+00' and '2100-01-01 00:00+00'),
  status       text not null default 'open' check (status in ('open', 'resolved')),
  helper_id    uuid,                                       -- the chosen helper
  address      text check (char_length(address) between 1 and 200),  -- for the chosen helper only
  thanked      boolean not null default false,
  geo_lat      numeric(6, 3),
  geo_lng      numeric(6, 3),
  created_at   timestamptz not null default now(),
  deleted_at   timestamptz,
  check (private.owns_paths(author_id, media_paths))
);
create index help_requests_open_idx on public.help_requests (created_at desc)
  where deleted_at is null and status = 'open';
create index help_requests_author_idx on public.help_requests (author_id);
create index help_requests_helper_idx on public.help_requests (helper_id);
create index help_requests_media_idx on public.help_requests using gin (media_paths);

create table public.help_responses (
  request_id uuid not null references public.help_requests (id) on delete cascade,
  helper_id  uuid not null default auth.uid() references public.users (id) on delete cascade,
  message    text not null check (char_length(message) between 1 and 280),
  created_at timestamptz not null default now(),
  primary key (request_id, helper_id)
);
create index help_responses_helper_idx on public.help_responses (helper_id);

-- Only someone who offered can be chosen. Whether an offer is accepted or closed follows
-- from help_requests.helper_id, so it cannot disagree with it. Taking an offer back
-- opens the request to the others again.
alter table public.help_requests add constraint help_requests_helper_offered
  foreign key (id, helper_id) references public.help_responses (request_id, helper_id)
  on delete set null (helper_id);

create trigger help_requests_set_location
  before insert on public.help_requests
  for each row execute function public.set_post_location();

create function public.check_help_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.status = 'resolved' and (
       new.status <> 'resolved'
       -- It becomes null when the helper's account is deleted.
       or (new.helper_id is not null and new.helper_id is distinct from old.helper_id)) then
    raise exception 'this request is resolved' using errcode = 'check_violation';
  end if;
  -- Kept no longer than somebody needs it.
  if new.helper_id is null or new.status = 'resolved' or new.deleted_at is not null then
    new.address := null;
  end if;
  return new;
end;
$$;
create trigger help_requests_check_update
  before update on public.help_requests
  for each row execute function public.check_help_update();

-- ---------------------------------------------------------------------------
-- events, the people taking part, and the discussion
-- ---------------------------------------------------------------------------
create table public.events (
  id          uuid primary key default gen_random_uuid(),
  author_id   uuid not null default auth.uid() references public.users (id) on delete cascade,
  title       text not null check (char_length(title) between 1 and 80),
  body        text not null check (char_length(body) between 1 and 500),
  area        text not null check (char_length(area) between 1 and 120),    -- shown to everyone
  address     text check (char_length(address) between 1 and 200),          -- for people going only
  cover_path  text,
  starts_at   timestamptz not null,
  place_limit integer not null check (place_limit between 2 and 1000),
  status      text not null default 'scheduled' check (status in ('scheduled', 'cancelled')),
  geo_lat     numeric(6, 3),
  geo_lng     numeric(6, 3),
  created_at  timestamptz not null default now(),
  check (cover_path is null or private.owns_paths(author_id, array[cover_path]))
);
create index events_starts_idx on public.events (starts_at);
create index events_author_idx on public.events (author_id);
create index events_cover_idx on public.events (cover_path);

-- The first place_limit people are going, the rest are waiting in this order. When someone
-- leaves, the next one moves up without anything being written, and two people cannot
-- take the same last place.
create table public.event_participants (
  event_id   uuid not null references public.events (id) on delete cascade,
  user_id    uuid not null default auth.uid() references public.users (id) on delete cascade,
  created_at timestamptz not null default clock_timestamp(),
  primary key (event_id, user_id)
);
create index event_participants_order_idx on public.event_participants (event_id, created_at, user_id);
create index event_participants_user_idx on public.event_participants (user_id);

create table public.event_comments (
  id         uuid primary key default gen_random_uuid(),
  event_id   uuid not null references public.events (id) on delete cascade,
  author_id  uuid not null default auth.uid() references public.users (id) on delete cascade,
  body       text not null check (char_length(body) between 1 and 300),
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index event_comments_event_idx on public.event_comments (event_id, created_at);

create trigger events_set_location
  before insert on public.events
  for each row execute function public.set_post_location();

create function public.check_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and (old.status = 'cancelled' or old.starts_at <= now()) then
    raise exception 'this event is over' using errcode = 'check_violation';
  end if;
  if (tg_op = 'INSERT' or new.starts_at <> old.starts_at)
     and not (new.starts_at > now() and new.starts_at < now() + interval '2 years') then
    raise exception 'an event starts in the next two years' using errcode = 'check_violation';
  end if;
  if tg_op = 'UPDATE' and new.place_limit < old.place_limit and new.place_limit <
     (select count(*) from public.event_participants p where p.event_id = new.id) then
    raise exception 'more people are going already' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger events_check
  before insert or update on public.events
  for each row execute function public.check_event();

create function public.add_host()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.event_participants (event_id, user_id) values (new.id, new.author_id);
  return null;
end;
$$;
create trigger events_add_host
  after insert on public.events
  for each row execute function public.add_host();

-- ---------------------------------------------------------------------------
-- Who sees what. In the private schema, like can_see_author.
-- ---------------------------------------------------------------------------
create function private.can_view_help(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.help_requests h
    where h.id = p_id
      and h.deleted_at is null
      and (h.author_id = (select auth.uid())
           or ((public.within_my_radius(h.geo_lat, h.geo_lng)
                or exists (select 1 from public.help_responses r
                           where r.request_id = h.id and r.helper_id = (select auth.uid())))
               and private.can_see_author(h.author_id)))
  );
$$;

create function private.can_view_event(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.events e
    where e.id = p_id
      and (e.author_id = (select auth.uid())
           or ((public.within_my_radius(e.geo_lat, e.geo_lng)
                or exists (select 1 from public.event_participants p
                           where p.event_id = e.id and p.user_id = (select auth.uid())))
               and private.can_see_author(e.author_id)))
  );
$$;

create function private.can_offer(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_view_help(p_id) and exists (
    select 1 from public.help_requests h
    where h.id = p_id and h.status = 'open' and h.helper_id is null
      and h.author_id <> (select auth.uid())
  );
$$;

create function private.help_is_open(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.help_requests h where h.id = p_id and h.status = 'open');
$$;

create function private.can_join(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_view_event(p_id) and exists (
    select 1 from public.events e
    where e.id = p_id and e.status = 'scheduled' and e.starts_at > now()
  );
$$;

revoke execute on function private.can_view_help(uuid), private.can_view_event(uuid),
  private.can_offer(uuid), private.help_is_open(uuid), private.can_join(uuid) from public, anon;
grant execute on function private.can_view_help(uuid), private.can_view_event(uuid),
  private.can_offer(uuid), private.help_is_open(uuid), private.can_join(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS and grants. People read their own rows here and everything else in the views
-- below. The address, the place and who joined when are never readable in a table.
-- ---------------------------------------------------------------------------
alter table public.help_requests      enable row level security;
alter table public.help_responses     enable row level security;
alter table public.events             enable row level security;
alter table public.event_participants enable row level security;
alter table public.event_comments     enable row level security;

create policy help_requests_select_own on public.help_requests
  for select to authenticated using (author_id = (select auth.uid()));
create policy help_requests_insert_own on public.help_requests
  for insert to authenticated with check (author_id = (select auth.uid()));
create policy help_requests_update_own on public.help_requests
  for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));

create policy help_responses_select_own on public.help_responses
  for select to authenticated using (helper_id = (select auth.uid()));
create policy help_responses_insert_own on public.help_responses
  for insert to authenticated
  with check (helper_id = (select auth.uid()) and private.can_offer(request_id));
create policy help_responses_delete_own on public.help_responses
  for delete to authenticated
  using (helper_id = (select auth.uid()) and private.help_is_open(request_id));

create policy events_select_own on public.events
  for select to authenticated using (author_id = (select auth.uid()));
create policy events_insert_own on public.events
  for insert to authenticated with check (author_id = (select auth.uid()));
create policy events_update_own on public.events
  for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));

create policy event_participants_select_own on public.event_participants
  for select to authenticated using (user_id = (select auth.uid()));
create policy event_participants_insert_own on public.event_participants
  for insert to authenticated
  with check (user_id = (select auth.uid()) and private.can_join(event_id));
create policy event_participants_delete_own on public.event_participants
  for delete to authenticated using (user_id = (select auth.uid()));

create policy event_comments_select_own on public.event_comments
  for select to authenticated using (author_id = (select auth.uid()));
create policy event_comments_insert_visible on public.event_comments
  for insert to authenticated
  with check (author_id = (select auth.uid()) and private.can_view_event(event_id));
create policy event_comments_update_own on public.event_comments
  for update to authenticated
  using (author_id = (select auth.uid())) with check (author_id = (select auth.uid()));

revoke all on public.help_requests, public.help_responses, public.events,
  public.event_participants, public.event_comments from anon, authenticated;

grant select (id, author_id) on public.help_requests to authenticated;
grant insert (title, category, body, media_paths, preferred_at) on public.help_requests to authenticated;
grant update (status, helper_id, address, thanked, deleted_at) on public.help_requests to authenticated;

grant select (request_id, helper_id) on public.help_responses to authenticated;
grant insert (request_id, message) on public.help_responses to authenticated;
grant delete on public.help_responses to authenticated;

grant select (id, author_id) on public.events to authenticated;
grant insert (title, body, area, address, cover_path, starts_at, place_limit) on public.events to authenticated;
grant update (title, area, address, starts_at, place_limit, status) on public.events to authenticated;

grant select (event_id, user_id) on public.event_participants to authenticated;
grant insert (event_id) on public.event_participants to authenticated;
grant delete on public.event_participants to authenticated;

grant select (id, author_id) on public.event_comments to authenticated;
grant insert (event_id, body) on public.event_comments to authenticated;
grant update (deleted_at) on public.event_comments to authenticated;

-- ---------------------------------------------------------------------------
-- What the app reads. Owner-run views, so no coordinates and only the addresses
-- the caller may have.
-- ---------------------------------------------------------------------------
create view public.nearby_help as
  select
    h.id, h.author_id, h.title, h.category, h.body, h.media_paths, h.preferred_at,
    h.status, h.helper_id, h.thanked, h.created_at,
    case when (select auth.uid()) in (h.author_id, h.helper_id) then h.address end as address,
    case when h.author_id = (select auth.uid()) then 0
         else greatest(public.distance_from_me(h.geo_lat, h.geo_lng), 0.1)
    end as distance_km,
    a.display_name as author_name,
    a.avatar_path as author_avatar,
    a.created_at as author_since,
    (select count(*) from public.help_responses r where r.request_id = h.id)::integer as response_count,
    exists (select 1 from public.help_responses r
            where r.request_id = h.id and r.helper_id = (select auth.uid())) as offered
  from public.help_requests h
  join public.user_profiles a on a.user_id = h.author_id
  where private.can_view_help(h.id);

create view public.help_offers as
  select r.request_id, r.helper_id, r.message, r.created_at,
         a.display_name as helper_name,
         a.avatar_path as helper_avatar
  from public.help_responses r
  join public.user_profiles a on a.user_id = r.helper_id
  where private.can_view_help(r.request_id)
    and (r.helper_id = (select auth.uid()) or private.can_see_author(r.helper_id));

create view public.nearby_events as
  select
    e.id, e.author_id, e.title, e.body, e.area, e.cover_path, e.starts_at, e.place_limit,
    e.status, e.created_at,
    case when e.author_id = (select auth.uid()) or p.my_place between 1 and e.place_limit
         then e.address end as address,
    case when e.author_id = (select auth.uid()) then 0
         else greatest(public.distance_from_me(e.geo_lat, e.geo_lng), 0.1)
    end as distance_km,
    a.display_name as author_name,
    least(p.people, e.place_limit)::integer as going_count,
    -- 1 is first. Above place_limit is waiting, 0 is not taking part.
    p.my_place::integer as my_place
  from public.events e
  join public.user_profiles a on a.user_id = e.author_id
  left join public.event_participants mine
    on mine.event_id = e.id and mine.user_id = (select auth.uid())
  cross join lateral (
    select count(*) as people,
           count(*) filter (where (x.created_at, x.user_id) <= (mine.created_at, mine.user_id)) as my_place
    from public.event_participants x where x.event_id = e.id
  ) p
  where private.can_view_event(e.id);

-- People going. Those who turned off "Show my events to neighbours" appear to the host only.
create view public.event_people as
  select x.event_id, x.user_id, x.place, a.display_name as name, a.avatar_path as avatar
  from (
    select p.event_id, p.user_id,
           row_number() over (partition by p.event_id order by p.created_at, p.user_id)::integer as place
    from public.event_participants p
  ) x
  join public.events e on e.id = x.event_id
  join public.user_profiles a on a.user_id = x.user_id
  where x.place <= e.place_limit
    and private.can_view_event(x.event_id)
    and (x.user_id = (select auth.uid())
         or (private.can_see_author(x.user_id)
             and (e.author_id in ((select auth.uid()), x.user_id)
                  -- Not a cast to boolean: people write this value themselves, and text
                  -- that is not a boolean would make the list fail for everyone.
                  or a.privacy_settings -> 'show_events_rsvp' is distinct from 'false'::jsonb)));

create view public.event_discussion as
  select c.id, c.event_id, c.author_id, c.body, c.created_at, a.display_name as author_name
  from public.event_comments c
  join public.user_profiles a on a.user_id = c.author_id
  where c.deleted_at is null
    and private.can_view_event(c.event_id)
    and (c.author_id = (select auth.uid()) or private.can_see_author(c.author_id));

revoke all on public.nearby_help, public.help_offers, public.nearby_events,
  public.event_people, public.event_discussion from public, anon, authenticated;
grant select on public.nearby_help, public.help_offers, public.nearby_events,
  public.event_people, public.event_discussion to authenticated;

-- ---------------------------------------------------------------------------
-- Photos and reports also cover help requests and events
-- ---------------------------------------------------------------------------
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
  );
$$;

alter table public.reports drop constraint reports_target_type_check;
alter table public.reports add constraint reports_target_type_check
  check (target_type in ('post', 'comment', 'user', 'help', 'event'));
