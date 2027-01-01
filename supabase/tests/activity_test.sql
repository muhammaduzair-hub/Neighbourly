-- What lands in whose activity list. Run with: supabase test db
begin;
select plan(38);

insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-0000-0000-00000000005' || k)::uuid, k || '.n@example.com',
       json_build_object('display_name', n)::jsonb
from (values ('a', 'Amina'), ('b', 'Bilal'), ('c', 'Carla'), ('d', 'Dina')) v(k, n);
-- In the ocean, away from other local test data.
update public.user_profiles set loc_lat = -47.000, loc_lng = -132.000
where user_id::text like '00000000-0000-0000-0000-00000000005_';

create function pg_temp.person(who text) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-00000000005' || who)::uuid;
$$;
create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(who), 'role', 'authenticated')::text, true);
$$;
create temporary table item (kind text, id uuid);
grant select on item to authenticated;
create function pg_temp.item(k text) returns uuid language sql as $$ select id from item where kind = k $$;
-- The list, newest first, unread ones with a star.
create function pg_temp.list() returns text language sql as $$
  select coalesce(string_agg(concat_ws(' ', actor_name, kind, title) || case when read then '' else '*' end,
                             ', ' order by created_at desc), '')
  from public.my_activity $$;

select pg_temp.sign_in('a');
insert into public.posts (author_id, body) values (auth.uid(), 'Drill');
insert into public.help_requests (title, category, body) values ('Ladder', 'Tools & DIY', 'For an hour');
insert into public.events (title, body, area, starts_at, place_limit) values ('Dinner', 'X', 'Hall', now() + interval '2 days', 2);
reset role;
insert into item select 'post', id from public.posts where author_id = pg_temp.person('a')
  union all select 'help', id from public.help_requests where author_id = pg_temp.person('a')
  union all select 'event', id from public.events where author_id = pg_temp.person('a');
select pg_temp.sign_in('a');
select is(pg_temp.list(), '', 'sharing something tells nobody, not even the host who takes a place');

-- Comments --------------------------------------------------------------------
select pg_temp.sign_in('b');
insert into public.post_comments (post_id, author_id, body) values (pg_temp.item('post'), auth.uid(), 'Free?');
select is(pg_temp.list(), '', 'not told about an own comment');
select pg_temp.sign_in('c');
insert into public.post_comments (post_id, author_id, body) values (pg_temp.item('post'), auth.uid(), 'Me too');
select pg_temp.sign_in('b');
select is(pg_temp.list(), '', 'other people commenting are not told of each other');
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Carla comment Drill*, Bilal comment Drill*', 'the author is told');
select ok((select bool_and(mine) from public.my_activity), 'and that it is their own post');
insert into public.post_comments (post_id, author_id, body) values (pg_temp.item('post'), auth.uid(), 'Yes');
select is((select count(*) from public.my_activity), 2::bigint, 'an answer does not tell oneself');
select pg_temp.sign_in('b');
select is(pg_temp.list(), 'Amina comment Drill*', 'it tells those who commented');
select ok(not (select mine from public.my_activity), 'on a post of someone else');
select pg_temp.sign_in('d');
select is(pg_temp.list(), '', 'and nobody else');

-- Reading, and the same thing again
select pg_temp.sign_in('a');
update public.notifications set read = true;
select is(pg_temp.list(), 'Carla comment Drill, Bilal comment Drill', 'read');
select pg_temp.sign_in('b');
insert into public.post_comments (post_id, author_id, body) values (pg_temp.item('post'), auth.uid(), 'Great');
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Bilal comment Drill*, Carla comment Drill', 'a second comment moves the first up');
select pg_temp.sign_in('c');
update public.post_comments set deleted_at = now() where author_id = auth.uid();
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Bilal comment Drill*', 'a deleted comment is gone');

-- Help ------------------------------------------------------------------------
select pg_temp.sign_in('b');
insert into public.help_responses (request_id, message) values (pg_temp.item('help'), 'I have one');
select pg_temp.sign_in('c');
insert into public.help_responses (request_id, message) values (pg_temp.item('help'), 'Me too');
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Carla offer Ladder*, Bilal offer Ladder*, Bilal comment Drill*', 'offers');
select pg_temp.sign_in('c');
delete from public.help_responses;
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Bilal offer Ladder*, Bilal comment Drill*', 'an offer taken back is gone');
update public.help_requests set helper_id = pg_temp.person('b'), address = 'River Rd 5';
select pg_temp.sign_in('b');
select is(pg_temp.list(), 'Amina chosen Ladder*, Amina comment Drill*', 'the chosen one is told');
select pg_temp.sign_in('a');
update public.help_requests set status = 'resolved';
update public.help_requests set thanked = true;
select pg_temp.sign_in('b');
select is(pg_temp.list(), 'Amina thanked Ladder*, Amina chosen Ladder*, Amina comment Drill*', 'and thanked');
select pg_temp.sign_in('c');
select is(pg_temp.list(), 'Amina comment Drill*', 'others hear nothing of it');

