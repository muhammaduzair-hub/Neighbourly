-- What negative testing found: broken lists, listing photos, working out where someone lives,
-- and sending something twice. Run with: supabase test db
begin;
select plan(129);

create function pg_temp.person(n integer) returns uuid language sql immutable as
  $$ select ('00000000-0000-0000-0000-0000000009' || lpad(n::text, 2, '0'))::uuid $$;
create function pg_temp.sign_in(n integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', pg_temp.person(n), 'role', 'authenticated')::text, true);
$$;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), 'hardening' || n || '@example.com', jsonb_build_object('display_name', name)
from (values (1, 'Amina Khan'), (2, 'Bilal'), (3, 'Carla'), (4, 'Dana'), (5, 'Emil')) v (n, name);
-- In the ocean, away from other local test data. 1 and 2 share a block of about 500 m. 3 is far away.
update public.user_profiles set loc_lat = -46.000, loc_lng = -161.000 where user_id = pg_temp.person(1);
update public.user_profiles set loc_lat = -46.002, loc_lng = -161.002 where user_id = pg_temp.person(2);
update public.user_profiles set loc_lat = 30.000, loc_lng = 10.000 where user_id = pg_temp.person(3);
update public.user_profiles set loc_lat = -46.036, loc_lng = -161.000, discovery_radius_km = 20 where user_id = pg_temp.person(4);

-- ---------------------------------------------------------------------------
-- Lists inside lists: one of them would stop the app from reading the whole page.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(1);
select throws_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'x', array[[auth.uid() || '/a.jpg'], [auth.uid() || '/b.jpg']]) $$, '23514', null, 'post: no nested photo list');
select throws_ok($$ insert into public.help_requests (title, category, body, media_paths)
  values ('x', 'Moving help', 'x', array[[auth.uid() || '/a.jpg'], [auth.uid() || '/b.jpg']]) $$, '23514', null, 'help: no nested photo list');
select throws_ok($$ insert into public.service_listings (title, category, body, radius_km, media_paths)
  values ('x', 'Plumber', 'x', 5, array[[auth.uid() || '/a.jpg'], [auth.uid() || '/b.jpg']]) $$, '23514', null, 'service: no nested photo list');
select throws_ok($$ update public.user_profiles set work_days = '{{1,2},{3,4}}' where user_id = auth.uid() $$, '23514', null, 'no nested days');
select throws_ok($$ update public.user_profiles set work_days = array_fill(1::smallint, array[8]) where user_id = auth.uid() $$, '23514', null, 'a week has 7 days');
select lives_ok($$ update public.user_profiles set work_days = '{}' where user_id = auth.uid() $$, 'no days at all is fine');
select lives_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'Two photos', array[auth.uid() || '/a.jpg', auth.uid() || '/b.jpg']) $$, 'a plain list still works');

-- ---------------------------------------------------------------------------
-- Photos: whoever may see one can open it, but nobody can list them.
-- ---------------------------------------------------------------------------
insert into storage.objects (bucket_id, name) values ('photos', auth.uid() || '/face.jpg'), ('photos', auth.uid() || '/a.jpg');
update public.user_profiles set avatar_path = auth.uid() || '/face.jpg', bio = 'Private' where user_id = auth.uid();
create function pg_temp.files(p_operation text) returns bigint language sql as $$
  select set_config('storage.operation', p_operation, true);
  select count(*) from storage.objects where name like pg_temp.person(1) || '/%';
$$;
select is(pg_temp.files('storage.object.list'), 2::bigint, 'the owner lists the own files');
select pg_temp.sign_in(2);
select is(pg_temp.files('storage.object.get_authenticated'), 2::bigint, 'a neighbour opens the post photo and the face');
select is(pg_temp.files('storage.object.list'), 0::bigint, 'but lists nothing');
select is(pg_temp.files('storage.object.sign'), 0::bigint, 'makes no link that outlives a block');
select is(pg_temp.files('storage.object.copy'), 0::bigint, 'and copies nothing');
select is(pg_temp.files(''), 0::bigint, 'nor in any way the storage server does not name');

