-- Neighbourly: feed posts, comments and likes
-- A post is visible to people whose discovery radius covers the author's coarse point.
-- Clients never read posts.geo_lat / geo_lng: the feed view returns distance only.

-- ---------------------------------------------------------------------------
-- posts
-- ---------------------------------------------------------------------------
create table public.posts (
  id            uuid primary key default gen_random_uuid(),
  author_id     uuid not null references public.users (id) on delete cascade,
  kind          text not null default 'update' check (kind in ('update', 'tip', 'recommendation')),
  body          text not null check (char_length(body) between 1 and 500),
  media_paths   text[] not null default '{}' check (cardinality(media_paths) <= 4),
  geo_lat       numeric(6, 3),                    -- copied from the author at insert (trigger below)
  geo_lng       numeric(6, 3),
  like_count    integer not null default 0 check (like_count >= 0),
  comment_count integer not null default 0 check (comment_count >= 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz
);

create index posts_feed_idx on public.posts (created_at desc, id) where deleted_at is null;
create index posts_geo_idx on public.posts (geo_lat, geo_lng);
create index posts_author_idx on public.posts (author_id, created_at desc);

create trigger posts_set_updated_at
  before update on public.posts
  for each row execute function public.set_updated_at();

-- Location is never taken from the client: the author's stored coarse point is copied in.
create or replace function public.set_post_location()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lat numeric;
  v_lng numeric;
begin
  select p.loc_lat, p.loc_lng into v_lat, v_lng
  from public.user_profiles p
  where p.user_id = new.author_id;
  if v_lat is null or v_lng is null then
    raise exception 'set your location before posting'
      using errcode = 'check_violation';
  end if;
  new.geo_lat := v_lat;
  new.geo_lng := v_lng;
  return new;
end;
$$;

create trigger posts_set_location
  before insert on public.posts
  for each row execute function public.set_post_location();

-- ---------------------------------------------------------------------------
-- post_comments (one reply level via parent_id)
-- ---------------------------------------------------------------------------
create table public.post_comments (
  id          uuid primary key default gen_random_uuid(),
  post_id     uuid not null references public.posts (id) on delete cascade,
  author_id   uuid not null references public.users (id) on delete cascade,
  parent_id   uuid references public.post_comments (id) on delete cascade,
  body        text not null check (char_length(body) between 1 and 300),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

create index post_comments_post_idx on public.post_comments (post_id, created_at, id);

create trigger post_comments_set_updated_at
  before update on public.post_comments
  for each row execute function public.set_updated_at();

-- Replies must point at a top-level comment on the same post.
create or replace function public.check_comment_parent()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.parent_id is not null and not exists (
    select 1 from public.post_comments c
    where c.id = new.parent_id
      and c.post_id = new.post_id
      and c.parent_id is null
  ) then
    raise exception 'reply must target a top-level comment on the same post'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger post_comments_check_parent
  before insert on public.post_comments
  for each row execute function public.check_comment_parent();

-- ---------------------------------------------------------------------------
-- post_likes
-- ---------------------------------------------------------------------------
create table public.post_likes (
  post_id    uuid not null references public.posts (id) on delete cascade,
  user_id    uuid not null references public.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create index post_likes_user_idx on public.post_likes (user_id);

-- ---------------------------------------------------------------------------
-- Visibility helper. Reads coordinates inside the database; callers get a boolean.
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
           or public.within_my_radius(p.geo_lat, p.geo_lng))
  );
$$;

revoke execute on function public.can_view_post(uuid) from public, anon;
grant execute on function public.can_view_post(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Counters: maintained by triggers, never written by clients.
-- ---------------------------------------------------------------------------
create or replace function public.sync_post_like_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.posts set like_count = like_count + 1 where id = new.post_id;
  else
    update public.posts set like_count = greatest(like_count - 1, 0) where id = old.post_id;
  end if;
  return null;
end;
$$;

create trigger post_likes_count
  after insert or delete on public.post_likes
  for each row execute function public.sync_post_like_count();

create or replace function public.sync_post_comment_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.posts set comment_count = comment_count + 1 where id = new.post_id;
  elsif old.deleted_at is null and new.deleted_at is not null then
    update public.posts set comment_count = greatest(comment_count - 1, 0) where id = new.post_id;
  end if;
  return null;
end;
$$;

create trigger post_comments_count_insert
  after insert on public.post_comments
  for each row execute function public.sync_post_comment_count();

create trigger post_comments_count_delete
  after update of deleted_at on public.post_comments
  for each row execute function public.sync_post_comment_count();

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.posts         enable row level security;
alter table public.post_comments enable row level security;
alter table public.post_likes    enable row level security;

-- posts: authors manage their own rows directly. Other people's posts are read
-- only through feed_posts (below), which applies the radius rule.
create policy posts_select_own on public.posts
  for select to authenticated
  using (author_id = (select auth.uid()));

create policy posts_insert_own on public.posts
  for insert to authenticated
  with check (author_id = (select auth.uid()));

create policy posts_update_own on public.posts
  for update to authenticated
  using (author_id = (select auth.uid()))
  with check (author_id = (select auth.uid()));
-- No delete policy: posts are soft-deleted via deleted_at.

revoke all on public.posts from authenticated;
grant select (id, author_id, kind, body, media_paths, like_count, comment_count, created_at, updated_at, deleted_at)
  on public.posts to authenticated;
grant insert (author_id, kind, body, media_paths) on public.posts to authenticated;
grant update (kind, body, media_paths, deleted_at) on public.posts to authenticated;

-- post_comments: read and write only where the parent post is visible to the caller.
create policy post_comments_select_visible on public.post_comments
  for select to authenticated
  using (public.can_view_post(post_id));

create policy post_comments_insert_visible on public.post_comments
  for insert to authenticated
  with check (author_id = (select auth.uid()) and public.can_view_post(post_id));

create policy post_comments_update_own on public.post_comments
  for update to authenticated
  using (author_id = (select auth.uid()))
  with check (author_id = (select auth.uid()));

revoke all on public.post_comments from authenticated;
grant select (id, post_id, author_id, parent_id, body, created_at, updated_at, deleted_at)
  on public.post_comments to authenticated;
grant insert (post_id, author_id, parent_id, body) on public.post_comments to authenticated;
grant update (body, deleted_at) on public.post_comments to authenticated;

-- post_likes: a user sees and manages only their own likes. Counts come from posts.
create policy post_likes_select_own on public.post_likes
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy post_likes_insert_visible on public.post_likes
  for insert to authenticated
  with check (user_id = (select auth.uid()) and public.can_view_post(post_id));

create policy post_likes_delete_own on public.post_likes
  for delete to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.post_likes from authenticated;
grant select, insert, delete on public.post_likes to authenticated;

-- ---------------------------------------------------------------------------
-- feed_posts: what the app reads. Owner-run view, so it can use the radius rule
-- and omit coordinates. Returns only visible posts, with distance rounded to 0.1 km.
-- ---------------------------------------------------------------------------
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
    public.distance_from_me(p.geo_lat, p.geo_lng) as distance_km
  from public.posts p
  where p.deleted_at is null
    and (p.author_id = (select auth.uid())
         or public.within_my_radius(p.geo_lat, p.geo_lng));

revoke all on public.feed_posts from public, anon;
grant select on public.feed_posts to authenticated;
