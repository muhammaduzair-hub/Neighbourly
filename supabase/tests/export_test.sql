-- The copy of the own data.
-- Run with: supabase test db
begin;
select plan(21);

create function pg_temp.person(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-0000-0000-0000000007' || to_char(n, 'FM00'))::uuid;
$$;
insert into auth.users (id, email, raw_user_meta_data)
select pg_temp.person(n), n || '.x@example.com',
       json_build_object('display_name', (array['Amina Khan', 'Bilal Aziz', 'Carla'])[n])::jsonb
from generate_series(1, 3) n;
-- In the ocean, away from other local test data.
update public.user_profiles set loc_lat = -47.000, loc_lng = -137.000
where user_id in (select pg_temp.person(n) from generate_series(1, 3) n);
create function pg_temp.sign_in(n integer) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims',
           json_build_object('sub', pg_temp.person(n), 'role', 'authenticated')::text, true);
$$;

insert into public.posts (id, author_id, body) values
  (pg_temp.person(11), pg_temp.person(1), 'Mine'), (pg_temp.person(12), pg_temp.person(2), 'Of Bilal');
insert into public.posts (author_id, body, deleted_at) values (pg_temp.person(1), 'Hidden', now());
insert into public.post_comments (post_id, author_id, body) values
  (pg_temp.person(12), pg_temp.person(1), 'My comment'), (pg_temp.person(11), pg_temp.person(2), 'Comment of Bilal');
insert into public.post_likes (post_id, user_id) values (pg_temp.person(12), pg_temp.person(1));
insert into storage.objects (bucket_id, name) values
  ('photos', pg_temp.person(1) || '/a.jpg'), ('photos', pg_temp.person(2) || '/b.jpg');
insert into public.reports (reporter_id, target_type, target_id, reason)
values (pg_temp.person(2), 'post', pg_temp.person(11), 'spam');
select pg_temp.sign_in(1);
select public.send_message(gen_random_uuid(), pg_temp.person(2), 'Hi Bilal', 'post', pg_temp.person(12));
select pg_temp.sign_in(2);
select public.send_message(gen_random_uuid(), pg_temp.person(1), 'Hi Amina');
select pg_temp.sign_in(1);

select is(public.export_my_data() #>> '{account,email}', '1.x@example.com', 'the email');
select is(public.export_my_data() #>> '{profile,full_name}', 'Amina Khan', 'the full name');
select is(public.export_my_data() #>> '{profile,loc_lat}', '-47.000', 'the saved area');
select is(jsonb_path_query_array(public.export_my_data(), '$.posts[*].body') @> '["Mine", "Hidden"]', true, 'posts, also hidden ones');
select is(jsonb_array_length(public.export_my_data() -> 'posts'), 2, 'and no posts of others');
select is(public.export_my_data() #>> '{post_comments,0,body}', 'My comment', 'own comments');
select is(public.export_my_data() #>> '{post_comments,0,post}', 'Of Bilal', 'with the post they are on');
select is(jsonb_array_length(public.export_my_data() -> 'post_comments'), 1, 'and no comments of others');
select is(jsonb_array_length(public.export_my_data() -> 'post_likes'), 1, 'likes');
select is(public.export_my_data() #>> '{conversations,0,with}', 'Bilal A.', 'conversations show the name others see');
select is(jsonb_array_length(public.export_my_data() #> '{conversations,0,messages}'), 2, 'and both sides');
select is(public.export_my_data() -> 'photos', jsonb_build_array(pg_temp.person(1) || '/a.jpg'), 'own files only');
select is(public.export_my_data() -> 'reports_sent', '[]'::jsonb, 'reports about me are not given away');
select is(public.export_my_data() ->> 'events', '[]', 'nothing is an empty list');
select ok(not public.export_my_data()::text like '%Aziz%', 'nobody else''s surname');
select ok(not public.export_my_data()::text like '%2.x@example.com%', 'nor email');

-- Blocked by the other: their side is closed, one's own words stay.
select pg_temp.sign_in(2);
insert into public.user_blocks (blocked_id) values (pg_temp.person(1));
select pg_temp.sign_in(1);
select is(public.export_my_data() #> '{conversations,0,with}', 'null'::jsonb, 'no name after a block');
select is(jsonb_path_query_array(public.export_my_data(), '$.conversations[0].messages[*].text'), '["Hi Bilal"]'::jsonb, 'only own messages after a block');
select is(public.export_my_data() #> '{post_comments,0,post}', 'null'::jsonb, 'nor the post');

select pg_temp.sign_in(3);
select is(public.export_my_data() -> 'conversations', '[]'::jsonb, 'somebody else gets none of it');
select set_config('role', 'anon', true);
select throws_ok($$ select public.export_my_data() $$, '42501', null, 'signed out: refused');
select * from finish();
rollback;
