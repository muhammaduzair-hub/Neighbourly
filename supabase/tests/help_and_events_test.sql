-- Who can see and change help requests and events. Run with: supabase test db
begin;
select plan(58);
-- As the storage server does when somebody opens a photo.
select set_config('storage.operation', 'storage.object.get_authenticated', true);

insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-0000-0000-00000000003' || k)::uuid, k || '.h@example.com',
       json_build_object('display_name', n)::jsonb
from (values ('a', 'Amina'), ('b', 'Bilal'), ('c', 'Carla'), ('d', 'Dina')) v(k, n);
-- In the ocean, away from other local test data. Carla is about 1,100 km from the others.
update public.user_profiles set loc_lat = -46.000, loc_lng = -121.000
where user_id::text like '00000000-0000-0000-0000-00000000003_';
update public.user_profiles set loc_lat = -56.000
where user_id = '00000000-0000-0000-0000-00000000003c';

create function pg_temp.person(who text) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-00000000003' || who)::uuid;
$$;
create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(who), 'role', 'authenticated')::text, true);
$$;
create function pg_temp.help_id() returns uuid language sql as $$
  select id from public.nearby_help where title = 'Ladder' $$;
create function pg_temp.event_id() returns uuid language sql as $$
  select id from public.nearby_events where title = 'Dinner' $$;

-- Help requests -------------------------------------------------------------
select pg_temp.sign_in('a');
select lives_ok($$ insert into public.help_requests (title, category, body) values ('Ladder', 'Tools & DIY', 'For an hour') $$, 'ask for help');
select throws_ok($$ insert into public.help_requests (title, category, body, preferred_at) values ('X', 'Tools & DIY', 'Y', 'infinity') $$, '23514', null, 'no endless dates');
select throws_ok($$ insert into public.help_requests (author_id, title, category, body) values (pg_temp.person('b'), 'X', 'Tools & DIY', 'Y') $$, '42501', null, 'not in the name of someone else');
select throws_ok($$ insert into public.help_requests (title, category, body, media_paths) values ('X', 'Tools & DIY', 'Y', array[pg_temp.person('b') || '/x.jpg']) $$, '23514', null, 'nor with their photo');
select throws_ok($$ insert into public.help_responses (request_id, message) values (pg_temp.help_id(), 'Me') $$, '42501', null, 'nobody helps themselves');

select pg_temp.sign_in('b');
select is((select distance_km from public.nearby_help where title = 'Ladder'), 1::numeric, 'a neighbour sees it, never at 0 km');
select throws_ok($$ select geo_lat from public.help_requests $$, '42501', null, 'without coordinates');
select throws_ok($$ select address from public.help_requests $$, '42501', null, 'and without the address');
select lives_ok($$ insert into public.help_responses (request_id, message) values (pg_temp.help_id(), 'I have one') $$, 'offer');
select throws_ok($$ insert into public.help_responses (request_id, message) values (pg_temp.help_id(), 'Again') $$, '23505', null, 'one offer each');
select pg_temp.sign_in('d');
select lives_ok($$ insert into public.help_responses (request_id, message) values (pg_temp.help_id(), 'Me too') $$, 'a second offer');
select throws_ok($$ insert into public.help_responses (request_id, helper_id, message) values (pg_temp.help_id(), pg_temp.person('c'), 'X') $$, '42501', null, 'no offers for others');
select pg_temp.sign_in('c');
select is(pg_temp.help_id(), null, 'outside the radius nobody sees it');
select is((select count(*) from public.help_offers where helper_id in (pg_temp.person('b'), pg_temp.person('d'))), 0::bigint, 'nor its offers');

select pg_temp.sign_in('a');
select is((select response_count from public.nearby_help where title = 'Ladder'), 2, 'two offers');
select throws_ok($$ update public.help_requests set helper_id = pg_temp.person('c') where id = pg_temp.help_id() $$, '23503', null, 'only someone who offered can be chosen');
select lives_ok($$ update public.help_requests set helper_id = pg_temp.person('b'), address = 'Elm Rd 5' where id = pg_temp.help_id() $$, 'choose a helper');
select pg_temp.sign_in('b');
select is((select address from public.nearby_help where title = 'Ladder'), 'Elm Rd 5', 'the helper gets the address');
update public.user_profiles set loc_lat = -56.000 where user_id = auth.uid();
select isnt(pg_temp.help_id(), null, 'and keeps it when they move away');
update public.user_profiles set loc_lat = -46.000 where user_id = auth.uid();
update public.help_requests set status = 'resolved', address = 'Hacked' where id = pg_temp.help_id();
select pg_temp.sign_in('d');
select is((select address from public.nearby_help where title = 'Ladder'), null, 'nobody else does');
select is((select helper_id from public.nearby_help where title = 'Ladder'), pg_temp.person('b'), 'but they see who was chosen');
delete from public.help_responses where helper_id = pg_temp.person('b');