-- Events: two places, Amina has one ---------------------------------------------
reset role; delete from public.notifications;
select pg_temp.sign_in('b'); insert into public.event_participants (event_id) values (pg_temp.item('event'));
select pg_temp.sign_in('c'); insert into public.event_participants (event_id) values (pg_temp.item('event'));
select pg_temp.sign_in('d'); insert into public.event_participants (event_id) values (pg_temp.item('event'));
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Dina joined Dinner*, Carla joined Dinner*, Bilal joined Dinner*', 'the host hears who joined');
select pg_temp.sign_in('d');
delete from public.event_participants;
select pg_temp.sign_in('c');
select is(pg_temp.list(), '', 'someone behind leaving moves nobody up');
select pg_temp.sign_in('d'); insert into public.event_participants (event_id) values (pg_temp.item('event'));
select pg_temp.sign_in('b');
delete from public.event_participants;
select pg_temp.sign_in('c');
select is(pg_temp.list(), 'place Dinner*', 'the next one gets the place');
select pg_temp.sign_in('d');
select is(pg_temp.list(), '', 'the one after does not');
select pg_temp.sign_in('a');
select is(pg_temp.list(), 'Dina joined Dinner*, Carla joined Dinner*', 'who left is gone from the list of the host');

update public.events set title = 'Big dinner';
select pg_temp.sign_in('c');
select is(pg_temp.list(), 'place Big dinner*', 'a new title is no news');
select pg_temp.sign_in('a');
update public.events set starts_at = now() + interval '3 days', place_limit = 5;
select pg_temp.sign_in('c');
select is(pg_temp.list(), 'changed Big dinner*, place Big dinner*', 'a new time is');
select pg_temp.sign_in('d');
select is(pg_temp.list(), 'place Big dinner*, changed Big dinner*', 'more places let the others in');
insert into public.event_comments (event_id, body) values (pg_temp.item('event'), 'Can I bring rice?');
select pg_temp.sign_in('a');
select is((select row(actor_name, kind, item_type, mine)::text from public.my_activity order by created_at desc limit 1),
  '(Dina,comment,event,t)', 'questions reach the host');
insert into public.event_comments (event_id, body) values (pg_temp.item('event'), 'Please do');
update public.events set status = 'cancelled';
select is((select count(*) from public.my_activity where kind in ('cancelled', 'changed', 'place')), 0::bigint, 'the host is not told of own changes');
select pg_temp.sign_in('d');
select is(pg_temp.list(), 'cancelled Big dinner*, Amina comment Big dinner*, place Big dinner*, changed Big dinner*', 'answers and cancelling reach the guests');
delete from public.event_participants;
select is(pg_temp.list(), 'Amina comment Big dinner*', 'not after leaving');
select pg_temp.sign_in('c');
select is((select count(*) from public.my_activity where kind = 'place'), 1::bigint, 'leaving a cancelled event moves nobody up');

-- Who can touch it --------------------------------------------------------------
select throws_ok($$ insert into public.notifications (recipient_id, kind, item_type, item_id) values (pg_temp.person('a'), 'place', 'event', pg_temp.item('event')) $$, '42501', null, 'nobody writes to a list');
select throws_ok($$ update public.notifications set kind = 'offer' $$, '42501', null, 'or changes what it says');
select throws_ok($$ delete from public.notifications $$, '42501', null, 'or deletes');
select throws_ok($$ select private.tell(array[pg_temp.person('a')], 'place', 'event', pg_temp.item('event')) $$, '42501', null, 'or calls the function');
select ok((select bool_and(recipient_id = auth.uid()) from public.notifications), 'people read their own rows');
update public.notifications set read = true;
select pg_temp.sign_in('a');
select ok((select bool_and(not read) from public.notifications), 'and mark only their own as read');

-- Blocks ------------------------------------------------------------------------
select pg_temp.sign_in('d');
insert into public.user_blocks (blocked_id) values (pg_temp.person('a'));
select is(pg_temp.list(), '', 'a block hides everything about the other');
select pg_temp.sign_in('a');
select is((select count(*) from public.my_activity where actor_name = 'Dina')
        + (select count(*) from public.notifications where actor_id = pg_temp.person('d')), 0::bigint, 'both ways');

-- Deleting an account while others wait or are told
reset role;
delete from auth.users where id = pg_temp.person('a');
select * from finish();
rollback;
