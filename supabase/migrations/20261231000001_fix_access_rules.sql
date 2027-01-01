-- Neighbourly: fix two access rules found by supabase/tests/accounts_and_feed_test.sql

-- users_update_own read public.users inside its own policy, so every update failed with
-- "infinite recursion detected in policy". The status rule is now a column grant:
-- clients can write is_provider and nothing else.
drop policy users_update_own on public.users;
create policy users_update_own on public.users
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

revoke update on public.users from authenticated;
grant update (is_provider) on public.users to authenticated;

-- feed_posts runs as its owner and Postgres makes simple views writable. With Supabase's
-- default grants, any signed-in user could edit or delete every post in their feed.
revoke all on public.feed_posts from authenticated;
grant select on public.feed_posts to authenticated;
