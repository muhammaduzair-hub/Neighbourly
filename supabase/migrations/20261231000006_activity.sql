-- Neighbourly: the activity list
-- Triggers write a row when something happens to a person's posts, requests and events.
-- One row per person, kind and item: happening again moves it up and makes it unread, so
-- nobody can flood someone's list. The view leaves out what is no longer true or visible.

create table public.notifications (
  id           uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.users (id) on delete cascade,
  -- Null when it is about the event itself and not about who did it.
  actor_id     uuid references public.users (id) on delete cascade,
  kind         text not null check (kind in
                 ('comment', 'offer', 'chosen', 'thanked', 'joined', 'place', 'changed', 'cancelled')),
  item_type    text not null check (item_type in ('post', 'help', 'event')),
  item_id      uuid not null,      -- not a foreign key: it points into three tables
  read         boolean not null default false,
  created_at   timestamptz not null default clock_timestamp(),
  unique nulls not distinct (recipient_id, kind, item_id, actor_id)
);
create index notifications_list_idx on public.notifications (recipient_id, created_at desc);
create index notifications_actor_idx on public.notifications (actor_id);

-- ---------------------------------------------------------------------------
-- Writing. Only the triggers below do.
-- ---------------------------------------------------------------------------
create function private.tell(p_to uuid[], p_kind text, p_type text, p_item uuid, p_actor uuid default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications as n (recipient_id, actor_id, kind, item_type, item_id)
  select distinct t.id, p_actor, p_kind, p_type, p_item
  from unnest(p_to) t(id)
  where t.id is distinct from p_actor
  on conflict (recipient_id, kind, item_id, actor_id) do update
    set read = false, created_at = excluded.created_at;
$$;
revoke execute on function private.tell(uuid[], text, text, uuid, uuid) from public, anon, authenticated;

-- A comment tells the author. When the author writes, everyone who commented is told.
create function private.tell_post_comment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  author uuid := (select p.author_id from public.posts p where p.id = new.post_id);
begin
  perform private.tell(
    case when new.author_id <> author then array[author]
         else array(select c.author_id from public.post_comments c
                    where c.post_id = new.post_id and c.deleted_at is null) end,
    'comment', 'post', new.post_id, new.author_id);
  return null;
end;
$$;
create trigger post_comments_tell
  after insert on public.post_comments
  for each row execute function private.tell_post_comment();

create function private.tell_event_comment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  host uuid := (select e.author_id from public.events e where e.id = new.event_id);
begin
  perform private.tell(
    case when new.author_id <> host then array[host]
         else array(select c.author_id from public.event_comments c
                    where c.event_id = new.event_id and c.deleted_at is null) end,
    'comment', 'event', new.event_id, new.author_id);
  return null;
end;
$$;
create trigger event_comments_tell
  after insert on public.event_comments
  for each row execute function private.tell_event_comment();

create function private.tell_offer()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.tell(array(select h.author_id from public.help_requests h where h.id = new.request_id),
                       'offer', 'help', new.request_id, new.helper_id);
  return null;
end;
$$;
create trigger help_responses_tell
  after insert on public.help_responses
  for each row execute function private.tell_offer();

create function private.tell_helper()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.helper_id is null or new.deleted_at is not null then
    return null;
  end if;
  if new.helper_id is distinct from old.helper_id then
    perform private.tell(array[new.helper_id], 'chosen', 'help', new.id, new.author_id);
  end if;
  if new.thanked and not old.thanked then
    perform private.tell(array[new.helper_id], 'thanked', 'help', new.id, new.author_id);
  end if;
  return null;
end;
$$;
create trigger help_requests_tell
  after update of helper_id, thanked on public.help_requests
  for each row execute function private.tell_helper();

create function private.tell_joined()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.tell(array(select e.author_id from public.events e where e.id = new.event_id),
                       'joined', 'event', new.event_id, new.user_id);
  return null;
end;
$$;
create trigger event_participants_tell_joined
  after insert on public.event_participants
  for each row execute function private.tell_joined();

-- Nothing is written when someone moves up from the waitlist, so it is worked out here:
-- whoever has the last place now and stood behind the one who left was waiting before.
create function private.tell_moved_up()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  places integer;
begin
  -- The lock makes two people leaving at once take turns, so both who move up are told.
  select e.place_limit into places from public.events e
  where e.id = old.event_id and e.status = 'scheduled' and e.starts_at > now()
  for no key update;
  if found then
    perform private.tell(array(
      select x.user_id from (
        select p.user_id, p.created_at from public.event_participants p
        where p.event_id = old.event_id
        order by p.created_at, p.user_id offset places - 1 limit 1
      ) x
      where (x.created_at, x.user_id) > (old.created_at, old.user_id)
    ), 'place', 'event', old.event_id);
  end if;
  return null;
end;
$$;
create trigger event_participants_tell_moved_up
  after delete on public.event_participants
  for each row execute function private.tell_moved_up();

create function private.tell_event_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  others uuid[] := array(
    select p.user_id from public.event_participants p
    where p.event_id = new.id and p.user_id <> new.author_id
    order by p.created_at, p.user_id);
begin
  if new.status <> old.status then
    perform private.tell(others, 'cancelled', 'event', new.id);
    return null;
  end if;
  if (new.starts_at, new.area, new.address) is distinct from (old.starts_at, old.area, old.address) then
    perform private.tell(others, 'changed', 'event', new.id);
  end if;
  if new.place_limit > old.place_limit then
    perform private.tell(array(
      select p.user_id from public.event_participants p
      where p.event_id = new.id
      order by p.created_at, p.user_id offset old.place_limit limit new.place_limit - old.place_limit
    ), 'place', 'event', new.id);
  end if;
  return null;
end;
$$;
create trigger events_tell
  after update on public.events
  for each row execute function private.tell_event_change();

revoke execute on function private.tell_post_comment(), private.tell_event_comment(),
  private.tell_offer(), private.tell_helper(), private.tell_joined(), private.tell_moved_up(),
  private.tell_event_change() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Reading. People can only change whether something is read.
-- ---------------------------------------------------------------------------
alter table public.notifications enable row level security;
create policy notifications_select_own on public.notifications
  for select to authenticated
  using (recipient_id = (select auth.uid())
         and (actor_id is null or private.can_see_author(actor_id)));
create policy notifications_update_own on public.notifications
  for update to authenticated
  using (recipient_id = (select auth.uid())) with check (recipient_id = (select auth.uid()));

revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read) on public.notifications to authenticated;

