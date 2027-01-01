-- Author names, edits, blocks and reports. Run with: supabase test db
begin;
select plan(28);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000001a', 'amina.f@example.com', '{"display_name": "Amina"}'),
  ('00000000-0000-0000-0000-00000000001b', 'bilal.f@example.com', '{"display_name": "Bilal"}');
-- Middle of the ocean, away from any other local test data. Same spot for both.
update public.user_profiles set loc_lat = -40.000, loc_lng = -120.000
where user_id::text like '00000000-0000-0000-0000-00000000001_';
insert into public.posts (id, author_id, body, created_at) values
  ('00000000-0000-0000-0000-0000000001f1', '00000000-0000-0000-0000-00000000001a', 'New post', now()),
  ('00000000-0000-0000-0000-0000000001f2', '00000000-0000-0000-0000-00000000001a', 'Old post', now() - interval '2 days');

create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', '00000000-0000-0000-0000-00000000001' || who,
                             'role', 'authenticated')::text, true);
$$;

-- Bilal reads, likes and comments
select pg_temp.sign_in('b');
select results_eq('select body, author_name, distance_km, liked from public.feed_posts order by created_at desc',
  $$ values ('New post', 'Amina', 1::numeric, false), ('Old post', 'Amina', 1::numeric, false) $$, 'the feed has names and never shows 0 km');
select lives_ok($$ insert into public.post_likes values ('00000000-0000-0000-0000-0000000001f1', auth.uid()) $$, 'like');
select is((select liked from public.feed_posts where body = 'New post'), true, 'the own like is marked');
select lives_ok($$ insert into public.post_comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000001f1', auth.uid(), 'Hello Amina') $$, 'comment');
select results_eq('select author_name, body from public.feed_comments', $$ values ('Bilal', 'Hello Amina') $$, 'comments have names');
select ok(not has_table_privilege('authenticated', 'public.feed_comments', 'UPDATE'), 'the comment view is read-only');
select ok(not has_table_privilege('authenticated', 'public.feed_posts', 'DELETE'), 'the feed view is still read-only');
update public.posts set body = 'Hacked';
select is((select count(*)::int from public.feed_posts where body = 'Hacked'), 0, 'others cannot edit a post');

-- Reports
select lives_ok($$ insert into public.reports (target_type, target_id, reason)
  values ('post', '00000000-0000-0000-0000-0000000001f1', 'spam') $$, 'report');
select throws_ok('select * from public.reports', '42501', null, 'reports are not readable');
select throws_ok($$ insert into public.reports (reporter_id, target_type, target_id, reason)
  values ('00000000-0000-0000-0000-00000000001a', 'post', '00000000-0000-0000-0000-0000000001f1', 'spam') $$, '42501', null, 'nobody can report as someone else');

-- Amina
select pg_temp.sign_in('a');
select is((select distance_km from public.feed_posts where body = 'New post'), 0::numeric, 'own posts are at 0 km');
select is((select edited_at from public.feed_posts where body = 'New post'), null, 'a like does not mark a post as edited');
select lives_ok($$ update public.posts set body = 'Edited post' where body = 'New post' $$, 'a new post can be edited');
select isnt((select edited_at from public.feed_posts where body = 'Edited post'), null, 'the edit is marked');
select throws_ok($$ update public.posts set body = 'Too late' where body = 'Old post' $$, '23514', null, 'an old post cannot be edited');
select lives_ok($$ update public.posts set deleted_at = now() where body = 'Old post' $$, 'an old post can be deleted');
select is((select count(*)::int from public.feed_comments), 1, 'the author reads comments');
select is((select count(*)::int from public.post_comments), 0, 'comments of others come only from the view');
select lives_ok($$ update public.user_profiles set neighbourhood = 'Maple Park' where user_id = auth.uid() $$, 'neighbourhood is saved');

-- Block
select throws_ok($$ insert into public.user_blocks (blocked_id) values (auth.uid()) $$, '23514', null, 'nobody blocks themselves');
select lives_ok($$ insert into public.user_blocks (blocked_id) values ('00000000-0000-0000-0000-00000000001b') $$, 'block');
select is((select count(*)::int from public.feed_comments), 0, 'comments of a blocked person are hidden');

select pg_temp.sign_in('b');
select is((select count(*)::int from public.feed_posts), 0, 'the blocked person does not see the posts');
select is((select count(*)::int from public.user_blocks), 0, 'the blocked person cannot see the block');
select throws_ok($$ select private.can_see_author('00000000-0000-0000-0000-00000000001a') $$, '42501', null, 'nor ask about it');
select throws_ok($$ insert into public.post_comments (post_id, author_id, body)
  values ('00000000-0000-0000-0000-0000000001f1', auth.uid(), 'Again') $$, '42501', null, 'nor comment');

select pg_temp.sign_in('a');
delete from public.user_blocks;
select is((select count(*)::int from public.feed_comments), 1, 'unblocking brings comments back');

select * from finish();
rollback;
