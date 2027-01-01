-- Neighbourly: clients may not read coordinates, not even their own row in a policy, so the
-- database checks for an area in a trigger, as it does for posts.
create function private.require_area()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.user_profiles p
                 where p.user_id = new.provider_id and p.loc_lat is not null and p.loc_lng is not null) then
    raise exception 'set your location before offering a service' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
revoke execute on function private.require_area() from public, anon, authenticated;
create trigger service_listings_require_area
  before insert on public.service_listings
  for each row execute function private.require_area();

drop policy service_listings_own on public.service_listings;
create policy service_listings_own on public.service_listings
  for all to authenticated
  using (provider_id = (select auth.uid()))
  with check (provider_id = (select auth.uid()));
