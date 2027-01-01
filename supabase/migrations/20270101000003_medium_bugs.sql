-- Neighbourly: comment counts, places at events, bookings and suspended accounts
-- (bugs 10 to 13 of docs/BUG_REPORT.md)

-- ---------------------------------------------------------------------------
-- A deleted comment stays deleted. The count went down with every new deletion.
-- ---------------------------------------------------------------------------
create function private.keep_deleted() returns trigger language plpgsql set search_path = '' as $$
begin
  raise exception 'this was deleted' using errcode = 'check_violation';
end;
$$;
create trigger post_comments_keep_deleted before update of deleted_at on public.post_comments
  for each row when (old.deleted_at is not null and new.deleted_at is null)
  execute function private.keep_deleted();

-- ---------------------------------------------------------------------------
-- Places at events
-- ---------------------------------------------------------------------------
-- A host who leaves would end up on their own waitlist. They cancel the event instead.
drop policy event_participants_delete_own on public.event_participants;
create policy event_participants_delete_own on public.event_participants
  for delete to authenticated
  using (user_id = (select auth.uid())
         and not exists (select 1 from public.events e where e.id = event_id and e.author_id = (select auth.uid())));

-- After a block neither side can see the events of the other, so nobody could free the place.
create function private.free_places() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.event_participants p using public.events e
  where e.id = p.event_id and e.starts_at > now()
    and (e.author_id, p.user_id) in ((new.blocker_id, new.blocked_id), (new.blocked_id, new.blocker_id));
  return null;
end;
$$;
create trigger user_blocks_free_places after insert on public.user_blocks
  for each row execute function private.free_places();

-- ---------------------------------------------------------------------------
-- A suspended account adds and changes nothing that others see. It can still delete, cancel,
-- block, report, and finish or refuse orders. What it shared before is hidden already.
-- ---------------------------------------------------------------------------
create function private.require_active() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (select 1 from public.users u where u.id = auth.uid() and u.status <> 'active') then
    raise exception 'this account is suspended' using errcode = 'NB403';
  end if;
end;
$$;
create function private.check_active() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_active();
  return null;
end;
$$;
create trigger posts_active before insert or update of body, media_paths, kind on public.posts
  for each statement execute function private.check_active();
create trigger post_comments_active before insert or update of body on public.post_comments
  for each statement execute function private.check_active();
create trigger post_likes_active before insert on public.post_likes
  for each statement execute function private.check_active();
create trigger help_requests_active before insert or update of helper_id, address on public.help_requests
  for each statement execute function private.check_active();
create trigger help_responses_active before insert on public.help_responses
  for each statement execute function private.check_active();
create trigger events_active before insert or update of title, area, address, starts_at, place_limit on public.events
  for each statement execute function private.check_active();
create trigger event_participants_active before insert on public.event_participants
  for each statement execute function private.check_active();
create trigger event_comments_active before insert on public.event_comments
  for each statement execute function private.check_active();
create trigger service_listings_active before insert or update of title, category, body, price, radius_km on public.service_listings
  for each statement execute function private.check_active();
create trigger service_orders_active before insert on public.service_orders
  for each statement execute function private.check_active();
create trigger service_reviews_active before insert or update on public.service_reviews
  for each statement execute function private.check_active();

