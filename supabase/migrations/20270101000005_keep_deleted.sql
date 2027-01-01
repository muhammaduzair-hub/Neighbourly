-- What was deleted stays deleted, as comments do already. Otherwise authors could bring back
-- what a moderator took away.
create trigger posts_keep_deleted before update of deleted_at on public.posts
  for each row when (old.deleted_at is not null and new.deleted_at is null) execute function private.keep_deleted();
create trigger help_requests_keep_deleted before update of deleted_at on public.help_requests
  for each row when (old.deleted_at is not null and new.deleted_at is null) execute function private.keep_deleted();
create trigger service_listings_keep_deleted before update of deleted_at on public.service_listings
  for each row when (old.deleted_at is not null and new.deleted_at is null) execute function private.keep_deleted();
create trigger event_comments_keep_deleted before update of deleted_at on public.event_comments
  for each row when (old.deleted_at is not null and new.deleted_at is null) execute function private.keep_deleted();