-- ---------------------------------------------------------------------------
-- Muting or blocking shows a name, not the profile.
-- ---------------------------------------------------------------------------
insert into public.user_mutes (muted_id) values (pg_temp.person(1));
insert into public.user_blocks (blocked_id) values (pg_temp.person(3));
select is((select count(*) from public.user_profiles), 1::bigint, 'only the own profile can be read');
select results_eq('select kind, person_id, name from public.my_hidden_people order by kind',
  $$ values ('block', pg_temp.person(3), 'Carla'), ('mute', pg_temp.person(1), 'Amina K.') $$, 'the lists have names');
select pg_temp.sign_in(1);
select is((select count(*) from public.my_hidden_people), 0::bigint, 'nobody learns who muted them');

-- ---------------------------------------------------------------------------
-- Distances: whole kilometres, from the block and not from the door.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(2);
insert into public.posts (author_id, body) values (auth.uid(), 'From the same block');
select pg_temp.sign_in(4);
select is((select count(distinct distance_km) from public.feed_posts where body in ('Two photos', 'From the same block')), 1::bigint,
  'two homes in one block are equally far');
select is((select distance_km from public.feed_posts where body = 'Two photos'), 4::numeric, 'rounded up to whole kilometres');
-- The middle of this block is 4.0 km away, its far side 4.2 km.
select is((select count(distinct public.distance_from_me(-46.000 + a * 0.001, -161.000 + b * 0.001))
           from generate_series(-2, 2) a, generate_series(-2, 2) b), 1::bigint, 'and so is every door in it');
select is((select public.distance_from_me(-46.036, -161.000)), 1::numeric, 'never closer than 1 km');
select is((select public.distance_from_me(null, null)), null, 'unknown stays unknown');
select is((select public.within_my_radius(null, null)), false, 'and is not near');
update public.user_profiles set discovery_radius_km = 3.4 where user_id = auth.uid();
select is((select count(*) from public.feed_posts), 0::bigint, 'a radius between two kilometres tells nothing more');
update public.user_profiles set discovery_radius_km = 4 where user_id = auth.uid();
select is((select count(*) from public.feed_posts), 2::bigint, 'what is shown as 4 km is inside 4 km');

-- ---------------------------------------------------------------------------
-- Moving the own area: 5 times a day.
-- ---------------------------------------------------------------------------
create function pg_temp.move(p_lat numeric) returns void language sql as
  $$ update public.user_profiles set loc_lat = p_lat, loc_lng = -161 where user_id = auth.uid() $$;
select pg_temp.sign_in(5);
select lives_ok(format('select pg_temp.move(%s)', -47 - n * 0.1), 'move ' || n) from generate_series(1, 5) n;
select throws_ok('select pg_temp.move(-48)', 'NB429', null, 'not a sixth time');
select lives_ok('select pg_temp.move(-47.5)', 'the same place again is no move');
select throws_ok($$ update public.user_profiles set loc_lat = null, loc_lng = null where user_id = auth.uid();
                    select pg_temp.move(-48) $$, 'NB429', null, 'removing it first does not help');
reset role;
update public.user_profiles set area_moves_since = now() - interval '25 hours' where user_id = pg_temp.person(5);
select pg_temp.sign_in(5);
select lives_ok('select pg_temp.move(-48)', 'the next day it works again');

