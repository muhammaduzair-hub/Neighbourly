-- Neighbourly: a copy of everything a person wrote or set ("Download my data")

-- Whole rows, so columns added later are included by themselves. Hidden ("deleted") texts are
-- in it too, because they are still stored. What others wrote is left out, except in the own
-- conversations. Titles and names come from the views, so they are empty when the person can
-- no longer see the item.
create function public.export_my_data()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'exported_at', now(),
    'account', (select to_jsonb(u) || jsonb_build_object('email', a.email, 'last_sign_in_at', a.last_sign_in_at)
                from public.users u join auth.users a on a.id = u.id where u.id = me.id),
    'profile', (select to_jsonb(p) - 'user_id' from public.user_profiles p where p.user_id = me.id),
    'posts', (select coalesce(jsonb_agg(to_jsonb(p) - 'author_id' order by p.created_at), '[]')
              from public.posts p where p.author_id = me.id),
    'post_comments', (select coalesce(jsonb_agg(to_jsonb(c) - 'author_id' || jsonb_build_object('post', f.body)
                                                order by c.created_at), '[]')
                      from public.post_comments c left join public.feed_posts f on f.id = c.post_id
                      where c.author_id = me.id),
    'post_likes', (select coalesce(jsonb_agg(to_jsonb(l) - 'user_id' || jsonb_build_object('post', f.body)
                                             order by l.created_at), '[]')
                   from public.post_likes l left join public.feed_posts f on f.id = l.post_id
                   where l.user_id = me.id),
    'help_requests', (select coalesce(jsonb_agg(to_jsonb(r) - 'author_id' order by r.created_at), '[]')
                      from public.help_requests r where r.author_id = me.id),
    'help_offers', (select coalesce(jsonb_agg(to_jsonb(o) - 'helper_id' || jsonb_build_object('request', n.title)
                                              order by o.created_at), '[]')
                    from public.help_responses o left join public.nearby_help n on n.id = o.request_id
                    where o.helper_id = me.id),
    'events', (select coalesce(jsonb_agg(to_jsonb(e) - 'author_id' order by e.created_at), '[]')
               from public.events e where e.author_id = me.id),
    'events_joined', (select coalesce(jsonb_agg(to_jsonb(j) - 'user_id' || jsonb_build_object('event', n.title)
                                                order by j.created_at), '[]')
                      from public.event_participants j left join public.nearby_events n on n.id = j.event_id
                      where j.user_id = me.id),
    'event_comments', (select coalesce(jsonb_agg(to_jsonb(c) - 'author_id' || jsonb_build_object('event', n.title)
                                                 order by c.created_at), '[]')
                       from public.event_comments c left join public.nearby_events n on n.id = c.event_id
                       where c.author_id = me.id),
    -- After a block, only the own messages stay readable, as in the app.
    'conversations', (select coalesce(jsonb_agg(jsonb_build_object(
                        'with', case when o.visible then p.display_name end,
                        'started_at', c.created_at,
                        'messages', (select coalesce(jsonb_agg(jsonb_build_object(
                                       'from_me', m.sender_id = me.id, 'text', m.body, 'sent_at', m.created_at)
                                       order by m.created_at, m.id), '[]')
                                     from public.messages m
                                     where m.conversation_id = c.id and (o.visible or m.sender_id = me.id)))
                        order by c.created_at), '[]')
                      from public.conversations c
                      join public.user_profiles p
                        on p.user_id = case when c.low_id = me.id then c.high_id else c.low_id end
                      cross join lateral (select private.can_see_author(p.user_id) as visible) o
                      where me.id in (c.low_id, c.high_id)),
    'activity', (select coalesce(jsonb_agg(to_jsonb(n) - 'recipient_id' - 'actor_id' order by n.created_at), '[]')
                 from public.notifications n where n.recipient_id = me.id),
    'blocked_people', (select coalesce(jsonb_agg(jsonb_build_object('name', p.display_name, 'blocked_at', b.created_at)
                                                 order by b.created_at), '[]')
                       from public.user_blocks b join public.user_profiles p on p.user_id = b.blocked_id
                       where b.blocker_id = me.id),
    'reports_sent', (select coalesce(jsonb_agg(to_jsonb(r) - 'reporter_id' order by r.created_at), '[]')
                     from public.reports r where r.reporter_id = me.id),
    -- Every file in the own folder, also those no post uses. The app downloads them.
    'photos', (select coalesce(jsonb_agg(o.name order by o.name), '[]') from storage.objects o
               where o.bucket_id = 'photos' and (storage.foldername(o.name))[1] = me.id::text)
  )
  from (select auth.uid() as id) me
  where me.id is not null;
$$;
revoke execute on function public.export_my_data() from public, anon;
grant execute on function public.export_my_data() to authenticated;
