-- Neighbourly: account deletion, private names and profiles, and a limit on new conversations

-- ---------------------------------------------------------------------------
-- Names. display_name is what others see and follows from the two things a person
-- sets: full_name and the switch "Show my full name" (off: "Amina K.").
-- Every view reads display_name, so none of them can give the full name away.
-- ---------------------------------------------------------------------------
alter table public.user_profiles
  add column full_name text check (char_length(full_name) between 1 and 80);

create function private.set_shown_name()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  words text[];
begin
  -- Sign-up only fills in display_name.
  new.full_name := coalesce(new.full_name, new.display_name);
  words := regexp_split_to_array(btrim(new.full_name), '\s+');
  new.display_name := case
    -- Compared as jsonb: people write this value themselves, and a cast could fail.
    when new.privacy_settings -> 'show_full_name' = 'true'::jsonb or cardinality(words) = 1
      then new.full_name
    else words[1] || ' ' || upper(left(words[cardinality(words)], 1)) || '.'
  end;
  return new;
end;
$$;
revoke execute on function private.set_shown_name() from public, anon, authenticated;
create trigger user_profiles_set_shown_name
  before insert or update on public.user_profiles
  for each row execute function private.set_shown_name();

update public.user_profiles set full_name = display_name;
alter table public.user_profiles alter column full_name set not null;

revoke update (display_name) on public.user_profiles from authenticated;
grant update (full_name) on public.user_profiles to authenticated;

drop function public.my_profile_private();
create function public.my_profile_private()
returns table (
  user_id uuid,
  full_name text,
  contact_preferences jsonb,
  privacy_settings jsonb,
  loc_lat numeric,
  loc_lng numeric,
  discovery_radius_km numeric
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.user_id, p.full_name, p.contact_preferences, p.privacy_settings,
         p.loc_lat, p.loc_lng, p.discovery_radius_km
  from public.user_profiles p
  where p.user_id = (select auth.uid());
$$;
revoke execute on function public.my_profile_private() from public, anon;
grant execute on function public.my_profile_private() to authenticated;

-- Any signed-in person could list the name, bio, city and neighbourhood of everyone, also
-- of people far away or who never shared anything. The app shows others through the views;
-- it only reads the table for the own profile and the names on the block list.
drop policy user_profiles_select_authenticated on public.user_profiles;
create policy user_profiles_select_own_and_blocked on public.user_profiles
  for select to authenticated
  using (user_id = (select auth.uid())
         or exists (select 1 from public.user_blocks b
                    where b.blocker_id = (select auth.uid()) and b.blocked_id = user_id));

-- ---------------------------------------------------------------------------
-- Deleting the own account. Everything the person wrote goes with it.
-- ---------------------------------------------------------------------------
-- Except their reports: those are about someone else, and stay without a name.
alter table public.reports alter column reporter_id drop not null;
alter table public.reports drop constraint reports_reporter_id_fkey;
alter table public.reports add constraint reports_reporter_id_fkey
  foreign key (reporter_id) references public.users (id) on delete set null;
create index reports_reporter_idx on public.reports (reporter_id);

-- Comments were only ever hidden before, so nothing counted a real delete.
create function private.uncount_post_comment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.posts set comment_count = greatest(comment_count - 1, 0) where id = old.post_id;
  return null;
end;
$$;
revoke execute on function private.uncount_post_comment() from public, anon, authenticated;
create trigger post_comments_count_removed
  after delete on public.post_comments
  for each row when (old.deleted_at is null)
  execute function private.uncount_post_comment();

create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Files can only be deleted through the Storage API. Without this check they would
  -- stay behind with nobody left who may remove them.
  if exists (select 1 from storage.objects o
             where o.bucket_id = 'photos'
               and (storage.foldername(o.name))[1] = auth.uid()::text) then
    raise exception 'delete your photos first' using errcode = 'object_in_use';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;
revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- The sign-in of a deleted account still works for up to an hour on other phones.
-- It must not leave new files.
alter policy photos_insert_own on storage.objects
  with check (bucket_id = 'photos'
              and (storage.foldername(name))[1] = (select auth.uid())::text
              and exists (select 1 from public.users u where u.id = (select auth.uid())));

-- ---------------------------------------------------------------------------
-- Ten new people in 24 hours. Answering, and people one already writes with, do not count.
-- ---------------------------------------------------------------------------
alter table public.conversations
  add column started_by uuid references public.users (id) on delete cascade;
update public.conversations c set started_by = (
  select m.sender_id from public.messages m
  where m.conversation_id = c.id order by m.created_at limit 1);

create or replace function public.send_message(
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

  select c.id into chat from public.conversations c
  where c.low_id = least(me, p_to) and c.high_id = greatest(me, p_to);

  if private.shared_by(p_to, p_about_type, p_about_id) then
    if chat is null then
      -- One at a time, or many at once would all see a count below the limit.
      perform 1 from public.users u where u.id = me for no key update;
      if (select count(*) from public.conversations c
          where me in (c.low_id, c.high_id) and c.started_by = me
            and c.created_at > now() - interval '24 hours') >= 10 then
        -- PostgREST answers this code with HTTP status 429.
        raise exception 'too many new conversations today' using errcode = 'PT429';
      end if;
    end if;
    insert into public.conversations as c (low_id, high_id, about_type, about_id, started_by)
    values (least(me, p_to), greatest(me, p_to), p_about_type, p_about_id, me)
    on conflict (low_id, high_id) do update
      set about_type = excluded.about_type, about_id = excluded.about_id
    returning c.id into chat;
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