-- ---------------------------------------------------------------------------
-- The app gives new things their id, so sending one again adds nothing.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(1);
select lives_ok($$ insert into public.posts (id, author_id, body) values ('00000000-0000-0000-0000-00000000a901', auth.uid(), 'Once') $$, 'post with an id');
select throws_ok($$ insert into public.posts (id, author_id, body) values ('00000000-0000-0000-0000-00000000a901', auth.uid(), 'Once') $$, '23505', null, 'not twice');
select lives_ok($$
  insert into public.post_comments (id, post_id, author_id, body) values (gen_random_uuid(), '00000000-0000-0000-0000-00000000a901', auth.uid(), 'x');
  insert into public.help_requests (id, title, category, body) values (gen_random_uuid(), 'x', 'Moving help', 'x');
  insert into public.events (id, title, body, area, starts_at, place_limit) values ('00000000-0000-0000-0000-00000000a902', 'x', 'x', 'x', now() + interval '1 day', 5);
  insert into public.event_comments (id, event_id, body) values (gen_random_uuid(), '00000000-0000-0000-0000-00000000a902', 'x');
  insert into public.service_listings (id, title, category, body, radius_km) values (gen_random_uuid(), 'x', 'Plumber', 'x', 5);
$$, 'the same for everything else');

-- ---------------------------------------------------------------------------
-- Sign-up: the name of whoever confirms the email wins.
-- ---------------------------------------------------------------------------
reset role;
update auth.users set raw_user_meta_data = '{"display_name": "Vera Victim"}' where id = pg_temp.person(5);
select is((select full_name from public.user_profiles where user_id = pg_temp.person(5)), 'Vera Victim', 'a new sign-up name reaches the profile');

-- ---------------------------------------------------------------------------
-- A service is booked at the price the customer saw, or not at all.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(1);
update public.user_profiles set work_days = '{1,2,3,4,5,6,7}' where user_id = auth.uid();
update public.service_listings set price = 900;
select pg_temp.sign_in(2);
create function pg_temp.book(n integer, p_price integer) returns void language sql as $$
  select public.request_service(pg_temp.person(n), (select id from public.nearby_services), current_date + 3, 'morning', p_price) $$;
select throws_ok('select pg_temp.book(20, 500)', '55000', null, 'not when it was cheaper on screen');
select throws_ok('select pg_temp.book(20, null)', '55000', null, 'nor when it said quote on request');
select lives_ok('select pg_temp.book(20, 900)', 'the price on screen');
select is((select amount from public.my_orders), 900, 'is the one in the order');

-- ---------------------------------------------------------------------------
-- A deleted comment stays deleted, so the count cannot be pushed down with it.
-- ---------------------------------------------------------------------------
create function pg_temp.comments() returns integer language sql as
  $$ select comment_count from public.feed_posts where id = '00000000-0000-0000-0000-00000000a901' $$;