select pg_temp.sign_in('a');
select is((select status || ' ' || address from public.nearby_help where title = 'Ladder'), 'open Elm Rd 5', 'others change nothing');
select pg_temp.sign_in('b');
delete from public.help_responses;
select pg_temp.sign_in('a');
select ok((select helper_id is null and address is null and response_count = 1 from public.nearby_help where title = 'Ladder'), 'an offer taken back frees the request and removes the address');
update public.help_requests set helper_id = pg_temp.person('d'), address = 'Elm Rd 5' where id = pg_temp.help_id();
select pg_temp.sign_in('b');
select throws_ok($$ insert into public.help_responses (request_id, message) values (pg_temp.help_id(), 'Late') $$, '42501', null, 'no offers once someone is chosen');
select pg_temp.sign_in('a');
select lives_ok($$ update public.help_requests set status = 'resolved' where id = pg_temp.help_id() $$, 'resolve');
select is((select address from public.nearby_help where title = 'Ladder'), null, 'the address goes when it is done');
select throws_ok($$ update public.help_requests set status = 'open' where id = pg_temp.help_id() $$, '23514', null, 'resolved stays resolved');
select pg_temp.sign_in('d');
delete from public.help_responses;
select is((select count(*) from public.help_offers where helper_id = auth.uid()), 1::bigint, 'and so does the offer');
reset role;
select lives_ok($$ delete from auth.users where id = pg_temp.person('d') $$, 'a helper can delete their account');
select pg_temp.sign_in('a');
update public.help_requests set deleted_at = now() where id = pg_temp.help_id();
select is(pg_temp.help_id(), null, 'a deleted request is gone');

-- Events --------------------------------------------------------------------
reset role;
insert into auth.users (id, email, raw_user_meta_data)
values (pg_temp.person('e'), 'e.h@example.com', '{"display_name": "Emil"}');
update public.user_profiles set loc_lat = -46.000, loc_lng = -121.000 where user_id = pg_temp.person('e');

select pg_temp.sign_in('a');
select lives_ok($$ insert into public.events (title, body, area, address, starts_at, place_limit)
  values ('Dinner', 'Bring a dish', 'Park hall', 'Park Rd 1', now() + interval '2 days', 2) $$, 'create an event');
select throws_ok($$ insert into public.events (title, body, area, starts_at, place_limit) values ('X', 'Y', 'Z', now() - interval '1 hour', 2) $$, '23514', null, 'not in the past');
select throws_ok($$ insert into public.events (title, body, area, starts_at, place_limit) values ('X', 'Y', 'Z', 'infinity', 2) $$, '23514', null, 'nor at no time');
select throws_ok($$ insert into public.events (title, body, area, starts_at, place_limit, cover_path) values ('X', 'Y', 'Z', now() + interval '1 day', 2, pg_temp.person('b') || '/x.jpg') $$, '23514', null, 'nor with a photo of someone else');
select is((select my_place || '/' || going_count from public.nearby_events where title = 'Dinner'), '1/1', 'the host is going');

select pg_temp.sign_in('b');
select is((select address from public.nearby_events where title = 'Dinner'), null, 'no address before joining');
select throws_ok($$ select address from public.events $$, '42501', null, 'not in the table either');
select lives_ok($$ insert into public.event_participants (event_id) values (pg_temp.event_id()) $$, 'join');
select throws_ok($$ insert into public.event_participants (event_id, created_at) values (pg_temp.event_id(), '2020-01-01') $$, '42501', null, 'nobody jumps the queue');
select is((select address from public.nearby_events where title = 'Dinner'), 'Park Rd 1', 'people going get the address');
select pg_temp.sign_in('e');
insert into public.event_participants (event_id) values (pg_temp.event_id());
select is((select my_place || '/' || going_count || coalesce(address, '') from public.nearby_events where title = 'Dinner'), '3/2', 'the third of two places waits, without the address');
select is((select string_agg(name, ' ' order by place) from public.event_people where event_id = pg_temp.event_id()), 'Amina Bilal', 'people going are listed');
select pg_temp.sign_in('c');
select is(pg_temp.event_id(), null, 'outside the radius nobody sees it');

