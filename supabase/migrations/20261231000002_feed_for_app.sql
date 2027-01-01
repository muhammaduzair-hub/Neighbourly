-- Neighbourly: what the app needs to show the feed
-- Neighbourhood name, edited posts, blocks, reports, and author names in the feed.

-- ---------------------------------------------------------------------------
-- Profile: neighbourhood name, shown to others like the city
-- ---------------------------------------------------------------------------
alter table public.user_profiles
  add column neighbourhood text check (neighbourhood is null or char_length(neighbourhood) <= 120);
grant select (neighbourhood), update (neighbourhood) on public.user_profiles to authenticated;

-- ---------------------------------------------------------------------------
-- Posts: the text can be edited for 24 hours. updated_at also moves on likes,
-- so edits have their own time.
-- ---------------------------------------------------------------------------
alter table public.posts add column edited_at timestamptz;
grant select (edited_at) on public.posts to authenticated;

create or replace function public.check_post_edit()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.created_at < now() - interval '24 hours' then
    raise exception 'posts can be edited for 24 hours'
      using errcode = 'check_violation';
  end if;
  new.edited_at := now();
  return new;
end;
$$;

create trigger posts_check_edit
  before update of body on public.posts
  for each row when (old.body is distinct from new.body)
  execute function public.check_post_edit();

alter table public.post_comments drop constraint post_comments_body_check;
alter table public.post_comments add constraint post_comments_body_check
  check (char_length(body) between 1 and 500);

-- ---------------------------------------------------------------------------
-- user_blocks: hides both people from each other
-- ---------------------------------------------------------------------------
create table public.user_blocks (
  blocker_id uuid not null default auth.uid() references public.users (id) on delete cascade,
  blocked_id uuid not null references public.user_profiles (user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index user_blocks_blocked_idx on public.user_blocks (blocked_id);

alter table public.user_blocks enable row level security;
create policy user_blocks_own on public.user_blocks
  for all to authenticated
  using (blocker_id = (select auth.uid()))
  with check (blocker_id = (select auth.uid()));

revoke all on public.user_blocks from anon, authenticated;
grant select, delete on public.user_blocks to authenticated;
grant insert (blocked_id) on public.user_blocks to authenticated;

-- True when the author can be shown to the caller: active, and no block either way.
-- Security definer, so nobody learns from user_blocks who blocked them.
create schema private;
create function private.can_see_author(p_author_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.users u
    where u.id = p_author_id and u.status = 'active'
  ) and not exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = (select auth.uid()) and b.blocked_id = p_author_id)
       or (b.blocker_id = p_author_id and b.blocked_id = (select auth.uid()))
  );
$$;
-- Called directly it would answer "has this person blocked me?". The views need it to be
-- executable by the caller, so it lives in a schema that callers and the API cannot reach.
revoke all on schema private from public, anon, authenticated;
revoke execute on function private.can_see_author(uuid) from public, anon;
grant execute on function private.can_see_author(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- reports: written by users, read by moderators (service role) only
-- ---------------------------------------------------------------------------
create table public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references public.users (id) on delete cascade,
  target_type text not null check (target_type in ('post', 'comment', 'user')),
  target_id   uuid not null,
  reason      text not null check (reason in ('spam', 'harassment', 'unsafe', 'other')),
  status      text not null default 'open' check (status in ('open', 'actioned', 'dismissed')),
  created_at  timestamptz not null default now()
);
create index reports_status_idx on public.reports (status, created_at);

alter table public.reports enable row level security;
create policy reports_insert_own on public.reports
  for insert to authenticated
  with check (reporter_id = (select auth.uid()));

revoke all on public.reports from anon, authenticated;
grant insert (target_type, target_id, reason) on public.reports to authenticated;

-- ---------------------------------------------------------------------------
-- Feed and comments as the app reads them
-- ---------------------------------------------------------------------------
create or replace function public.can_view_post(p_post_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.posts p
    where p.id = p_post_id
      and p.deleted_at is null
      and (p.author_id = (select auth.uid())
           or (public.within_my_radius(p.geo_lat, p.geo_lng)
               and private.can_see_author(p.author_id)))
  );
$$;

-- Distances of others start at 0.1 km, so "0 km" never points at a neighbour's door.
create or replace view public.feed_posts as
  select
    p.id,
    p.author_id,
    p.kind,
    p.body,
    p.media_paths,
    p.like_count,
    p.comment_count,
    p.created_at,
    p.updated_at,
    case when p.author_id = (select auth.uid()) then 0
         else greatest(public.distance_from_me(p.geo_lat, p.geo_lng), 0.1)
    end as distance_km,
    p.edited_at,
    a.display_name as author_name,
    exists (
      select 1 from public.post_likes l
      where l.post_id = p.id and l.user_id = (select auth.uid())
    ) as liked
  from public.posts p
  join public.user_profiles a on a.user_id = p.author_id
  where p.deleted_at is null
    and (p.author_id = (select auth.uid())
         or (public.within_my_radius(p.geo_lat, p.geo_lng)
             and private.can_see_author(p.author_id)));

revoke all on public.feed_posts from public, anon, authenticated;
grant select on public.feed_posts to authenticated;

create view public.feed_comments as
  select c.id, c.post_id, c.author_id, c.parent_id, c.body, c.created_at,
         a.display_name as author_name
  from public.post_comments c
  join public.user_profiles a on a.user_id = c.author_id
  where c.deleted_at is null
    and public.can_view_post(c.post_id)
    and (c.author_id = (select auth.uid()) or private.can_see_author(c.author_id));

revoke all on public.feed_comments from public, anon, authenticated;
grant select on public.feed_comments to authenticated;

-- The table itself also returned deleted comments of others. They now read the view.
drop policy post_comments_select_visible on public.post_comments;
create policy post_comments_select_own on public.post_comments
  for select to authenticated
  using (author_id = (select auth.uid()));
