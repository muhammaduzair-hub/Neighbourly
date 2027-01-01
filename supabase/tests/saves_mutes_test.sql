-- Saved posts, muted people, notification switches and unused photo files.
-- Run with: supabase test db
begin;
select plan(24);

create function pg_temp.person(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-0000000008' || to_char(n, 'FM00'))::uuid;
$$;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), n || '.s@example.com',
       json_build_object('display_name', (array['Amina Khan', 'Bilal', 'Carla'])[n])::jsonb
from generate_series(1, 3) n;
-- In the ocean, away from other local test data. Carla lives far away.
update public.user_profiles set loc_lat = -46.000, loc_lng = -141.000 where user_id in (pg_temp.person(1), pg_temp.person(2));
update public.user_profiles set loc_lat = -30.000, loc_lng = -141.000 where user_id = pg_temp.person(3);
create function pg_temp.sign_in(n integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(n), 'role', 'authenticated')::text, true);
$$;
insert into public.posts (id, author_id, body, media_paths) values
  (pg_temp.person(11), pg_temp.person(1), 'Of Amina', array[pg_temp.person(1) || '/used.jpg']),
  (pg_temp.person(13), pg_temp.person(3), 'Far away', '{}');

-- Saved posts --------------------------------------------------------------------
select pg_temp.sign_in(2);
insert into public.saved_posts (post_id) values (pg_temp.person(11));
select is((select saved from public.feed_posts where id = pg_temp.person(11)), true, 'the feed says it is saved');
select throws_ok(format('insert into public.saved_posts (post_id) values (%L)', pg_temp.person(13)), '42501', null, 'not what one cannot see');
select throws_ok(format('insert into public.saved_posts (user_id, post_id) values (%L, %L)', pg_temp.person(1), pg_temp.person(11)), '42501', null, 'nor for somebody else');
select pg_temp.sign_in(1);
select is((select saved from public.feed_posts where id = pg_temp.person(11)), false, 'only for the one who saved it');
select is((select count(*) from public.saved_posts), 0::bigint, 'the author is not told');
select pg_temp.sign_in(2);
delete from public.saved_posts;
select is((select saved from public.feed_posts where id = pg_temp.person(11)), false, 'and taken back');

-- Muted people -------------------------------------------------------------------
select pg_temp.sign_in(1);
select throws_ok(format('insert into public.user_mutes (muted_id) values (%L)', pg_temp.person(1)), '23514', null, 'not oneself');
insert into public.user_mutes (muted_id, until) values (pg_temp.person(2), now() + interval '8 hours');
select is((select name from public.my_hidden_people where person_id = pg_temp.person(2)), 'Bilal', 'the list has names');
select pg_temp.sign_in(2);
select is((select count(*) from public.user_mutes), 0::bigint, 'a muted person is not told');
insert into public.post_comments (post_id, author_id, body) values (pg_temp.person(11), auth.uid(), 'One');
select pg_temp.sign_in(1);
select is((select count(*) from public.my_activity), 0::bigint, 'no news from a muted person');
update public.user_mutes set until = now() - interval '1 minute';
select pg_temp.sign_in(2);
insert into public.post_comments (post_id, author_id, body) values (pg_temp.person(11), auth.uid(), 'Two');
select pg_temp.sign_in(1);
select is((select count(*) from public.my_activity), 1::bigint, 'until the time is over');

-- Switches -----------------------------------------------------------------------
delete from public.user_mutes;
select throws_ok($$ update public.user_profiles set notification_settings = '5' where user_id = auth.uid() $$, '23514', null, 'only switches');
update public.user_profiles set notification_settings = '{"post": false}' where user_id = auth.uid();
select is((select notification_settings from public.my_profile_private()), '{"post": false}'::jsonb, 'the switches can be read');
update public.notifications set read = true;
select pg_temp.sign_in(2);
insert into public.post_comments (post_id, author_id, body) values (pg_temp.person(11), auth.uid(), 'Three');
select pg_temp.sign_in(1);
select is((select count(*) from public.my_activity where not read), 0::bigint, 'switched off: no news');
update public.user_profiles set notification_settings = '{"post": "x", "help": false}' where user_id = auth.uid();
select pg_temp.sign_in(2);
insert into public.post_comments (post_id, author_id, body) values (pg_temp.person(11), auth.uid(), 'Four');
select pg_temp.sign_in(1);
select is((select count(*) from public.my_activity where not read), 1::bigint, 'nonsense and other kinds do not count');

-- Unused photo files ---------------------------------------------------------------
reset role;
insert into storage.objects (bucket_id, name, created_at)
select 'photos', pg_temp.person(1) || '/' || f, now() - interval '2 days'
from unnest(array['used.jpg', 'loose.jpg', 'avatar.jpg', 'gone.jpg', 'reported.jpg']) f;
insert into storage.objects (bucket_id, name) values ('photos', pg_temp.person(1) || '/new.jpg');
insert into storage.objects (bucket_id, name, created_at) values ('photos', pg_temp.person(2) || '/loose.jpg', now() - interval '2 days');
update public.user_profiles set avatar_path = pg_temp.person(1) || '/avatar.jpg' where user_id = pg_temp.person(1);
insert into public.posts (id, author_id, body, media_paths, deleted_at) values
  (pg_temp.person(14), pg_temp.person(1), 'Gone', array[pg_temp.person(1) || '/gone.jpg'], now()),
  (pg_temp.person(15), pg_temp.person(1), 'Reported', array[pg_temp.person(1) || '/reported.jpg'], now());
insert into public.reports (reporter_id, target_type, target_id, reason) values (pg_temp.person(2), 'post', pg_temp.person(15), 'unsafe');
select pg_temp.sign_in(1);
select results_eq('select split_part(x, ''/'', 2) from public.my_unused_photos() x order by 1', array['gone.jpg', 'loose.jpg'], 'loose files and those of deleted posts');
reset role;
update public.reports set status = 'actioned' where target_id = pg_temp.person(15);
select pg_temp.sign_in(1);
select is((select count(*) from public.my_unused_photos()), 3::bigint, 'also reported ones, once that is settled');
select pg_temp.sign_in(2);
select is((select count(*) from public.my_unused_photos()), 1::bigint, 'only own files');

-- The copy ------------------------------------------------------------------------
insert into public.saved_posts (post_id) values (pg_temp.person(11));
insert into public.user_mutes (muted_id) values (pg_temp.person(1));
select is(public.export_my_data() #>> '{saved_posts,0,post}', 'Of Amina', 'the copy has saved posts');
select is(public.export_my_data() #>> '{muted_people,0,name}', 'Amina K.', 'and muted people');
select is(public.export_my_data() #>> '{profile,full_name}', 'Bilal', 'next to everything else');
select throws_ok('select private.export_base()', '42501', null, 'the inner part is closed');
select set_config('role', 'anon', true);
select throws_ok('select public.export_my_data()', '42501', null, 'signed out: no copy');
select throws_ok('select public.my_unused_photos()', '42501', null, 'nor file names');
select * from finish();
rollback;