revoke execute on function private.keep_deleted(), private.free_places(), private.require_active(), private.check_active()
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Bookings: only on a day the provider works, and started at most 12 hours ahead. Before, a
-- provider could start and complete one months early, when the customer cannot cancel any more.
-- ---------------------------------------------------------------------------
drop function public.order_act(uuid, text, integer, text, timestamptz);
create function public.order_act(p_order uuid, p_action text, p_amount integer DEFAULT NULL::integer, p_text text DEFAULT NULL::text, p_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_day date DEFAULT NULL::date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  me uuid := auth.uid();
  o public.service_orders;
  seller boolean;
  next text;
begin
  select * into o from public.service_orders x
  where x.id = p_order and me in (x.customer_id, x.provider_id) for update;
  if not found then
    raise exception 'not your order' using errcode = 'insufficient_privilege';
  end if;
  seller := o.provider_id = me;
  -- Saying no and finishing what was agreed stay possible.
  if p_action in ('quote', 'accept', 'schedule') then
    perform private.require_active();
  end if;
  next := case
    -- A quote can be changed once.
    when p_action = 'quote' and seller and o.status in ('requested', 'quoted') and o.quotes < 2 then 'quoted'
    when p_action = 'accept' and seller and o.status = 'requested' and o.amount is not null then 'accepted'
    -- The customer says which amount, in case the quote changed while they were looking at it.
    when p_action = 'accept' and not seller and o.status = 'quoted' and p_amount = o.amount
         and o.quoted_at > now() - interval '7 days' then 'accepted'
    when p_action = 'decline' and o.status = case when seller then 'requested' else 'quoted' end then 'declined'
    when p_action = 'cancel' and (o.status in ('quoted', 'accepted', 'scheduled')
                                  or (o.status = 'requested' and not seller)) then 'cancelled'
    when p_action = 'schedule' and not seller and o.status = 'accepted'
         and p_at between now() and now() + interval '366 days'
         -- The day where the customer is. It can be another one here, by 14 hours at most.
         and p_at >= p_day::timestamp at time zone 'UTC' - interval '14 hours'
         and p_at < p_day::timestamp at time zone 'UTC' + interval '36 hours'
         and exists (select 1 from public.user_profiles p
                     where p.user_id = o.provider_id and extract(isodow from p_day) = any (p.work_days)) then 'scheduled'
    when p_action = 'start' and seller and o.status = 'scheduled'
         -- On the day. The server does not know when that begins for the two.
         and o.scheduled_at <= now() + interval '12 hours' then 'in_progress'
    -- Also when the provider forgot to say that they started.
    when p_action = 'complete' and (o.status = 'in_progress'
                                    or (o.status = 'scheduled' and o.scheduled_at <= now())) then 'completed'
  end;
  if next is null then
    raise exception 'this order has changed' using errcode = 'object_not_in_prerequisite_state';
  end if;
  update public.service_orders x set
    status = next,
    changed_at = now(),
    amount = case when next = 'quoted' then p_amount else x.amount end,
    included = case when next = 'quoted' then p_text else x.included end,
    quotes = x.quotes + (next = 'quoted')::integer,
    quoted_at = case when next = 'quoted' then now() else x.quoted_at end,
    scheduled_at = case when next = 'scheduled' then p_at else x.scheduled_at end,
    reason = case when next in ('declined', 'cancelled') then p_text else x.reason end
  where x.id = o.id;
  perform private.tell(array[case when seller then o.customer_id else o.provider_id end], next, 'order', o.id, me);
end;
$function$;
revoke execute on function public.order_act(uuid, text, integer, text, timestamptz, date) from public, anon;
grant execute on function public.order_act(uuid, text, integer, text, timestamptz, date) to authenticated;

-- The customer gets the days the provider works, to pick one of them.
create or replace view public.my_orders as
SELECT o.id,
    o.listing_id,
    o.title,
    o.note,
    o.preferred_day,
    o.preferred_part,
    o.status,
    o.amount,
    o.included,
    o.quotes,
    (o.quoted_at + '7 days'::interval) AS quote_until,
    o.scheduled_at,
    o.reason,
    o.created_at,
    o.changed_at,
    (o.provider_id = ( SELECT auth.uid() AS uid)) AS selling,
    x.user_id AS other_id,
    x.display_name AS other_name,
    x.avatar_path AS other_avatar,
    x.neighbourhood AS other_area,
    r.stars,
    r.body AS review,
    r.reply,
    ( SELECT jsonb_agg(jsonb_build_object('status', h.status, 'at', h.created_at, 'mine', (h.actor_id = ( SELECT auth.uid() AS uid))) ORDER BY h.id) AS jsonb_agg
           FROM service_order_history h
          WHERE (h.order_id = o.id)) AS steps,
        CASE
            WHEN (o.customer_id = ( SELECT auth.uid() AS uid)) THEN x.work_days
            ELSE NULL::smallint[]
        END AS work_days
   FROM ((service_orders o
     JOIN user_profiles x ON ((x.user_id =
        CASE
            WHEN (o.provider_id = ( SELECT auth.uid() AS uid)) THEN o.customer_id
            ELSE o.provider_id
        END)))
     LEFT JOIN service_reviews r ON ((r.order_id = o.id)))
  WHERE ((( SELECT auth.uid() AS uid) = o.customer_id) OR (( SELECT auth.uid() AS uid) = o.provider_id));
