-- Neighbourly: messages between two neighbours
-- One conversation per pair. It starts from something the other person shared that the
-- sender can see, so nobody can be written to by guessing ids. Blocks close it both ways.

-- ---------------------------------------------------------------------------
-- Tables. Written only by the functions below.
-- ---------------------------------------------------------------------------
create table public.conversations (
  id           uuid primary key default gen_random_uuid(),
  low_id       uuid not null references public.users (id) on delete cascade,
  high_id      uuid not null references public.users (id) on delete cascade,
  -- Everything up to here was read by that person.
  low_read_at  timestamptz,
  high_read_at timestamptz,
  -- What it was last started from. Not a foreign key: the conversation outlives it.
  about_type   text not null check (about_type in ('post', 'help', 'event')),
  about_id     uuid not null,
  created_at   timestamptz not null default now(),
  unique (low_id, high_id),
  check (low_id < high_id)
);
create index conversations_high_idx on public.conversations (high_id);

create table public.messages (
  id              uuid primary key,   -- chosen by the app, so sending again is harmless
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id       uuid not null references public.users (id) on delete cascade,
  body            text not null check (char_length(body) between 1 and 500 and body ~ '\S'),
  created_at      timestamptz not null default clock_timestamp()
);
create index messages_conversation_idx on public.messages (conversation_id, created_at desc);
create index messages_sender_idx on public.messages (sender_id);

-- ---------------------------------------------------------------------------
-- Who may read and write
-- ---------------------------------------------------------------------------
create function private.in_conversation(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.conversations c
    where c.id = p_id
      and (select auth.uid()) in (c.low_id, c.high_id)
      and private.can_see_author(
            case when c.low_id = (select auth.uid()) then c.high_id else c.low_id end)
  );
$$;

-- True when p_person shared this item and the caller can see it: the author of a post, the
-- one asking for help, the host of an event, or someone who offered on the caller's request.
create function private.shared_by(p_person uuid, p_type text, p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case p_type
    when 'post' then public.can_view_post(p_id) and exists (
      select 1 from public.posts p where p.id = p_id and p.author_id = p_person)
    when 'help' then private.can_view_help(p_id) and exists (
      select 1 from public.help_requests h
      where h.id = p_id
        and (h.author_id = p_person
             or (h.author_id = (select auth.uid()) and exists (
                   select 1 from public.help_responses r
                   where r.request_id = h.id and r.helper_id = p_person))))
    when 'event' then private.can_view_event(p_id) and exists (
      select 1 from public.events e where e.id = p_id and e.author_id = p_person)
    else false
  end;
$$;

revoke execute on function private.in_conversation(uuid), private.shared_by(uuid, text, uuid)
  from public, anon;
grant execute on function private.in_conversation(uuid) to authenticated;
revoke execute on function private.shared_by(uuid, text, uuid) from authenticated;

-- Sends a message and returns its conversation, which is created when there is none yet.
-- p_about_type and p_about_id are needed then, and optional later.
create function public.send_message(
  p_id uuid,
  p_to uuid,
  p_body text,
  p_about_type text default null,
  p_about_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  chat uuid;
begin
  if me is null or p_to is null or p_to = me
     or not private.can_see_author(me) or not private.can_see_author(p_to) then
    raise exception 'this person cannot be written to' using errcode = 'insufficient_privilege';
  end if;

  if private.shared_by(p_to, p_about_type, p_about_id) then
    insert into public.conversations as c (low_id, high_id, about_type, about_id)
    values (least(me, p_to), greatest(me, p_to), p_about_type, p_about_id)
    on conflict (low_id, high_id) do update
      set about_type = excluded.about_type, about_id = excluded.about_id
    returning c.id into chat;
  else
    select c.id into chat from public.conversations c
    where c.low_id = least(me, p_to) and c.high_id = greatest(me, p_to);
  end if;
  if chat is null then
    raise exception 'this person cannot be written to' using errcode = 'insufficient_privilege';
  end if;

  insert into public.messages (id, conversation_id, sender_id, body)
  values (p_id, chat, me, p_body)
  on conflict (id) do nothing;
  return chat;
end;
$$;

-- Marks everything up to this message as read by the caller.
create function public.mark_read(p_message_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.conversations c
  set low_read_at  = case when c.low_id  = auth.uid() then m.created_at else c.low_read_at  end,
      high_read_at = case when c.high_id = auth.uid() then m.created_at else c.high_read_at end
  from public.messages m
  where m.id = p_message_id
    and c.id = m.conversation_id
    and private.in_conversation(c.id)
    -- Never back, and no write when nothing changes: every write is announced to both.
    and case when c.low_id = auth.uid() then c.low_read_at else c.high_read_at end
        is distinct from m.created_at
    and coalesce(case when c.low_id = auth.uid() then c.low_read_at else c.high_read_at end
        < m.created_at, true);
$$;

revoke execute on function public.send_message(uuid, uuid, text, text, uuid),
  public.mark_read(uuid) from public, anon;
grant execute on function public.send_message(uuid, uuid, text, text, uuid),
  public.mark_read(uuid) to authenticated;

alter table public.conversations enable row level security;
alter table public.messages      enable row level security;
create policy conversations_select_own on public.conversations
  for select to authenticated using (private.in_conversation(id));
create policy messages_select_own on public.messages
  for select to authenticated using (private.in_conversation(conversation_id));

revoke all on public.conversations, public.messages from anon, authenticated;
grant select on public.conversations, public.messages to authenticated;

-- ---------------------------------------------------------------------------
-- The inbox
-- ---------------------------------------------------------------------------
create view public.my_conversations as
  select
    c.id, c.about_type, c.about_id,
    o.user_id as other_id,
    o.display_name as other_name,
    o.avatar_path as other_avatar,
    case when c.low_id = o.user_id then c.low_read_at else c.high_read_at end as other_read_at,
    case c.about_type
      when 'post' then (select left(p.body, 80) from public.posts p
                        where p.id = c.about_id and p.deleted_at is null)
      when 'help' then (select h.title from public.help_requests h
                        where h.id = c.about_id and h.deleted_at is null)
      else (select e.title from public.events e where e.id = c.about_id)
    end as about_title,
    m.id as last_id,
    m.body as last_body,
    m.sender_id as last_sender_id,
    m.created_at as last_at,
    (select count(*) from public.messages u
     where u.conversation_id = c.id
       and u.sender_id = o.user_id
       and u.created_at > coalesce(
             case when c.low_id = o.user_id then c.high_read_at else c.low_read_at end,
             '-infinity'))::integer as unread
  from public.conversations c
  join public.user_profiles o
    on o.user_id = case when c.low_id = (select auth.uid()) then c.high_id else c.low_id end
  cross join lateral (
    select x.id, x.body, x.sender_id, x.created_at
    from public.messages x where x.conversation_id = c.id
    order by x.created_at desc limit 1
  ) m
  where (select auth.uid()) in (c.low_id, c.high_id)
    and private.can_see_author(o.user_id);

revoke all on public.my_conversations from public, anon, authenticated;
grant select on public.my_conversations to authenticated;

-- ---------------------------------------------------------------------------
-- Live updates (the policies above decide who gets them) and reports
-- ---------------------------------------------------------------------------
alter publication supabase_realtime add table public.messages, public.conversations;

alter table public.reports drop constraint reports_target_type_check;
alter table public.reports add constraint reports_target_type_check
  check (target_type in ('post', 'comment', 'user', 'help', 'event', 'conversation'));
