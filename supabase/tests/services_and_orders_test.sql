-- Services, orders with quotes, and reviews. Run with: supabase test db
begin;
select * from no_plan();

create function pg_temp.person(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-0000000009' || to_char(n, 'FM00'))::uuid;
$$;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), n || '.o@example.com',
       json_build_object('display_name', (array['Amina Khan', 'Bilal Shah', 'Carla Diaz', 'Dan Far'])[n])::jsonb
from generate_series(1, 4) n;
-- In the ocean. Amina sells; Bilal is about 1 km away, Carla about 8 km, Dan has no area.
update public.user_profiles set loc_lat = -46.000, loc_lng = -151.000, discovery_radius_km = 20 where user_id = pg_temp.person(1);
update public.user_profiles set loc_lat = -46.009, loc_lng = -151.000, discovery_radius_km = 5 where user_id = pg_temp.person(2);
update public.user_profiles set loc_lat = -46.072, loc_lng = -151.000, discovery_radius_km = 20 where user_id = pg_temp.person(3);
create function pg_temp.sign_in(n integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(n), 'role', 'authenticated')::text, true);
$$;
create function pg_temp.status(n integer) returns text language sql as $$
  select status from public.my_orders where id = pg_temp.person(n);
$$;
create function pg_temp.svc(t text) returns uuid language sql as $$
  select id from public.nearby_services where title = t;
$$;

-- Services -----------------------------------------------------------------------
select pg_temp.sign_in(4);
select throws_ok($$ insert into public.service_listings (title, category, body, radius_km) values ('X', 'Plumber', 'x', 5) $$,
  '23514', null, 'not without an area');
select pg_temp.sign_in(1);
select throws_ok($$ insert into public.service_listings (title, category, body, radius_km) values ('X', 'Magic', 'x', 5) $$,
  '23514', null, 'only known categories');
select throws_ok($$ insert into public.service_listings (title, category, body, radius_km, price) values ('X', 'Plumber', 'x', 5, 0) $$,
  '23514', null, 'a price is more than nothing');
insert into public.service_listings (title, category, body, radius_km, price, media_paths) values
  ('Fuse boards', 'Electrician', 'Checks and repairs', 3, null, array[pg_temp.person(1) || '/fuse.jpg']),
  ('Tap repair', 'Plumber', 'Taps', 20, 1500, '{}');
select is((select count(*) from public.nearby_services), 2::bigint, 'one sees the own services');
select pg_temp.sign_in(2);
select set_eq($$ select title, provider_name, reviews from public.nearby_services $$,
  $$ values ('Fuse boards', 'Amina K.', 0), ('Tap repair', 'Amina K.', 0) $$, 'neighbours see them, with the short name');
select is((select bool_and(distance_km between 0.9 and 1.1 and requests is null) from public.nearby_services), true, 'with the distance, not the demand');
select throws_ok('select loc_lat from public.user_profiles', '42501', null, 'never where they are');
reset role; -- still with the claims of Bilal
select is(private.can_see_photo(pg_temp.person(1) || '/fuse.jpg'), true, 'photos of a service can be opened');
select pg_temp.sign_in(2);
update public.service_listings set title = 'Hacked';
select pg_temp.sign_in(3);
select results_eq('select title from public.nearby_services', $$ values ('Tap repair') $$, 'outside the radius of the service');
select pg_temp.sign_in(1);
select is((select count(*) from public.nearby_services where title = 'Hacked'), 0::bigint, 'only the provider can change it');

-- Requests -----------------------------------------------------------------------
select throws_ok($$ select public.request_service(pg_temp.person(20), pg_temp.svc('Tap repair'), current_date + 3, 'morning', 1500) $$,
  '42501', null, 'not from oneself');
update public.user_profiles set work_days = array[extract(isodow from current_date + 3)]::smallint[] where user_id = auth.uid();
select pg_temp.sign_in(3);
select throws_ok(format($$ select public.request_service(%L, (select id from public.service_listings), current_date + 3, 'morning', 1500) $$, pg_temp.person(20)),
  '42501', null, 'not what one cannot see');
select pg_temp.sign_in(2);
select throws_ok($$ select public.request_service(pg_temp.person(20), pg_temp.svc('Tap repair'), current_date + 4, 'morning', 1500) $$,
  '23514', null, 'only on days they work');
select throws_ok($$ select public.request_service(pg_temp.person(20), pg_temp.svc('Tap repair'), current_date - 4, 'morning', 1500) $$,
  '23514', null, 'not in the past');
select throws_ok($$ select public.request_service(pg_temp.person(20), pg_temp.svc('Tap repair'), current_date + 3, 'night', 1500) $$,
  '23514', null, 'a known part of the day');
