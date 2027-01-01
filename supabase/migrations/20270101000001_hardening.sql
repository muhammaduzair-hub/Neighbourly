-- Neighbourly: fixes from negative testing (docs/BUG_REPORT.md, 1 to 4 and 7)

-- ---------------------------------------------------------------------------
-- Lists of photos and work days must be flat. The app cannot read a list inside a list,
-- and one such row would break the whole page for every neighbour.
-- posts, help_requests and service_listings all check their photos with this function.
-- ---------------------------------------------------------------------------
create or replace function private.owns_paths(p_owner uuid, p_paths text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(bool_and(x ~ ('^' || p_owner || '/[A-Za-z0-9_-]+\.jpg$')), true)
     and count(*) = count(x)
     and coalesce(array_ndims(p_paths), 1) = 1
  from unnest(p_paths) x;
$$;

alter table public.user_profiles add constraint user_profiles_work_days_flat
  check (coalesce(array_ndims(work_days), 1) = 1 and cardinality(work_days) <= 7);

-- ---------------------------------------------------------------------------
-- Photos of others can be opened, by whoever knows the path from something they see. Listing
-- them would show who has an account, because the folders are user ids. A signed link or a
-- copy would outlive a block.
-- ---------------------------------------------------------------------------
alter policy photos_select on storage.objects
  using (bucket_id = 'photos'
         and ((storage.foldername(name))[1] = (select auth.uid())::text
              or ((select current_setting('storage.operation', true))
                    in ('storage.object.get', 'storage.object.get_authenticated')
                  and private.can_see_photo(name))));

-- ---------------------------------------------------------------------------
-- The lists of blocked and muted people need a name. They used to open the whole profile.
-- ---------------------------------------------------------------------------
create view public.my_hidden_people as
  select 'block' as kind, b.blocked_id as person_id, p.display_name as name,
         null::timestamptz as until, b.created_at
  from public.user_blocks b join public.user_profiles p on p.user_id = b.blocked_id
  where b.blocker_id = (select auth.uid())
  union all
  select 'mute', m.muted_id, p.display_name, m.until, m.created_at
  from public.user_mutes m join public.user_profiles p on p.user_id = m.muted_id
  where m.muter_id = (select auth.uid());
revoke all on public.my_hidden_people from anon, authenticated;
grant select on public.my_hidden_people to authenticated;

alter policy user_profiles_select_own_and_blocked on public.user_profiles
  using (user_id = (select auth.uid()));
alter policy user_profiles_select_own_and_blocked on public.user_profiles
  rename to user_profiles_select_own;

-- ---------------------------------------------------------------------------
-- Distances. Exact ones gave a home away: ask from a few places, and only one point fits.
-- Now they count from the middle of a block of 0.005 degrees (about 500 m), in whole
-- kilometres, rounded up. However often one asks, only the block can be found.
-- Everything that decides who sees what uses the same number, so it cannot tell more.
-- ---------------------------------------------------------------------------
create or replace function public.distance_from_me(p_lat numeric, p_lng numeric)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select case when d is not null then greatest(ceil(d), 1) end -- greatest() skips nulls
  from public.user_profiles p
  cross join lateral public.distance_km(p.loc_lat, p.loc_lng,
                                        round(p_lat / 0.005) * 0.005, round(p_lng / 0.005) * 0.005) d
  where p.user_id = (select auth.uid());
$$;

create or replace function public.within_my_radius(p_lat numeric, p_lng numeric)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select public.distance_from_me(p_lat, p_lng) <= p.discovery_radius_km
    from public.user_profiles p
    where p.user_id = (select auth.uid())
  ), false);
$$;

-- Moving the own area is for people who moved, not for measuring.
alter table public.user_profiles
  add column area_moves smallint not null default 0,
  add column area_moves_since timestamptz;

create function private.count_area_moves()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.area_moves_since is null or new.area_moves_since < now() - interval '24 hours' then
    new.area_moves_since := now();
    new.area_moves := 0;
  end if;
  if new.area_moves >= 5 then
    raise exception 'the area was changed 5 times today' using errcode = 'NB429';
  end if;
  new.area_moves := new.area_moves + 1;
  return new;
end;
$$;
revoke execute on function private.count_area_moves() from public, anon, authenticated;
-- Removing the area does not count, setting it again does.
create trigger user_profiles_count_area_moves
  before update of loc_lat, loc_lng on public.user_profiles
  for each row
  when ((new.loc_lat is not null or new.loc_lng is not null)
        and (old.loc_lat, old.loc_lng) is distinct from (new.loc_lat, new.loc_lng))
  execute function private.count_area_moves();

-- ---------------------------------------------------------------------------
-- New things get their id from the app. When the answer is lost and the app sends it again,
-- the second one is refused instead of published twice.
-- ---------------------------------------------------------------------------
grant insert (id) on public.posts, public.post_comments, public.help_requests, public.events,
                     public.event_comments, public.service_listings to authenticated;

-- ---------------------------------------------------------------------------
-- Supabase keeps the name and password of the first sign-up with an email, even when somebody
-- else typed them. The app saves both again after the code; this takes the name to the profile.
-- ---------------------------------------------------------------------------
create function private.take_sign_up_name()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.user_profiles
  set full_name = btrim(new.raw_user_meta_data ->> 'display_name')
  where user_id = new.id;
  return new;
end;
$$;
revoke execute on function private.take_sign_up_name() from public, anon, authenticated;
create trigger on_auth_user_renamed
  after update of raw_user_meta_data on auth.users
  for each row
  when (btrim(new.raw_user_meta_data ->> 'display_name') <> ''
        and old.raw_user_meta_data ->> 'display_name' is distinct from new.raw_user_meta_data ->> 'display_name')
  execute function private.take_sign_up_name();
