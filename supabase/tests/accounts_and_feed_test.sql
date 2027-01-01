-- Accounts, location privacy and feed visibility. Run with: supabase test db
begin;
select plan(27);

-- Three neighbours: Amina and Bilal about 3 km apart, Chen about 100 km away.
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'amina@example.com', '{"display_name": "Amina"}'),
  ('00000000-0000-0000-0000-00000000000b', 'bilal@example.com', '{}'),
  ('00000000-0000-0000-0000-00000000000c', 'chen@example.com', '{"display_name": "Chen"}');

-- Bilal has a location from the start, so posting as him can only fail on the author rule.
update public.user_profiles set loc_lat = 31.527, loc_lng = 74.300 where user_id = '00000000-0000-0000-0000-00000000000b';

create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', '00000000-0000-0000-0000-00000000000' || who,
                             'role', 'authenticated')::text, true);
$$;

-- Signup trigger
select is((select count(*)::int from public.users where id::text like '00000000-0000-0000-0000-00000000000_'), 3, 'signup creates account rows');
select is((select display_name from public.user_profiles where user_id = '00000000-0000-0000-0000-00000000000a'), 'Amina', 'name comes from sign-up');
select is((select display_name from public.user_profiles where user_id = '00000000-0000-0000-0000-00000000000b'), 'bilal', 'name falls back to the email');

-- Accounts
select pg_temp.sign_in('a');
select is((select count(*)::int from public.users), 1, 'only the own account row is readable');
select lives_ok($$ update public.users set is_provider = true where id = auth.uid() $$, 'a user can become a provider');
select is((select is_provider from public.users), true, 'the provider flag is saved');
select throws_ok($$ update public.users set status = 'deleted' where id = auth.uid() $$, '42501', null, 'a user cannot change the own status');

-- Location
select throws_ok($$ insert into public.posts (author_id, body) values (auth.uid(), 'No location') $$, '23514', null, 'posting needs a location');
select lives_ok($$ update public.user_profiles set loc_lat = 31.500, loc_lng = 74.300 where user_id = auth.uid() $$, 'a user can set the own location');
select throws_ok($$ select loc_lat from public.user_profiles $$, '42501', null, 'coordinates are not readable');
select throws_ok($$ update public.user_profiles set rating_avg = 5 where user_id = auth.uid() $$, '42501', null, 'a user cannot set the own rating');
select is((select loc_lat from public.my_profile_private()), 31.500, 'the owner reads the own location');

select lives_ok($$ insert into public.posts (author_id, body) values (auth.uid(), 'Hello') $$, 'a user can post');
select throws_ok($$ insert into public.posts (author_id, body)
  values ('00000000-0000-0000-0000-00000000000b', 'Fake') $$, '42501', null, 'a user cannot post as someone else');

-- A known id for the checks below; clients cannot choose it.
reset role;
update public.posts set id = '00000000-0000-0000-0000-0000000000f1'
where author_id = '00000000-0000-0000-0000-00000000000a';

-- Far away
select pg_temp.sign_in('c');
update public.user_profiles set loc_lat = 32.400, loc_lng = 74.300 where user_id = auth.uid();
select is((select count(*)::int from public.feed_posts), 0, 'a post outside the radius is hidden');
select throws_ok($$ insert into public.post_comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000000f1', auth.uid(), 'Hi') $$, '42501', null, 'a hidden post takes no comments');

-- Nearby
select pg_temp.sign_in('b');
select is((select distance_km from public.feed_posts), 3.0, 'a nearby post shows its rounded distance');
select throws_ok($$ select geo_lat from public.posts $$, '42501', null, 'post coordinates are not readable');
select ok(not has_table_privilege('authenticated', 'public.feed_posts', 'UPDATE'), 'the feed cannot edit posts of others');
select ok(not has_table_privilege('authenticated', 'public.feed_posts', 'DELETE'), 'the feed cannot delete posts of others');
select lives_ok($$ insert into public.post_likes (post_id, user_id)
  values ('00000000-0000-0000-0000-0000000000f1', auth.uid()) $$, 'a nearby post can be liked');
select lives_ok($$ insert into public.post_comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000000f1', auth.uid(), 'Welcome') $$, 'a nearby post can be commented on');
select results_eq('select like_count, comment_count from public.feed_posts', 'values (1, 1)', 'likes and comments are counted');
select lives_ok($$ update public.post_comments set deleted_at = now() where author_id = auth.uid() $$, 'an author can delete a comment');
select is((select comment_count from public.feed_posts), 0, 'a deleted comment is not counted');

-- Soft delete by the author
select pg_temp.sign_in('a');
update public.posts set deleted_at = now() where author_id = auth.uid();
select is((select count(*)::int from public.feed_posts), 0, 'a deleted post leaves the feed');

-- Signed out
reset role;
set local role anon;
select throws_ok('select * from public.feed_posts', '42501', null, 'the feed needs a signed-in user');

select * from finish();
rollback;
