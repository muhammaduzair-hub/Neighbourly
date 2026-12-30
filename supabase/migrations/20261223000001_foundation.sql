-- Neighbourly: foundation
-- Enums, shared trigger, users/user_profiles, signup trigger, RLS.

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.user_status as enum ('active', 'suspended', 'deleted');

-- ---------------------------------------------------------------------------
-- Shared helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- users: account mirror of auth.users (1:1)
-- ---------------------------------------------------------------------------
create table public.users (
  id          uuid primary key references auth.users (id) on delete cascade,
  status      public.user_status not null default 'active',
  is_provider boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create trigger users_set_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- user_profiles: public-facing profile + private preferences
-- Location is a coarse point (3 decimal places, about 110 m), never shown to other users.
-- Other users only ever see distances, rounded to 0.1 km, and only where the discovery radius covers them.
-- ---------------------------------------------------------------------------
create table public.user_profiles (
  user_id              uuid primary key references public.users (id) on delete cascade,
  display_name         text not null check (char_length(display_name) between 1 and 80),
  bio                  text check (bio is null or char_length(bio) <= 500),
  avatar_path          text,                       -- Storage object path, not a public URL
  city                 text check (city is null or char_length(city) <= 120),
  loc_lat              numeric(6, 3) check (loc_lat is null or loc_lat between -90 and 90),
  loc_lng              numeric(6, 3) check (loc_lng is null or loc_lng between -180 and 180),
  discovery_radius_km  numeric(4, 1) not null default 5 check (discovery_radius_km between 1 and 20),
  contact_preferences  jsonb not null default '{"in_app": true, "phone": false, "email": false}'::jsonb,
  privacy_settings     jsonb not null default '{"show_events_rsvp": true}'::jsonb,
  rating_avg           numeric(3, 2) not null default 0 check (rating_avg >= 0 and rating_avg <= 5),
  rating_count         integer not null default 0 check (rating_count >= 0),
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create trigger user_profiles_set_updated_at
  before update on public.user_profiles
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Signup: create users + user_profiles rows for every new auth user
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.users (id) values (new.id);
  insert into public.user_profiles (user_id, display_name)
  values (
    new.id,
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
      split_part(new.email, '@', 1),
      'Neighbour'
    )
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.users         enable row level security;
alter table public.user_profiles enable row level security;

-- users: a user reads and updates only their own account row.
create policy users_select_own on public.users
  for select to authenticated
  using (id = (select auth.uid()));

create policy users_update_own on public.users
  for update to authenticated
  using (id = (select auth.uid()))
  with check (
    id = (select auth.uid())
    and status = (select u.status from public.users u where u.id = (select auth.uid()))  -- cannot self-reactivate/unsuspend
  );
-- No insert/delete policy: rows come from the signup trigger; deletion is soft via status.

-- user_profiles: any signed-in user can read profiles (public fields only are
-- exposed via the view below in the app). Users edit only their own profile.
create policy user_profiles_select_authenticated on public.user_profiles
  for select to authenticated
  using (true);

create policy user_profiles_update_own on public.user_profiles
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
-- No insert/delete policy for user_profiles (trigger-only insert).

-- Preferences (contact_preferences, privacy_settings) are private: RLS cannot filter
-- columns, so other users read public columns via the column grant below, and the
-- owner reads preferences via my_profile_private().
revoke select on public.user_profiles from authenticated;
grant select (user_id, display_name, bio, avatar_path, city,
              rating_avg, rating_count, created_at, updated_at)
  on public.user_profiles to authenticated;

create or replace function public.my_profile_private()
returns table (
  user_id uuid,
  contact_preferences jsonb,
  privacy_settings jsonb,
  loc_lat numeric,
  loc_lng numeric,
  discovery_radius_km numeric
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.user_id, p.contact_preferences, p.privacy_settings, p.loc_lat, p.loc_lng, p.discovery_radius_km
  from public.user_profiles p
  where p.user_id = (select auth.uid());
$$;

revoke execute on function public.my_profile_private() from public, anon;
grant execute on function public.my_profile_private() to authenticated;

-- Owner update of preferences goes through update policy; column-level update grant
-- keeps rating fields server-owned.
revoke update on public.user_profiles from authenticated;
grant update (display_name, bio, avatar_path, city, loc_lat, loc_lng, discovery_radius_km,
              contact_preferences, privacy_settings)
  on public.user_profiles to authenticated;