select public.request_service(pg_temp.person(21), pg_temp.svc('Fuse boards'), current_date + 3, 'morning', null, 'It trips');
select lives_ok($$ select public.request_service(pg_temp.person(21), pg_temp.svc('Fuse boards'), current_date + 3, 'morning', null, 'It trips') $$, 'twice is fine');
select results_eq('select title, status, amount, selling, other_name, jsonb_array_length(steps) from public.my_orders',
  $$ values ('Fuse boards', 'requested', null::integer, false, 'Amina K.', 1) $$, 'and counted once');
select throws_ok($$ update public.service_orders set status = 'completed' $$, '42501', null, 'nobody writes orders directly');
select throws_ok($$ select * from public.service_order_history $$, '42501', null, 'nor reads the raw history');

-- Quotes -------------------------------------------------------------------------
select throws_ok($$ select public.order_act(pg_temp.person(21), 'quote', 1) $$, '55000', null, 'a customer cannot quote');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'accept', 1) $$, '55000', null, 'nor accept before a quote');
select pg_temp.sign_in(3);
select throws_ok($$ select public.order_act(pg_temp.person(21), 'cancel') $$, '42501', null, 'strangers can do nothing');
select is((select count(*) from public.my_orders), 0::bigint, 'and see nothing');
select is((select count(*) from public.service_orders), 0::bigint, 'not in the table either');
select pg_temp.sign_in(1);
select results_eq('select kind, title from public.my_activity', $$ values ('requested', 'Fuse boards') $$, 'the provider is told');
select is((select requests from public.nearby_services where title = 'Fuse boards'), 1, 'and sees the demand');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'accept') $$, '55000', null, 'without a price there is nothing to accept');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'quote') $$, '23514', null, 'a quote has an amount');
select public.order_act(pg_temp.person(21), 'quote', 4500, 'Parts up to Rs 1,500');
select public.order_act(pg_temp.person(21), 'quote', 4000, 'Parts up to Rs 1,000');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'quote', 3000) $$, '55000', null, 'a quote can be changed once');
select pg_temp.sign_in(2);
select throws_ok($$ select public.order_act(pg_temp.person(21), 'accept', 4500) $$, '55000', null, 'not an amount that has changed');
reset role;
update public.service_orders set quoted_at = now() - interval '8 days' where id = pg_temp.person(21);
select pg_temp.sign_in(2);
select throws_ok($$ select public.order_act(pg_temp.person(21), 'accept', 4000) $$, '55000', null, 'nor an old quote');
reset role;
update public.service_orders set quoted_at = now() where id = pg_temp.person(21);
select pg_temp.sign_in(2);
select public.order_act(pg_temp.person(21), 'accept', 4000);

-- The work -----------------------------------------------------------------------
select throws_ok($$ select public.order_act(pg_temp.person(21), 'schedule', p_at => now() - interval '1 hour', p_day => current_date + 3) $$, '55000', null, 'a booking is ahead');
select throws_ok($$ select public.delete_my_account() $$, 'PT409', null, 'an account with an open order stays');
select public.order_act(pg_temp.person(21), 'schedule', p_at => current_date + 3 + interval '10 hours', p_day => current_date + 3);
select throws_ok($$ select public.order_act(pg_temp.person(21), 'start') $$, '55000', null, 'only the provider starts');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'complete') $$, '55000', null, 'nothing is done before it is due');
select throws_ok($$ select public.review_order(pg_temp.person(21), 5, 'Twenty characters or more.') $$, '55000', null, 'nor reviewed');
reset role;
update public.service_orders set scheduled_at = now() + interval '2 hours' where id = pg_temp.person(21);
select pg_temp.sign_in(1);
select public.order_act(pg_temp.person(21), 'start');
select throws_ok($$ select public.order_act(pg_temp.person(21), 'cancel') $$, '55000', null, 'too late to cancel');
select public.order_act(pg_temp.person(21), 'complete');
select throws_ok($$ select public.review_order(pg_temp.person(21), 5, 'Twenty characters or more.') $$, '55000', null, 'a provider does not review the own work');
select results_eq($$ select x ->> 'status', (x ->> 'mine')::boolean from public.my_orders, jsonb_array_elements(steps) x $$,
  $$ values ('requested', false), ('quoted', true), ('quoted', true), ('accepted', false), ('scheduled', false), ('in_progress', true), ('completed', true) $$,
  'every step is recorded');

