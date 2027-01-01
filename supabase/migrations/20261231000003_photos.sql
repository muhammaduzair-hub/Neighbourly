-- Neighbourly: photos on posts and profiles
-- One private bucket. A photo can be seen by whoever can see the post or person it is on.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 3 * 1024 * 1024, array['image/jpeg']);

-- ---------------------------------------------------------------------------
-- Files are <owner id>/<name>.jpg. Posts and profiles may only point at files of
-- their own author. Otherwise a post could be used to open someone else's photo.
-- ---------------------------------------------------------------------------
create function private.owns_paths(p_owner uuid, p_paths text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(bool_and(x ~ ('^' || p_owner || '/[A-Za-z0-9_-]+\.jpg$')), true)
     and count(*) = count(x)
  from unnest(p_paths) x;
$$;
revoke execute on function private.owns_paths(uuid, text[]) from public, anon;
grant execute on function private.owns_paths(uuid, text[]) to authenticated;

alter table public.posts add constraint posts_media_paths_own
  check (private.owns_paths(author_id, media_paths));
alter table public.user_profiles add constraint user_profiles_avatar_path_own
  check (avatar_path is null or private.owns_paths(user_id, array[avatar_path]));

create index posts_media_idx on public.posts using gin (media_paths);
create index user_profiles_avatar_idx on public.user_profiles (avatar_path);

-- The 24-hour limit covers photos too.
drop trigger posts_check_edit on public.posts;
create trigger posts_check_edit
  before update of body, media_paths on public.posts
  for each row
  when (old.body is distinct from new.body or old.media_paths is distinct from new.media_paths)
  execute function public.check_post_edit();

-- ---------------------------------------------------------------------------
-- Access to the files
-- ---------------------------------------------------------------------------
create function private.can_see_photo(p_path text)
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
  );
$$;
revoke execute on function private.can_see_photo(text) from public, anon;
grant execute on function private.can_see_photo(text) to authenticated;

create policy photos_select on storage.objects
  for select to authenticated
  using (bucket_id = 'photos'
         and ((storage.foldername(name))[1] = (select auth.uid())::text
              or private.can_see_photo(name)));

create policy photos_insert_own on storage.objects
  for insert to authenticated
  with check (bucket_id = 'photos'
              and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy photos_delete_own on storage.objects
  for delete to authenticated
  using (bucket_id = 'photos'
         and (storage.foldername(name))[1] = (select auth.uid())::text);
-- No update policy: a new photo gets a new name, so a shown photo never changes.

-- ---------------------------------------------------------------------------
-- The feed also gives the author's picture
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
    case when p.author_id = (select auth.uid()) then 0
         else greatest(public.distance_from_me(p.geo_lat, p.geo_lng), 0.1)
    end as distance_km,
    p.edited_at,
    a.display_name as author_name,
    exists (
      select 1 from public.post_likes l
      where l.post_id = p.id and l.user_id = (select auth.uid())
    ) as liked,
    a.avatar_path as author_avatar
  from public.posts p
  join public.user_profiles a on a.user_id = p.author_id
  where p.deleted_at is null
    and (p.author_id = (select auth.uid())
         or (public.within_my_radius(p.geo_lat, p.geo_lng)
             and private.can_see_author(p.author_id)));
