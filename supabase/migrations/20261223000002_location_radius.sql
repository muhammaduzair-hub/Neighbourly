-- Neighbourly: location and discovery radius
-- No communities. Each user sets a discovery radius in km (1 to 20). Content from
-- people within that radius is visible to them. Coordinates are coarse (3 dp, about
-- 110 m), are never returned to other users, and distances are returned rounded to 0.1 km.

-- ---------------------------------------------------------------------------
-- Distance (haversine, km). Pure function, safe to use in RLS and queries.
-- ---------------------------------------------------------------------------
create or replace function public.distance_km(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric)
returns numeric
language sql
immutable
set search_path = ''
as $$
  select case
    when lat1 is null or lng1 is null or lat2 is null or lng2 is null then null
    else round((2 * 6371 * asin(least(1, sqrt(
           power(sin(radians(lat2 - lat1) / 2), 2)
           + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)
         ))))::numeric, 1)
  end;
$$;

-- ---------------------------------------------------------------------------
-- Viewer helpers. Read the caller's private location inside the database, so the
-- coordinates never leave it. Both return null/false when the caller has no location.
-- ---------------------------------------------------------------------------
create or replace function public.distance_from_me(p_lat numeric, p_lng numeric)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select public.distance_km(p.loc_lat, p.loc_lng, p_lat, p_lng)
  from public.user_profiles p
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
    select public.distance_km(p.loc_lat, p.loc_lng, p_lat, p_lng) <= p.discovery_radius_km
    from public.user_profiles p
    where p.user_id = (select auth.uid())
  ), false);
$$;

revoke execute on function public.distance_from_me(numeric, numeric) from public, anon;
revoke execute on function public.within_my_radius(numeric, numeric) from public, anon;
grant execute on function public.distance_from_me(numeric, numeric) to authenticated;
grant execute on function public.within_my_radius(numeric, numeric) to authenticated;

-- ---------------------------------------------------------------------------
-- Content tables (posts, help_requests, events, service_listings) store the
-- author's coarse point in geo_lat/geo_lng, copied at creation. They are created
-- in later migrations and must use within_my_radius() in their select policies.
-- ---------------------------------------------------------------------------