-- Reviews ------------------------------------------------------------------------
select pg_temp.sign_in(2);
select throws_ok($$ select public.review_order(pg_temp.person(21), 5, 'Short') $$, '23514', null, 'a review says something');
select throws_ok($$ select public.review_order(pg_temp.person(21), 6, 'Twenty characters or more.') $$, '23514', null, 'five stars at most');
select public.review_order(pg_temp.person(21), 4, 'Quick, tidy and friendly work.', true);
select throws_ok($$ select public.review_order(pg_temp.person(21), 1, 'Twenty characters or more.') $$, '55000', null, 'once');
select is(pg_temp.status(21), 'reviewed', 'the order is closed');
select throws_ok($$ select public.reply_to_review(pg_temp.person(21), 'Mine') $$, '55000', null, 'customers do not answer');
select pg_temp.sign_in(1);
select throws_ok($$ select public.reply_to_review(pg_temp.person(21), null) $$, '23514', null, 'an answer says something');
select public.reply_to_review(pg_temp.person(21), 'Thank you!');
select throws_ok($$ select public.reply_to_review(pg_temp.person(21), 'Again') $$, '55000', null, 'one answer');
select pg_temp.sign_in(3);
select results_eq('select customer_name, stars::integer, reply from public.provider_reviews', $$ values ('Bilal S.', 4, 'Thank you!') $$, 'others can read it');
select is((select rating from public.nearby_services), 4.0, 'and see the rating');
select pg_temp.sign_in(1);
update public.user_profiles set privacy_settings = '{"show_rating": false}' where user_id = auth.uid();
select is((select count(*) from public.provider_reviews), 1::bigint, 'hidden ratings are still there for oneself');
select pg_temp.sign_in(3);
select is((select count(*) from public.provider_reviews), 0::bigint, 'but not for others');
select results_eq('select rating, reviews from public.nearby_services', $$ values (null::numeric, 0) $$, 'nor as a number');

-- Fixed prices, declining and cancelling -------------------------------------------
select pg_temp.sign_in(2);
select public.request_service(pg_temp.person(n), pg_temp.svc('Tap repair'), current_date + 3, 'evening', 1500) from generate_series(22, 24) n;
select pg_temp.sign_in(1);
select public.order_act(pg_temp.person(22), 'accept');
select is(pg_temp.status(22), 'accepted', 'a fixed price can be accepted at once');
select throws_ok($$ select public.order_act(pg_temp.person(23), 'cancel') $$, '55000', null, 'a request is declined, not cancelled');
select public.order_act(pg_temp.person(23), 'decline', p_text => 'Fully booked');
select pg_temp.sign_in(2);
select is((select reason from public.my_orders where id = pg_temp.person(23)), 'Fully booked', 'the reason arrives');
select public.order_act(pg_temp.person(24), 'cancel');
select throws_ok($$ select public.order_act(pg_temp.person(24), 'cancel') $$, '55000', null, 'closed is closed');

-- Work that is due can be closed even if the provider never pressed Start.
select public.order_act(pg_temp.person(22), 'schedule', p_at => current_date + 3 + interval '10 hours', p_day => current_date + 3);
reset role;
update public.service_orders set scheduled_at = now() - interval '1 hour' where id = pg_temp.person(22);
select pg_temp.sign_in(2);
select lives_ok($$ select public.order_act(pg_temp.person(22), 'complete') $$, 'due work can be completed');

-- Messages, limits, blocking -------------------------------------------------------
select pg_temp.sign_in(1);
select lives_ok(format($$ select public.send_message(gen_random_uuid(), %L, 'Hello', 'order', %L) $$, pg_temp.person(2), pg_temp.person(21)),
  'a provider can write to a customer');
select is((select about_title from public.my_conversations), 'Fuse boards', 'the conversation says what about');
select throws_ok(format($$ select public.send_message(gen_random_uuid(), %L, 'Hello', 'order', %L) $$, pg_temp.person(3), pg_temp.person(21)),
  '42501', null, 'but not to others about it');
select pg_temp.sign_in(2);
select lives_ok($$ select public.request_service(pg_temp.person(n), pg_temp.svc('Tap repair'), current_date + 3, 'evening', 1500) from generate_series(30, 35) n $$, 'ten a day');
select throws_ok($$ select public.request_service(pg_temp.person(36), pg_temp.svc('Tap repair'), current_date + 3, 'evening', 1500) $$, 'PT429', null, 'and no more');
select is((select jsonb_array_length(public.export_my_data() -> 'orders')), 10, 'orders are in the download');
insert into public.user_blocks (blocked_id) values (pg_temp.person(1));
select is((select count(*) from public.nearby_services), 0::bigint, 'blocked: no services');
select is(pg_temp.status(21), 'reviewed', 'but the own orders stay');

select pg_temp.sign_in(1);
select is((select jsonb_array_length(public.export_my_data() -> 'services')), 2, 'services are in the download');
update public.service_listings set active = false where id = pg_temp.svc('Tap repair');
update public.service_listings set deleted_at = now() where id = pg_temp.svc('Fuse boards');
select results_eq('select title, active from public.nearby_services', $$ values ('Tap repair', false) $$, 'hidden stays with me, deleted goes');
select pg_temp.sign_in(3);
select is((select count(*) from public.nearby_services), 0::bigint, 'and nobody else sees either');
select pg_temp.sign_in(1);
select lives_ok('select public.delete_my_account()', 'without open orders the account can go');
select pg_temp.sign_in(2);
select is((select count(*) from public.my_orders), 0::bigint, 'and the orders with it');

select * from finish();
rollback;
