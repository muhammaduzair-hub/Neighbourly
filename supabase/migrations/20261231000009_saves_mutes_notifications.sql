-- Neighbourly: saved posts, muted people, notification switches, photo files nobody uses

-- ---------------------------------------------------------------------------
-- Saved posts
-- ---------------------------------------------------------------------------
create table public.saved_posts (
  user_id uuid not null default auth.uid() references public.users (id) on delete cascade,
  post_id uuid not null references public.posts (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);
create index saved_posts_post_idx on public.saved_posts (post_id);
alter table public.saved_posts enable row level security;
create policy saved_posts_select_own on public.saved_posts
  for select to authenticated using (user_id = (select auth.uid()));
create policy saved_posts_insert_visible on public.saved_posts
  for insert to authenticated with check (user_id = (select auth.uid()) and public.can_view_post(post_id));
create policy saved_posts_delete_own on public.saved_posts
  for delete to authenticated using (user_id = (select auth.uid()));
revoke all on public.saved_posts from anon, authenticated;
grant select, delete, insert (post_id) on public.saved_posts to authenticated;

-- The same view with "saved" at the end.
create or replace view public.feed_posts as
  select p.id, p.author_id, p.kind, p.body, p.media_paths, p.like_count, p.comment_count,
         p.created_at, p.updated_at,
         case when p.author_id = (select auth.uid()) then 0::numeric
              else greatest(public.distance_from_me(p.geo_lat, p.geo_lng), 0.1) end as distance_km,
         p.edited_at,
         a.display_name as author_name,
         exists (select 1 from public.post_likes l
                 where l.post_id = p.id and l.user_id = (select auth.uid())) as liked,
         a.avatar_path as author_avatar,
         exists (select 1 from public.saved_posts s
                 where s.post_id = p.id and s.user_id = (select auth.uid())) as saved
  from public.posts p
  join public.user_profiles a on a.user_id = p.author_id
  where p.deleted_at is null
    and (p.author_id = (select auth.uid())
         or (public.within_my_radius(p.geo_lat, p.geo_lng) and private.can_see_author(p.author_id)));

-- ---------------------------------------------------------------------------
-- Muted people: nothing they do shows up in the activity list. They are not told.
-- ---------------------------------------------------------------------------
create table public.user_mutes (
  muter_id uuid not null default auth.uid() references public.users (id) on delete cascade,
  muted_id uuid not null references public.users (id) on delete cascade,
  until timestamptz, -- null: until it is taken back
  created_at timestamptz not null default now(),
  primary key (muter_id, muted_id),
  check (muter_id <> muted_id)
);
create index user_mutes_muted_idx on public.user_mutes (muted_id);
alter table public.user_mutes enable row level security;
create policy user_mutes_own on public.user_mutes
  for all to authenticated
  using (muter_id = (select auth.uid()))
  with check (muter_id = (select auth.uid()) and private.can_see_author(muted_id));
revoke all on public.user_mutes from anon, authenticated;
grant select, delete, insert (muted_id, until), update (muted_id, until) on public.user_mutes to authenticated;

-- ---------------------------------------------------------------------------
-- Notification switches: {"post": false} means no news about posts. Missing means on.
-- ---------------------------------------------------------------------------
alter table public.user_profiles
  add column notification_settings jsonb not null default '{}'
    check (jsonb_typeof(notification_settings) = 'object');
grant update (notification_settings) on public.user_profiles to authenticated;

create or replace function private.tell(
  p_to uuid[], p_kind text, p_type text, p_item uuid, p_actor uuid default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications as n (recipient_id, actor_id, kind, item_type, item_id)
  select p.user_id, p_actor, p_kind, p_type, p_item
  from public.user_profiles p
  where p.user_id = any (p_to)
    and p.user_id is distinct from p_actor
    and p.notification_settings -> p_type is distinct from 'false'::jsonb
    and not exists (select 1 from public.user_mutes m
                    where m.muter_id = p.user_id and m.muted_id = p_actor
                      and (m.until is null or m.until > now()))
  on conflict (recipient_id, kind, item_id, actor_id) do update
    set read = false, created_at = excluded.created_at;
$$;

drop function public.my_profile_private();
create function public.my_profile_private()
returns table (
  user_id uuid,
  full_name text,
  contact_preferences jsonb,
  privacy_settings jsonb,
  notification_settings jsonb,
  loc_lat numeric,
  loc_lng numeric,
  discovery_radius_km numeric
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.user_id, p.full_name, p.contact_preferences, p.privacy_settings, p.notification_settings,
         p.loc_lat, p.loc_lng, p.discovery_radius_km
  from public.user_profiles p
  where p.user_id = (select auth.uid());
$$;
revoke execute on function public.my_profile_private() from public, anon;
grant execute on function public.my_profile_private() to authenticated;

-- The list of muted people shows names, like the block list.
alter policy user_profiles_select_own_and_blocked on public.user_profiles
  using (user_id = (select auth.uid())
         or exists (select 1 from public.user_blocks b
                    where b.blocker_id = (select auth.uid()) and b.blocked_id = user_id)
         or exists (select 1 from public.user_mutes m
                    where m.muter_id = (select auth.uid()) and m.muted_id = user_id));

-- ---------------------------------------------------------------------------
-- Own photo files that nothing shows: of deleted posts, or uploaded for something that was
-- never published. The app deletes them, because the database cannot delete files.
-- A day's wait leaves forms alone that are still open. Photos under an open report stay,
-- so that nobody can delete the evidence.
-- ---------------------------------------------------------------------------
create function public.my_unused_photos()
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
  limit 100;
$$;
revoke execute on function public.my_unused_photos() from public, anon;
grant execute on function public.my_unused_photos() to authenticated;

-- ---------------------------------------------------------------------------
-- "Download my data": wrapped, so the next features only add their part.
-- ---------------------------------------------------------------------------
alter function public.export_my_data() set schema private;
alter function private.export_my_data() rename to export_base;
revoke execute on function private.export_base() from authenticated;
create function public.export_my_data()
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
                     where m.muter_id = auth.uid()));
$$;
revoke execute on function public.export_my_data() from public, anon;
grant execute on function public.export_my_data() to authenticated;
