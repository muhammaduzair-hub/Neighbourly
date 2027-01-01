-- Names, profiles, deleting an account and the limit on new conversations.
-- Run with: supabase test db
begin;
select plan(36);

create function pg_temp.person(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-0000000006' || to_char(n, 'FM00'))::uuid;
$$;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), n || '.p@example.com',
       json_build_object('display_name', case n when 1 then 'Amina Khan' when 2 then 'Bilal' when 3 then ' anna  maria lopez '
                                         else 'Person ' || n end)::jsonb
from generate_series(1, 14) n;
-- In the ocean, away from other local test data.
update public.user_profiles set loc_lat = -48.000, loc_lng = -133.000
where user_id::text like '00000000-0000-0000-0000-0000000006__';
create function pg_temp.sign_in(n integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(n), 'role', 'authenticated')::text, true);
$$;

-- Names -----------------------------------------------------------------------
select is((select display_name from public.user_profiles where user_id = pg_temp.person(1)), 'Amina K.', 'the surname is hidden from the start');
select is((select display_name from public.user_profiles where user_id = pg_temp.person(2)), 'Bilal', 'one name stays');
select is((select display_name from public.user_profiles where user_id = pg_temp.person(3)), 'anna L.', 'first and last of several');
select pg_temp.sign_in(1);
insert into public.posts (author_id, body) values (auth.uid(), 'Drill to lend');
select is((select full_name from public.my_profile_private()), 'Amina Khan', 'the owner reads the full name');
select throws_ok($$ select full_name from public.user_profiles $$, '42501', null, 'not from the table');
select throws_ok($$ update public.user_profiles set display_name = 'X' where user_id = auth.uid() $$, '42501', null, 'the shown name cannot be written');
update public.user_profiles set full_name = 'Amina Malik' where user_id = auth.uid();
select is((select display_name from public.user_profiles where user_id = auth.uid()), 'Amina M.', 'it follows the full name');
select pg_temp.sign_in(2);
select is((select author_name from public.feed_posts where author_id = pg_temp.person(1)), 'Amina M.', 'neighbours see the short one');
select pg_temp.sign_in(1);
update public.user_profiles set privacy_settings = '{"show_full_name": true}' where user_id = auth.uid();
select pg_temp.sign_in(2);
select is((select author_name from public.feed_posts where author_id = pg_temp.person(1)), 'Amina Malik', 'or the full one when switched on');
select pg_temp.sign_in(1);
select lives_ok($$ update public.user_profiles set privacy_settings = '{"show_full_name": "maybe"}' where user_id = auth.uid() $$, 'nonsense does not fail');
select is((select display_name from public.user_profiles where user_id = auth.uid()), 'Amina M.', 'and counts as off');
select lives_ok($$ update public.user_profiles set privacy_settings = '5' where user_id = auth.uid() $$, 'nor does a number');

-- Profiles of others -------------------------------------------------------------
select pg_temp.sign_in(2);
select is((select count(*) from public.user_profiles), 1::bigint, 'only the own profile can be read');
insert into public.user_blocks (blocked_id) values (pg_temp.person(3));
select is((select name from public.my_hidden_people), (select 'anna L.'), 'the block list only gives the name');
delete from public.user_blocks;

-- The limit: persons 3 to 14 each share a post ------------------------------------
reset role;
insert into public.posts (author_id, body) select pg_temp.person(n), 'Hello' from generate_series(3, 14) n;
create temporary table item as select author_id, id from public.posts where author_id::text like '00000000-0000-0000-0000-0000000006__';
grant select on item to authenticated;
create function pg_temp.write_to(n integer) returns uuid language sql as $$
  select public.send_message(gen_random_uuid(), pg_temp.person(n), 'Hi', 'post', (select id from item where author_id = pg_temp.person(n)));