select pg_temp.sign_in('b');
update public.user_profiles set privacy_settings = '{"show_events_rsvp": false}' where user_id = auth.uid();
select pg_temp.sign_in('e');
select is((select string_agg(name, ' ' order by place) from public.event_people where event_id = pg_temp.event_id()), 'Amina', 'unless they do not want to be');
select pg_temp.sign_in('a');
select is((select string_agg(name, ' ' order by place) from public.event_people where event_id = pg_temp.event_id()), 'Amina Bilal', 'the host still sees them');
select pg_temp.sign_in('b');
update public.user_profiles set privacy_settings = '{"show_events_rsvp": "maybe"}' where user_id = auth.uid();
select lives_ok($$ select * from public.event_people $$, 'a strange setting breaks nothing');

insert into public.event_comments (event_id, body) values (pg_temp.event_id(), 'Vegetarian?');
delete from public.event_participants;
select pg_temp.sign_in('e');
select is((select my_place || address from public.nearby_events where title = 'Dinner'), '2Park Rd 1', 'the next one moves up');
select is((select author_name || ' ' || body from public.event_discussion where event_id = pg_temp.event_id()), 'Bilal Vegetarian?', 'the discussion');
update public.event_comments set deleted_at = now();
update public.events set title = 'Hacked';
select is((select count(*) from public.event_discussion where event_id = pg_temp.event_id()), 1::bigint, 'comments of others stay');

select pg_temp.sign_in('a');
update public.events set place_limit = 5 where id = pg_temp.event_id();
select pg_temp.sign_in('b');
insert into public.event_participants (event_id) values (pg_temp.event_id());
select pg_temp.sign_in('a');
select throws_ok($$ update public.events set place_limit = 2 where id = pg_temp.event_id() $$, '23514', null, 'the limit stays above the people going');
select lives_ok($$ insert into public.user_blocks (blocked_id) values (pg_temp.person('b')) $$, 'block');
select pg_temp.sign_in('b');
select is(pg_temp.event_id(), null, 'a blocked person loses the event and its address');
select pg_temp.sign_in('a');
delete from public.user_blocks;
select lives_ok($$ update public.events set status = 'cancelled' where id = pg_temp.event_id() $$, 'cancel');
select throws_ok($$ update public.events set status = 'scheduled' where id = pg_temp.event_id() $$, '23514', null, 'cancelled stays cancelled');
select pg_temp.sign_in('e');
delete from public.event_participants;
select throws_ok($$ insert into public.event_participants (event_id) values (pg_temp.event_id()) $$, '42501', null, 'and cannot be joined');

-- Photos and grants ---------------------------------------------------------
select pg_temp.sign_in('a');
insert into storage.objects (bucket_id, name) values ('photos', auth.uid() || '/cover.jpg'), ('photos', auth.uid() || '/tool.jpg');
insert into public.events (title, body, area, starts_at, place_limit, cover_path)
  values ('Walk', 'Easy', 'Gate', now() + interval '1 day', 9, auth.uid() || '/cover.jpg');
insert into public.help_requests (title, category, body, media_paths)
  values ('Drill', 'Tools & DIY', 'Soon', array[auth.uid() || '/tool.jpg']);
select pg_temp.sign_in('b');
select is((select count(*) from storage.objects where name like pg_temp.person('a') || '/%'), 2::bigint, 'neighbours open the photos');
select pg_temp.sign_in('c');
select is((select count(*) from storage.objects where name like pg_temp.person('a') || '/%'), 0::bigint, 'others do not');
reset role;
select is((select count(*) from unnest(array['nearby_help', 'help_offers', 'nearby_events', 'event_people', 'event_discussion']) v
           where has_table_privilege('authenticated', 'public.' || v, 'insert, update, delete')
              or has_table_privilege('anon', 'public.' || v, 'select')), 0::bigint, 'the views are read only and need a sign-in');

select * from finish();
rollback;