insert into public.post_comments (id, post_id, author_id, body) values ('00000000-0000-0000-0000-00000000a903', '00000000-0000-0000-0000-00000000a901', auth.uid(), 'Mine');
select is(pg_temp.comments(), 2, 'two comments');
update public.post_comments set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a903';
select is(pg_temp.comments(), 1, 'one deleted');
select throws_ok($$ update public.post_comments set deleted_at = null where id = '00000000-0000-0000-0000-00000000a903' $$, '23514', null, 'it does not come back');
select lives_ok($$ update public.post_comments set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a903' $$, 'deleting it again is harmless');
select is(pg_temp.comments(), 1, 'and counts once');

-- ---------------------------------------------------------------------------
-- Places at events: the host keeps theirs, blocked people free theirs.
-- ---------------------------------------------------------------------------
create function pg_temp.ev() returns uuid language sql immutable as $$ select '00000000-0000-0000-0000-00000000a902'::uuid $$;
reset role;
-- 2 and 4 come, 6 waits. Two places only.
insert into auth.users (id, email, raw_user_meta_data) values (pg_temp.person(6), 'hardening6@example.com', '{"display_name": "Farid"}');
update public.user_profiles set loc_lat = -46.000, loc_lng = -161.000 where user_id = pg_temp.person(6);
update public.events set place_limit = 2 where id = pg_temp.ev();
insert into public.event_participants (event_id, user_id, created_at) values
  (pg_temp.ev(), pg_temp.person(2), now() + interval '1 second'), (pg_temp.ev(), pg_temp.person(6), now() + interval '2 seconds');
select pg_temp.sign_in(1);
delete from public.event_participants where event_id = pg_temp.ev() and user_id = auth.uid();
select is((select my_place from public.nearby_events where id = pg_temp.ev()), 1, 'a host does not leave the own event');
select pg_temp.sign_in(6);
select is((select my_place from public.nearby_events where id = pg_temp.ev()), 3, 'the third waits');
select pg_temp.sign_in(1);
insert into public.user_blocks (blocked_id) values (pg_temp.person(2));
select pg_temp.sign_in(6);
select is((select my_place from public.nearby_events where id = pg_temp.ev()), 2, 'and moves up when the host blocks the second');
select is((select count(*) from public.notifications where kind = 'place' and item_id = pg_temp.ev()), 1::bigint, 'and is told');
insert into public.user_blocks (blocked_id) values (pg_temp.person(1));
reset role;
select results_eq('select user_id from public.event_participants where event_id = pg_temp.ev()', 'select pg_temp.person(1)', 'blocking the host gives up the place too');
-- What is over stays as it was.
delete from public.user_blocks where blocker_id in (pg_temp.person(1), pg_temp.person(6));
insert into public.event_participants (event_id, user_id) values (pg_temp.ev(), pg_temp.person(6));
alter table public.events disable trigger events_check;
update public.events set starts_at = now() - interval '1 day' where id = pg_temp.ev();
alter table public.events enable trigger events_check;
select pg_temp.sign_in(1);
insert into public.user_blocks (blocked_id) values (pg_temp.person(6));
reset role;
select is((select count(*) from public.event_participants where event_id = pg_temp.ev()), 2::bigint, 'past events do not change');
delete from public.user_blocks where blocker_id = pg_temp.person(1);

-- ---------------------------------------------------------------------------
-- Bookings: on a day the provider works, started on the day itself.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(1);
select public.order_act(pg_temp.person(20), 'accept');
update public.user_profiles set work_days = array[extract(isodow from current_date + 2)]::smallint[] where user_id = auth.uid();
select pg_temp.sign_in(2);
create function pg_temp.schedule(p_days integer, p_day date) returns void language sql as $$
  select public.order_act(pg_temp.person(20), 'schedule', p_at => current_date + p_days + interval '10 hours', p_day => p_day) $$;
select is((select work_days from public.my_orders), array[extract(isodow from current_date + 2)]::smallint[], 'the customer knows the open days');
select throws_ok('select pg_temp.schedule(3, current_date + 3)', '55000', null, 'not on a closed day');
select throws_ok('select pg_temp.schedule(4, current_date + 2)', '55000', null, 'nor by naming another day');
select throws_ok('select pg_temp.schedule(2, null)', '55000', null, 'nor by naming none');
select lives_ok('select pg_temp.schedule(2, current_date + 2)', 'on an open day');
select pg_temp.sign_in(1);
select is((select work_days from public.my_orders), null, 'the provider is not told about days');
select throws_ok($$ select public.order_act(pg_temp.person(20), 'start') $$, '55000', null, 'not days ahead');
reset role;
update public.service_orders set scheduled_at = now() + interval '13 hours' where id = pg_temp.person(20);
select pg_temp.sign_in(1);
select throws_ok($$ select public.order_act(pg_temp.person(20), 'start') $$, '55000', null, 'not 13 hours ahead');
reset role;
update public.service_orders set scheduled_at = now() + interval '11 hours' where id = pg_temp.person(20);
select pg_temp.sign_in(1);
select lives_ok($$ select public.order_act(pg_temp.person(20), 'start') $$, 'a little early is fine');

-- ---------------------------------------------------------------------------
-- A suspended account adds nothing that others see, but can still clean up.
-- ---------------------------------------------------------------------------
update public.user_profiles set work_days = '{1,2,3,4,5,6,7}' where user_id = auth.uid();
insert into public.events (id, title, body, area, starts_at, place_limit) values ('00000000-0000-0000-0000-00000000a904', 'x', 'x', 'x', now() + interval '1 day', 5);
select pg_temp.sign_in(4);
insert into public.posts (id, author_id, body) values ('00000000-0000-0000-0000-00000000a905', auth.uid(), 'Before');
insert into public.events (id, title, body, area, starts_at, place_limit) values ('00000000-0000-0000-0000-00000000a906', 'x', 'x', 'x', now() + interval '1 day', 5);
insert into public.service_listings (title, category, body, radius_km, price) values ('Mine', 'Plumber', 'x', 20, 100);
select pg_temp.sign_in(1);
update public.user_profiles set discovery_radius_km = 20 where user_id = auth.uid();
select public.request_service(pg_temp.person(40), (select id from public.nearby_services where title = 'Mine'), current_date + 3, 'morning', 100);
reset role;
update public.users set status = 'suspended' where id = pg_temp.person(4);
select pg_temp.sign_in(4);
select throws_ok(q, 'NB403', null, what) from (values
  ($$ insert into public.posts (author_id, body) values (auth.uid(), 'x') $$, 'no post'),
  ($$ update public.posts set body = 'y' where author_id = auth.uid() $$, 'no edit'),
  ($$ insert into public.post_comments (post_id, author_id, body) values ('00000000-0000-0000-0000-00000000a901', auth.uid(), 'x') $$, 'no comment'),
  ($$ insert into public.post_likes (post_id, user_id) values ('00000000-0000-0000-0000-00000000a901', auth.uid()) $$, 'no like'),
  ($$ insert into public.help_requests (title, category, body) values ('x', 'Moving help', 'x') $$, 'no help request'),
  ($$ insert into public.help_responses (request_id, message) select id, 'x' from public.nearby_help limit 1 $$, 'no offer'),
  ($$ insert into public.events (title, body, area, starts_at, place_limit) values ('x', 'x', 'x', now() + interval '1 day', 5) $$, 'no event'),
  ($$ update public.events set title = 'y' where id = '00000000-0000-0000-0000-00000000a906' $$, 'no change to one'),
  ($$ insert into public.event_participants (event_id) values ('00000000-0000-0000-0000-00000000a904') $$, 'no place'),
  ($$ insert into public.event_comments (event_id, body) values ('00000000-0000-0000-0000-00000000a904', 'x') $$, 'no question'),
  ($$ insert into public.service_listings (title, category, body, radius_km) values ('x', 'Plumber', 'x', 5) $$, 'no service'),
  ($$ select public.request_service(pg_temp.person(41), (select id from public.nearby_services where provider_id = pg_temp.person(1)), current_date + 3, 'morning', 900) $$, 'no order'),
  ($$ select public.order_act(pg_temp.person(40), 'accept') $$, 'no new work')
) v (q, what);
select lives_ok($$
  update public.posts set deleted_at = now() where author_id = auth.uid();
  update public.events set status = 'cancelled' where id = '00000000-0000-0000-0000-00000000a906';
  insert into public.user_blocks (blocked_id) values (pg_temp.person(6)) $$, 'deleting, cancelling and blocking still work');
select lives_ok($$ select public.order_act(pg_temp.person(40), 'decline') $$, 'and so does saying no');

-- ---------------------------------------------------------------------------
-- Blocks: not found out by muting, and they cover reviews and reasons too.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(7);
reset role;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), 'hardening' || n || '@example.com', jsonb_build_object('display_name', name)
from (values (7, 'Gita Seller'), (8, 'Hugo Buyer'), (10, 'Ines')) v (n, name);
update public.user_profiles set loc_lat = -46.000, loc_lng = -150.000 where user_id in (pg_temp.person(7), pg_temp.person(8), pg_temp.person(10));
insert into public.service_listings (id, provider_id, title, category, body, radius_km, price)
values (pg_temp.person(70), pg_temp.person(7), 'Lamps', 'Electrician', 'x', 20, 100);
insert into public.service_orders (id, listing_id, provider_id, customer_id, title, preferred_day, preferred_part, amount, included, status)
select pg_temp.person(n), pg_temp.person(70), pg_temp.person(7), pg_temp.person(8), 'Lamps', current_date, 'morning', 100, 'Bulbs', s
from (values (71, 'reviewed'), (72, 'accepted'), (73, 'accepted')) v (n, s);
insert into public.service_reviews (order_id, stars, body) values (pg_temp.person(71), 1, 'Would not buy a lamp here again.');

