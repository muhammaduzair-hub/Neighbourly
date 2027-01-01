-- Who can see, add and remove photos. Run with: supabase test db
begin;
select plan(19);
-- As the storage server does when somebody opens a photo.
select set_config('storage.operation', 'storage.object.get_authenticated', true);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000002a', 'amina.p@example.com', '{"display_name": "Amina"}'),
  ('00000000-0000-0000-0000-00000000002b', 'bilal.p@example.com', '{"display_name": "Bilal"}'),
  ('00000000-0000-0000-0000-00000000002c', 'carla.p@example.com', '{"display_name": "Carla"}');
-- In the ocean, away from other local test data. Carla is about 1,100 km from the others.
update public.user_profiles set loc_lat = -45.000, loc_lng = -120.000
where user_id::text like '00000000-0000-0000-0000-00000000002_';
update public.user_profiles set loc_lat = -55.000
where user_id = '00000000-0000-0000-0000-00000000002c';

create function pg_temp.sign_in(who text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', '00000000-0000-0000-0000-00000000002' || who,
                             'role', 'authenticated')::text, true);
$$;
create function pg_temp.seen() returns text language sql as $$
  select string_agg(split_part(name, '/', 2), ' ' order by name)
  from storage.objects where bucket_id = 'photos' and name like '00000000-0000-0000-0000-00000000002_/%';
$$;

select pg_temp.sign_in('a');
select lives_ok($$ insert into storage.objects (bucket_id, name) values
  ('photos', auth.uid() || '/post.jpg'), ('photos', auth.uid() || '/draft.jpg'), ('photos', auth.uid() || '/face.jpg') $$, 'own photos can be added');
select throws_ok($$ insert into storage.objects (bucket_id, name) values
  ('photos', '00000000-0000-0000-0000-00000000002b/x.jpg') $$, '42501', null, 'not in the folder of someone else');
select lives_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'With photo', array[auth.uid() || '/post.jpg']) $$, 'post with a photo');
select lives_ok($$ update public.user_profiles set avatar_path = auth.uid() || '/face.jpg' where user_id = auth.uid() $$, 'profile picture');
select is(pg_temp.seen(), 'draft.jpg face.jpg post.jpg', 'the owner sees all of them');

select pg_temp.sign_in('b');
select is(pg_temp.seen(), 'face.jpg post.jpg', 'a neighbour sees what is posted, not the rest');
select is((select author_avatar from public.feed_posts where body = 'With photo'),
  '00000000-0000-0000-0000-00000000002a/face.jpg', 'the feed gives the profile picture');
select throws_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'Stolen', array['00000000-0000-0000-0000-00000000002a/draft.jpg']) $$, '23514', null, 'a post cannot open a photo of someone else');
select throws_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'Null', array[null]::text[]) $$, '23514', null, 'nor hold an empty path');
select throws_ok($$ insert into public.posts (author_id, body, media_paths)
  values (auth.uid(), 'Up', array[auth.uid() || '/../00000000-0000-0000-0000-00000000002a/draft.jpg']) $$, '23514', null, 'nor climb out of the folder');
select throws_ok($$ update public.user_profiles set avatar_path = '00000000-0000-0000-0000-00000000002a/draft.jpg'
  where user_id = auth.uid() $$, '23514', null, 'nor can a profile');

select pg_temp.sign_in('c');
select is(pg_temp.seen(), 'face.jpg', 'outside the radius only the profile picture');

select pg_temp.sign_in('a');
select lives_ok($$ insert into public.user_blocks (blocked_id) values ('00000000-0000-0000-0000-00000000002b') $$, 'block');
select pg_temp.sign_in('b');
select is(pg_temp.seen(), null, 'a blocked person sees none');
select pg_temp.sign_in('a');
delete from public.user_blocks;
update public.posts set deleted_at = now() where body = 'With photo';
select pg_temp.sign_in('b');
select is(pg_temp.seen(), 'face.jpg', 'the photo goes with its post');

reset role;
select policies_are('storage', 'objects', array['photos_select', 'photos_insert_own', 'photos_delete_own'], 'no other storage policies');
select is((select public from storage.buckets where id = 'photos'), false, 'the bucket is private');
insert into public.posts (author_id, body, created_at) values
  ('00000000-0000-0000-0000-00000000002a', 'Old', now() - interval '2 days');
select pg_temp.sign_in('a');
select throws_ok($$ update public.posts set media_paths = array[auth.uid() || '/draft.jpg'] where body = 'Old' $$, '23514', null, 'photos of an old post stay as they are');
select set_config('role', 'anon', true);
select is(pg_temp.seen(), null, 'signed out sees none');

select * from finish();
rollback;