$$;
select pg_temp.sign_in(3);
select lives_ok($$ select pg_temp.write_to(1) $$, 'someone writes to Amina');
select pg_temp.sign_in(1);
select lives_ok($$ select pg_temp.write_to(3) $$, 'she answers');
select lives_ok($$ select pg_temp.write_to(n) from generate_series(4, 13) n $$, 'and writes to ten others');
select throws_ok($$ select pg_temp.write_to(14) $$, 'PT429', null, 'not to an eleventh');
select lives_ok($$ select pg_temp.write_to(13) $$, 'still to the ones before');
select lives_ok($$ select public.send_message(gen_random_uuid(), pg_temp.person(3), 'Yes') $$, 'and to who wrote first');
select pg_temp.sign_in(14);
insert into public.help_requests (title, category, body) values ('Ladder', 'Tools & DIY', 'For an hour');
select pg_temp.sign_in(1);
select throws_ok($$ select public.send_message(gen_random_uuid(), pg_temp.person(14), 'Hi', 'help', (select id from public.nearby_help where author_id = pg_temp.person(14))) $$, 'PT429', null, 'whatever it is about');
reset role;
update public.conversations set created_at = now() - interval '25 hours' where started_by = pg_temp.person(1);
select pg_temp.sign_in(1);
select lives_ok($$ select pg_temp.write_to(14) $$, 'a day later it goes on');

-- Deleting an account --------------------------------------------------------------
-- Amina takes part everywhere: she comments, likes, reports, helps, hosts and joins.
insert into public.post_comments (post_id, author_id, body) select id, auth.uid(), 'Nice' from item where author_id = pg_temp.person(2) or author_id = pg_temp.person(3) or author_id = pg_temp.person(1);
insert into public.post_likes (post_id, user_id) select id, auth.uid() from item where author_id = pg_temp.person(3);
insert into public.help_responses (request_id, message) select id, 'I can' from public.nearby_help where author_id = pg_temp.person(14);
insert into public.events (title, body, area, starts_at, place_limit) values ('Dinner', 'X', 'Hall', now() + interval '2 days', 2);
insert into public.reports (target_type, target_id, reason) values ('user', pg_temp.person(4), 'spam');
select pg_temp.sign_in(14);
update public.help_requests set helper_id = pg_temp.person(1), address = 'River Rd 5' where author_id = auth.uid();
insert into public.event_participants (event_id) select id from public.nearby_events where title = 'Dinner';
select pg_temp.sign_in(4);
insert into public.event_participants (event_id) select id from public.nearby_events where title = 'Dinner';
reset role;
insert into storage.objects (bucket_id, name) values ('photos', pg_temp.person(1) || '/a.jpg'), ('photos', pg_temp.person(2) || '/b.jpg');

select pg_temp.sign_in(1);
select throws_ok($$ select public.delete_my_account() $$, '55006', null, 'photos have to go first');
reset role;
set local storage.allow_delete_query = 'true';
delete from storage.objects where name = pg_temp.person(1) || '/a.jpg';
select pg_temp.sign_in(1);
select lives_ok($$ select public.delete_my_account() $$, 'then the account goes');
select lives_ok($$ select public.delete_my_account() $$, 'asking again is harmless');
select throws_ok(format($$ insert into storage.objects (bucket_id, name) values ('photos', '%s/c.jpg') $$, pg_temp.person(1)), '42501', null, 'the old sign-in leaves no new photos');
select throws_ok($$ insert into public.posts (author_id, body) values (auth.uid(), 'Boo') $$, null, null, 'or posts');
reset role;
select is((select count(*) from auth.users where id = pg_temp.person(1)) + (select count(*) from public.user_profiles where user_id = pg_temp.person(1)), 0::bigint, 'nothing left of the account');
select is((select count(*) from public.posts where author_id = pg_temp.person(1)) + (select count(*) from public.events where author_id = pg_temp.person(1)), 0::bigint, 'of what they shared');
select is((select count(*) from public.conversations where pg_temp.person(1) in (low_id, high_id)) + (select count(*) from public.messages where sender_id = pg_temp.person(1)), 0::bigint, 'or of what they wrote');
select is((select row(like_count, comment_count)::text from public.posts where author_id = pg_temp.person(3)), '(0,0)', 'counts on posts of others are right');
select is((select row(status, helper_id, address)::text from public.help_requests where author_id = pg_temp.person(14)), '(open,,)', 'a request they helped with opens again');
select is((select row(reporter_id, target_id)::text from public.reports where target_id = pg_temp.person(4)), format('(,%s)', pg_temp.person(4)), 'a report stays without their name');
select is((select count(*) from public.user_profiles where user_id::text like '00000000-0000-0000-0000-0000000006__'), 13::bigint, 'everybody else is still there');
select ok(not has_function_privilege('anon', 'public.delete_my_account()', 'execute'), 'not for signed-out callers');
select ok(not has_function_privilege('authenticated', 'private.set_shown_name()', 'execute'), 'helpers stay closed');
select * from finish();
rollback;