select pg_temp.sign_in(10);
select is((select count(*) from public.provider_reviews where provider_id = pg_temp.person(7)), 1::bigint, 'a neighbour reads the review');
insert into public.user_blocks (blocked_id) values (pg_temp.person(8));
select is((select count(*) from public.provider_reviews where provider_id = pg_temp.person(7)), 0::bigint, 'not one by a person they blocked');

select pg_temp.sign_in(7);
insert into public.user_blocks (blocked_id) values (pg_temp.person(8));
select pg_temp.sign_in(8);
select lives_ok($$ insert into public.user_mutes (muted_id) values (pg_temp.person(7)) $$, 'muting does not tell who blocked me');
select lives_ok($$ select public.order_act(pg_temp.person(72), 'cancel', p_text => 'You will regret this') $$, 'a blocked customer can still cancel');
select is((select reason from public.my_orders where id = pg_temp.person(72)), 'You will regret this', 'and sees the own reason');
select pg_temp.sign_in(7);
select results_eq('select id, status, reason, review, stars from public.my_orders order by id',
  $$ values (pg_temp.person(71), 'reviewed', null::text, null::text, null::smallint), (pg_temp.person(72), 'cancelled', null, null, null),
            (pg_temp.person(73), 'accepted', null, null, null) $$, 'who blocked them reads none of their words');
