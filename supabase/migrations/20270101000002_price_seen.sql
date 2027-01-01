-- Neighbourly: nobody orders at a price they have not seen (docs/BUG_REPORT.md, 9)

-- The same function as before, with p_price.
drop function public.request_service(uuid, uuid, date, text, text);

create function public.request_service(p_id uuid, p_listing uuid, p_day date, p_part text, p_price integer, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  l public.service_listings;
begin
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
  -- One at a time, or many at once would all see a count below the limit.
  perform 1 from public.users u where u.id = me for no key update;
  if (select count(*) from public.service_orders o
      where o.customer_id = me and o.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'too many requests today' using errcode = 'PT429';
  end if;
  insert into public.service_orders
    (id, listing_id, provider_id, customer_id, title, note, preferred_day, preferred_part, amount)
  values (p_id, l.id, l.provider_id, me, l.title, p_note, p_day, p_part, l.price);
  perform private.tell(array[l.provider_id], 'requested', 'order', p_id, me);
end;
$$;

revoke execute on function public.request_service(uuid, uuid, date, text, integer, text) from public, anon;
grant execute on function public.request_service(uuid, uuid, date, text, integer, text) to authenticated;
