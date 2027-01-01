-- Who can write to whom, and who can read it. Run with: supabase test db
begin;
select plan(39);

insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-0000-0000-00000000004' || k)::uuid, k || '.m@example.com',
       json_build_object('display_name', n)::jsonb
from (values ('a', 'Amina'), ('b', 'Bilal'), ('c', 'Carla'), ('d', 'Dina')) v(k, n);
-- In the ocean, away from other local test data. Carla is about 1,100 km from the others.
update public.user_profiles set loc_lat = -46.000, loc_lng = -131.000
where user_id::text like '00000000-0000-0000-0000-00000000004_';
update public.user_profiles set loc_lat = -56.000
where user_id = '00000000-0000-0000-0000-00000000004c';

create function pg_temp.person(who text) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-00000000004' || who)::uuid;
$$;
create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(who), 'role', 'authenticated')::text, true);
$$;
create temporary table item (kind text, id uuid);
grant select on item to authenticated;
create function pg_temp.item(k text) returns uuid language sql as $$ select id from item where kind = k $$;
create function pg_temp.msg(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-0000000004' || to_char(n, 'FM00'))::uuid $$;
create function pg_temp.send(n integer, who text, body text, k text default null) returns uuid
language sql as $$ select public.send_message(pg_temp.msg(n), pg_temp.person(who), body, k, pg_temp.item(k)) $$;

-- Amina shares one of each, Bilal offers to help.
select pg_temp.sign_in('a');
insert into public.posts (author_id, body) values (auth.uid(), 'Drill to lend');
insert into public.help_requests (title, category, body) values ('Ladder', 'Tools & DIY', 'For an hour');
insert into public.events (title, body, area, starts_at, place_limit) values ('Dinner', 'X', 'Hall', now() + interval '2 days', 5);
reset role;
insert into item select 'post', id from public.posts where author_id = pg_temp.person('a')
  union all select 'help', id from public.help_requests where author_id = pg_temp.person('a')
  union all select 'event', id from public.events where author_id = pg_temp.person('a');
select pg_temp.sign_in('b');
insert into public.help_responses (request_id, message) values (pg_temp.item('help'), 'I have one');

-- Starting ------------------------------------------------------------------
select throws_ok($$ select pg_temp.send(1, 'a', 'Hi') $$, '42501', null, 'not without something they shared');
select throws_ok($$ select pg_temp.send(1, 'd', 'Hi', 'post') $$, '42501', null, 'nor with something of someone else');
select throws_ok($$ select pg_temp.send(1, 'b', 'Hi', 'post') $$, '42501', null, 'nor to oneself');
select throws_ok($$ select public.send_message(pg_temp.msg(1), pg_temp.person('a'), 'Hi', 'user', pg_temp.person('a')) $$, '42501', null, 'nor from any other kind of thing');
select pg_temp.sign_in('c');
select throws_ok($$ select pg_temp.send(1, 'a', 'Hi', 'post') $$, '42501', null, 'nor from outside the radius');
select throws_ok($$ select pg_temp.send(1, 'a', 'Hi', 'help') $$, '42501', null, 'for help requests too');
select throws_ok($$ select pg_temp.send(1, 'a', 'Hi', 'event') $$, '42501', null, 'and for events');
select pg_temp.sign_in('a');
select throws_ok($$ select pg_temp.send(1, 'd', 'Hi', 'help') $$, '42501', null, 'the author cannot write to someone who did not offer');
select pg_temp.sign_in('d');
select throws_ok($$ select pg_temp.send(1, 'b', 'Hi', 'help') $$, '42501', null, 'other neighbours cannot write to the helper');

select pg_temp.sign_in('b');
select lives_ok($$ select pg_temp.send(1, 'a', 'Is it free?', 'post') $$, 'write about a post');
select is(pg_temp.send(1, 'a', 'Is it free?', 'post'), (select id from public.my_conversations), 'sending again gives the same conversation');
select is((select count(*) from public.messages), 1::bigint, 'and no second message');
select lives_ok($$ select pg_temp.send(2, 'a', 'Tonight?') $$, 'later messages need no item');
select throws_ok($$ select pg_temp.send(3, 'a', E' \n ') $$, '23514', null, 'no empty messages');
select throws_ok($$ select pg_temp.send(3, 'a', repeat('x', 501)) $$, '23514', null, 'nor endless ones');

-- Reading -------------------------------------------------------------------
select pg_temp.sign_in('a');
select is((select row(other_name, about_type, about_title, last_body, unread, other_read_at)::text from public.my_conversations),
  '(Bilal,post,"Drill to lend",Tonight?,2,)', 'the inbox of the other');
select lives_ok($$ select public.mark_read(pg_temp.msg(1)) $$, 'read the first');
select is((select unread from public.my_conversations), 1, 'one is left');
select public.mark_read(pg_temp.msg(2));
select public.mark_read(pg_temp.msg(1));
select is((select unread from public.my_conversations), 0, 'reading never goes back');
select pg_temp.sign_in('b');
select is((select other_read_at from public.my_conversations), (select created_at from public.messages where id = pg_temp.msg(2)), 'the sender sees that it was read');
select is((select unread from public.my_conversations), 0, 'own messages are not unread');

select pg_temp.sign_in('d');
select is((select count(*) from public.my_conversations), 0::bigint, 'others see no conversation');
select is((select count(*) from public.messages), 0::bigint, 'no messages');
select is((select count(*) from public.conversations), 0::bigint, 'and not that there is one');
select public.mark_read(pg_temp.msg(2));
select lives_ok($$ select pg_temp.send(1, 'a', 'Mine', 'post') $$, 'an id that is taken');
reset role;
select is((select body from public.messages where id = pg_temp.msg(1)), 'Is it free?', 'changes no message');
select pg_temp.sign_in('d');
select is((select count(*) from public.my_conversations), 0::bigint, 'and an empty conversation is not listed');

-- Only through the functions --------------------------------------------------
select throws_ok($$ insert into public.messages (id, conversation_id, sender_id, body) select pg_temp.msg(9), pg_temp.msg(9), pg_temp.person('a'), 'X' $$, '42501', null, 'no direct messages');
select throws_ok($$ update public.messages set body = 'X' $$, '42501', null, 'no edits');
select throws_ok($$ delete from public.conversations $$, '42501', null, 'no deleting');
set local role anon;
select throws_ok($$ select * from public.my_conversations $$, '42501', null, 'nothing without signing in');
select throws_ok($$ select public.mark_read(pg_temp.msg(1)) $$, '42501', null, 'at all');

-- The author writes to the one who offered. One conversation per pair. ---------
select pg_temp.sign_in('a');
select lives_ok($$ select pg_temp.send(4, 'b', 'Can you come at 9?', 'help') $$, 'the author writes to a helper');
select is((select string_agg(about_title || ' ' || unread, ',') from public.my_conversations), 'Ladder 0', 'in the same conversation');
update public.help_requests set deleted_at = now() where id = pg_temp.item('help');
select is((select about_title from public.my_conversations), null, 'the title goes with the request');

-- Blocks --------------------------------------------------------------------
insert into public.user_blocks (blocked_id) values (pg_temp.person('b'));
select is((select count(*) from public.messages), 0::bigint, 'a block hides the messages');
select pg_temp.sign_in('b');
select is((select count(*) from public.my_conversations), 0::bigint, 'on both sides');
select throws_ok($$ select pg_temp.send(5, 'a', 'Hello?') $$, '42501', null, 'and stops new ones');
select pg_temp.sign_in('a');
delete from public.user_blocks;
select is((select count(*) from public.messages), 3::bigint, 'unblocking brings them back');

select * from finish();
rollback;