select public.order_act(pg_temp.person(73), 'cancel', p_text => 'No time');
select is((select reason from public.my_orders where id = pg_temp.person(73)), 'No time', 'but the own ones');
delete from public.user_blocks;
select is((select reason from public.my_orders where id = pg_temp.person(72)), 'You will regret this', 'and all of it again without the block');

-- ---------------------------------------------------------------------------
-- Text that nobody can see is no text.
-- ---------------------------------------------------------------------------
reset role;
select is(private.has_text(t), ok, what) from (values
  ('a', true, 'a letter'), ('.', true, 'a dot'), ('🌻', true, 'an emoji'), ('👩‍👧', true, 'one made of several'), ('سلام', true, 'other scripts'),
  ('', false, 'nothing'), (E' \t\n', false, 'spaces'), (U&'\00A0\2003\3000', false, 'wide spaces'),
  (U&'\200B\200D\2060\FEFF\00AD', false, 'zero width'), (U&'\3164\2800\115F\FFA0', false, 'blank letters'), (U&'\+0E0020\FE0F\202E', false, 'tags and marks')
) v (t, ok, what);
select pg_temp.sign_in(7);
insert into public.events (id, title, body, area, starts_at, place_limit) values ('00000000-0000-0000-0000-00000000a910', 'x', 'x', 'x', now() + interval '1 day', 5);
insert into public.posts (id, author_id, body) values ('00000000-0000-0000-0000-00000000a911', auth.uid(), 'x');
insert into public.help_requests (id, title, category, body) values ('00000000-0000-0000-0000-00000000a912', 'x', 'Moving help', 'x');
select throws_ok(q, '23514', null, 'blank: ' || what) from (values
  ($$ insert into public.posts (author_id, body) values (auth.uid(), U&'\200B') $$, 'post'),
  ($$ insert into public.post_comments (post_id, author_id, body) values ('00000000-0000-0000-0000-00000000a911', auth.uid(), '  ') $$, 'comment'),
  ($$ insert into public.help_requests (title, category, body) values (' ', 'Moving help', 'x') $$, 'help title'),
  ($$ insert into public.help_requests (title, category, body) values ('x', 'Moving help', ' ') $$, 'help text'),
  ($$ insert into public.events (title, body, area, starts_at, place_limit) values (' ', 'x', 'x', now() + interval '1 day', 5) $$, 'event title'),
  ($$ insert into public.events (title, body, area, starts_at, place_limit) values ('x', ' ', 'x', now() + interval '1 day', 5) $$, 'event text'),
  ($$ insert into public.events (title, body, area, starts_at, place_limit) values ('x', 'x', ' ', now() + interval '1 day', 5) $$, 'event place'),
  ($$ insert into public.event_comments (event_id, body) values ('00000000-0000-0000-0000-00000000a910', ' ') $$, 'question'),
  ($$ insert into public.service_listings (title, category, body, radius_km) values (' ', 'Plumber', 'x', 5) $$, 'service title'),
  ($$ insert into public.service_listings (title, category, body, radius_km) values ('x', 'Plumber', ' ', 5) $$, 'service text'),
  ($$ update public.user_profiles set full_name = '   ' where user_id = auth.uid() $$, 'name'),
  ($$ select public.reply_to_review(pg_temp.person(71), ' ') $$, 'reply')
) v (q, what);
select pg_temp.sign_in(8);
select throws_ok($$ insert into public.help_responses (request_id, message) values ('00000000-0000-0000-0000-00000000a912', ' ') $$, '23514', null, 'blank: offer');
select throws_ok($$ select public.send_message(gen_random_uuid(), pg_temp.person(7), U&'\3164', 'order', pg_temp.person(71)) $$, '23514', null, 'blank: message');
reset role;
update public.service_orders set status = 'completed' where id = pg_temp.person(73);
select pg_temp.sign_in(8);
select throws_ok($$ select public.review_order(pg_temp.person(73), 5, repeat(' ', 30)) $$, '23514', null, 'blank: review');