create view public.my_activity as
  select n.id, n.kind, n.item_type, n.item_id, n.read, n.created_at,
         a.display_name as actor_name,
         i.title,
         i.author_id = n.recipient_id as mine
  from public.notifications n
  left join public.user_profiles a on a.user_id = n.actor_id
  cross join lateral (
    select left(p.body, 80) as title, p.author_id from public.posts p
      where n.item_type = 'post' and p.id = n.item_id and public.can_view_post(p.id)
    union all
    select h.title, h.author_id from public.help_requests h
      where n.item_type = 'help' and h.id = n.item_id and private.can_view_help(h.id)
    union all
    select e.title, e.author_id from public.events e
      where n.item_type = 'event' and e.id = n.item_id and private.can_view_event(e.id)
  ) i
  where n.recipient_id = (select auth.uid())
    and (n.actor_id is null or private.can_see_author(n.actor_id))
    -- Still true: not after a comment is deleted, an offer taken back or an event left.
    and case n.kind
      when 'comment' then
        exists (select 1 from public.post_comments c
                where c.post_id = n.item_id and c.author_id = n.actor_id and c.deleted_at is null)
        or exists (select 1 from public.event_comments c
                   where c.event_id = n.item_id and c.author_id = n.actor_id and c.deleted_at is null)
      when 'offer' then
        exists (select 1 from public.help_responses r
                where r.request_id = n.item_id and r.helper_id = n.actor_id)
      when 'joined' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.actor_id)
      when 'place' then
        exists (select 1 from public.nearby_events e
                where e.id = n.item_id and e.my_place between 1 and e.place_limit)
      when 'changed' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.recipient_id)
      when 'cancelled' then
        exists (select 1 from public.event_participants p
                where p.event_id = n.item_id and p.user_id = n.recipient_id)
      else  -- chosen, thanked
        exists (select 1 from public.help_requests h
                where h.id = n.item_id and h.helper_id = n.recipient_id)
    end;

revoke all on public.my_activity from public, anon, authenticated;
grant select on public.my_activity to authenticated;

-- Live updates; the select policy decides who gets them.
alter publication supabase_realtime add table public.notifications;
