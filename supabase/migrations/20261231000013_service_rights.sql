-- Neighbourly: views check the rights of whoever reads them for the functions they call.
-- The schema itself stays closed, so this cannot be called through the API.
grant execute on function private.can_view_service(uuid) to authenticated;

-- Whoever acted on an order is one of its two sides, and the order goes with either of them.
alter table public.service_order_history drop constraint service_order_history_actor_id_fkey;
alter table public.service_order_history add constraint service_order_history_actor_id_fkey
  foreign key (actor_id) references public.users (id) on delete cascade;