-- ---------------------------------------------------------------------------
-- A reported thing keeps its photo. One report for one thing.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(7);
insert into storage.objects (bucket_id, name) select 'photos', auth.uid() || '/' || n || '.jpg' from unnest(array['bad', 'free', 'cover']) n;
update public.posts set media_paths = array[auth.uid() || '/bad.jpg'] where id = '00000000-0000-0000-0000-00000000a911';
reset role;
update public.events set cover_path = pg_temp.person(7) || '/cover.jpg' where id = '00000000-0000-0000-0000-00000000a910';
-- Like the Storage API does it.
create function pg_temp.deleted() returns text language sql as $$
  select set_config('storage.allow_delete_query', 'true', true);
  with gone as (delete from storage.objects where name like auth.uid() || '/%' returning name)
  select string_agg(split_part(name, '/', 2), ' ' order by name) from gone;
$$;
select pg_temp.sign_in(8);
insert into public.reports (target_type, target_id, reason) values ('event', '00000000-0000-0000-0000-00000000a910', 'spam');
insert into public.reports (target_type, target_id, reason) values ('post', '00000000-0000-0000-0000-00000000a911', 'spam');
select throws_ok($$ insert into public.reports (target_type, target_id, reason) values ('post', '00000000-0000-0000-0000-00000000a911', 'other') $$,
  '23505', null, 'the same report again');
select pg_temp.sign_in(10);
select lives_ok($$ insert into public.reports (target_type, target_id, reason) values ('post', '00000000-0000-0000-0000-00000000a911', 'spam') $$, 'someone else can');
select pg_temp.sign_in(7);
select throws_ok($$ update public.posts set media_paths = '{}' where id = '00000000-0000-0000-0000-00000000a911' $$, '23514', null, 'the photo stays in a reported post');
select lives_ok($$ update public.posts set body = 'y' where id = '00000000-0000-0000-0000-00000000a911' $$, 'its text can change');
update public.posts set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a911';
select is(pg_temp.deleted(), 'free.jpg', 'only the photo nobody reported goes');
select lives_ok('select public.delete_my_account()', 'the account can go all the same');
select is(pg_temp.deleted(), 'bad.jpg cover.jpg', 'and then the last photos');
select pg_temp.sign_in(8);
reset role;
update public.reports set status = 'dismissed' where reporter_id = pg_temp.person(8);
select pg_temp.sign_in(8);
select lives_ok($$ insert into public.reports (target_type, target_id, reason) values ('post', '00000000-0000-0000-0000-00000000a911', 'spam') $$, 'a new report after a decision');

-- ---------------------------------------------------------------------------
-- Long and blank names.
-- ---------------------------------------------------------------------------
select lives_ok($$ update public.user_profiles set full_name = repeat('a', 78) || ' b' where user_id = auth.uid() $$, 'a first name of 78 letters');
select is((select display_name from public.user_profiles), repeat('a', 76) || ' B.', 'is shortened for the others');
reset role;
select lives_ok($$ insert into auth.users (id, email, raw_user_meta_data) values
  (pg_temp.person(11), 'hardening11@example.com', jsonb_build_object('display_name', repeat('a', 78) || ' b')),
  (pg_temp.person(12), 'hardening12@example.com', jsonb_build_object('display_name', repeat('a', 300))),
  (pg_temp.person(13), 'hardening13@example.com', jsonb_build_object('display_name', U&'\200B \3164')),
  (pg_temp.person(14), repeat('e', 64) || '@example.com', '{}') $$, 'sign-up takes any name');
select lives_ok($$ update auth.users set raw_user_meta_data = jsonb_build_object('display_name', repeat('b', 300)) where id = pg_temp.person(11) $$, 'also the second time');
select lives_ok($$ update auth.users set raw_user_meta_data = jsonb_build_object('display_name', U&'\3164') where id = pg_temp.person(12) $$, 'and a blank one');
select results_eq($$ select left(full_name, 13), char_length(full_name) from public.user_profiles
    where user_id in (pg_temp.person(11), pg_temp.person(12), pg_temp.person(13)) order by user_id $$,
  $$ values ('bbbbbbbbbbbbb', 80), ('aaaaaaaaaaaaa', 80), ('hardening13', 11) $$, 'cut to what fits; a blank one changes nothing');

-- ---------------------------------------------------------------------------
-- What was deleted stays deleted, also when a moderator did it.
-- ---------------------------------------------------------------------------
select pg_temp.sign_in(10);
insert into public.posts (id, author_id, body) values ('00000000-0000-0000-0000-00000000a920', auth.uid(), 'x');
insert into public.help_requests (id, title, category, body) values ('00000000-0000-0000-0000-00000000a921', 'x', 'Moving help', 'x');
insert into public.service_listings (id, title, category, body, radius_km) values ('00000000-0000-0000-0000-00000000a922', 'x', 'Plumber', 'x', 5);
insert into public.events (id, title, body, area, starts_at, place_limit) values ('00000000-0000-0000-0000-00000000a923', 'x', 'x', 'x', now() + interval '1 day', 5);
insert into public.event_comments (id, event_id, body) values ('00000000-0000-0000-0000-00000000a924', '00000000-0000-0000-0000-00000000a923', 'x');
select lives_ok($$
  update public.posts set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a920';
  update public.help_requests set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a921';
  update public.service_listings set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a922';
  update public.event_comments set deleted_at = now() where id = '00000000-0000-0000-0000-00000000a924' $$, 'authors delete their own things');
select throws_ok(format('update public.%s set deleted_at = null where id = %L', t, '00000000-0000-0000-0000-00000000a9' || n), '23514', null, t || ': not restored')
from (values ('posts', 20), ('help_requests', 21), ('service_listings', 22), ('event_comments', 24)) v (t, n);

select * from finish();
rollback;
