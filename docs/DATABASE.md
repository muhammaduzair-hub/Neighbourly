# Neighbourly — Database Design

PostgreSQL on Supabase. All PKs are `uuid` (`gen_random_uuid()`). `created_at`/`updated_at` (`timestamptz`) where applicable. Migrations live in `supabase/migrations/` and are the only source of schema truth.

## 1. Entity relationships

```
auth.users 1─1 users 1─1 user_profiles
users (location: coarse point and discovery radius on user_profiles; no membership tables)
users 1─* posts (posts.geo_lat / geo_lng copied from the author)
posts 1─* post_comments ; posts 1─* post_likes *─1 users
users 1─* help_requests (geo point copied) ; help_requests 1─* help_responses
events (geo point copied) 1─* event_participants *─1 users
service_listings *─1 users(provider)
service_listings 1─* service_orders ; service_orders 1─* service_order_history
users 1─* conversations *─1 users (one per pair) ; conversations 1─* messages
service_orders 0..1─1 service_reviews
users *─* posts (saved_posts) ; users *─* users (user_blocks, user_mutes)
users ─ reports (polymorphic target)
users ─ user_blocks
```

## 2. Tables (summary)

| Table | Purpose | Key constraints |
|---|---|---|
| users | Account mirror of auth.users; status, provider flag | PK = auth.users.id; `is_provider` bool |
| user_profiles | Full name (private), shown name, avatar, bio, city, neighbourhood, coarse location, discovery radius, contact/privacy prefs | PK user_id; discovery_radius_km 1–20 (default 5); loc_lat/loc_lng both null or both set |
| posts | Feed posts | author_id, kind (update/tip/recommendation), geo_lat/geo_lng copied from author at insert; soft delete; counters |
| post_comments | Comments (one reply level optional via parent_id) | soft delete |
| post_likes | Likes | PK(post_id, user_id) |
| help_requests | Ask-for-help posts | category (five fixed), status, preferred_at, helper_id (must have offered), address, thanked, geo_lat/geo_lng; soft delete |
| help_responses | Offers to help | PK(request_id, helper_id); only while the request is open and nobody is chosen |
| events | Events; author_id is the host | starts_at in the future; place_limit 2–1000; status; area for everyone, address only for people going; geo point |
| event_participants | Going and waitlist | PK(event_id, user_id); order of joining decides who has a place |
| event_comments | Discussion of an event | soft delete |
| service_listings | Services neighbours offer | category (eight fixed); price in whole rupees, null for a quote on request; radius_km 1–20 from where the provider is now; active; soft delete |
| service_orders | A request with its quote and booking | PK id chosen by the app, so sending again is harmless; status; amount; written only by functions |
| service_order_history | Who did which step when | written by triggers; read through `my_orders` |
| conversations | One per pair of neighbours, with how far each has read | unique(low_id, high_id), low_id < high_id; about_type and about_id: the item it was last started from, also an order |
| messages | Chat messages | PK id chosen by the app, so sending again is harmless; body 1–500 |
| notifications | The activity list, written by triggers | unique(recipient_id, kind, item_id, actor_id); no texts, names or addresses |
| service_reviews | Customer review of a completed order | PK order_id; stars 1–5; body 20–800; one reply up to 300 |
| reports | Moderation reports | polymorphic target; status |
| user_blocks | Block list | PK(blocker_id, blocked_id); blocker <> blocked |
| user_mutes | No activity news from these people, for a time or for good | PK(muter_id, muted_id); the muted person is not told |
| saved_posts | Posts to find again | PK(user_id, post_id) |

## 3. Status enums
- order `status`: requested, quoted, accepted, scheduled, in_progress, completed, reviewed, declined, cancelled
- help request `status`: open, resolved. A resolved one cannot be opened again
- event `status`: scheduled, cancelled. A cancelled or started event cannot be changed

`order_act` decides which step is allowed for whom. Clients cannot write the table, so there is no way around it.

## 4. Deletion policy
| Table | Policy |
|---|---|
| posts, post_comments, event_comments, help_requests, service_listings | soft delete (`deleted_at`) |
| service_orders with history and review | no deletes by users; removed with either account |
| conversations, messages | no edits or deletes by users; removed with either account |
| reports | retained; `reporter_id` becomes null when the reporter deletes their account |
| users | `delete_my_account()` removes the account at once, and everything it owns by cascade |
| Everything else | hard delete with cascade where it is owned data (likes, participants, members) |

## 5. Indexes (commonly queried)
- posts(created_at desc, id) where deleted_at is null; posts(geo_lat, geo_lng)
- post_comments(post_id, created_at, id)
- post_likes(post_id), post_likes(user_id)
- help_requests(status, created_at desc); help_requests(geo_lat, geo_lng)
- events(starts_at) where status = 'scheduled'; events(geo_lat, geo_lng)
- event_participants(user_id)
- service_listings(provider_id); service_listings(created_at desc) where active and not deleted
- service_orders(customer_id, created_at desc), (provider_id, created_at desc), (listing_id)
- messages(conversation_id, created_at desc)
- conversations(high_id); low_id is covered by the unique pair
- notifications(recipient_id, created_at desc)
- reports(status, created_at)

## 6. Counters & triggers
- `posts.like_count`, `posts.comment_count` via trigger; never recomputed on read.
- Offers and people going are counted on read, so they cannot drift. Store them when an event or request gets thousands of rows.
- `updated_at` trigger on every table with the column.
- `service_orders`: a trigger writes a history row with every step.
- Ratings are averaged on read, so they cannot drift. Store them when a provider gets thousands of reviews.

## 7. Security model (summary; detail in migrations)
- RLS enabled on every public table.
- Helpers (SECURITY DEFINER, `search_path` fixed): `within_my_radius(lat, lng)`, `distance_from_me(lat, lng)`. `distance_km(...)` is a pure, immutable haversine function.
- Radius visibility: a content row is visible to a user when `within_my_radius(geo_lat, geo_lng)` is true for them. Coordinates are read inside the database; `loc_lat`, `loc_lng` and `discovery_radius_km` are not granted to other users, and distances returned to clients are whole kilometres, rounded up, from the middle of a 0.005° block (about 500 m). Anything that decides who sees what must use `distance_from_me` or `within_my_radius`, never `distance_km`: a finer border would give the exact place away again. Users can change their area 5 times in 24 hours (NB429).
- Blocks hide posts and comments in both directions. `private.can_see_author` checks them; its schema is closed to clients, because the answer would tell people who blocked them.
- Clients read posts and comments of others only through the views `feed_posts` and `feed_comments`. Distances to others start at 1 km.
- Private addresses are not stored in any table exposed to others.
- Clients can only read their own row of `user_profiles`. Names of blocked and muted people come from `my_hidden_people`, other names through the other views, so nobody can list who has an account.
- Photos of others can only be opened one by one, by path. Listing, copying and signed links are refused, because the folders are user ids and a link would outlive a block. The rule checks `storage.operation`.
- New posts, comments, help requests, events and services get their id from the app, so sending one again fails with 23505 and adds nothing.
- Passwords need 8 characters with letters and a number (`password_requirements` in `supabase/config.jsonc`; a hosted project has the same setting under Authentication). `NPasswordMeter` in the app follows the same rule.
- Supabase keeps the name and password of the first sign-up with an unconfirmed email. The app saves both again after the code, and a trigger on `auth.users` takes the name to the profile.

## 8. Migration plan
| File | Contents |
|---|---|
| 20261223000001_foundation.sql | extensions, enums, helper functions, updated_at trigger, users + user_profiles + signup trigger |
| 20261223000002_location_radius.sql | distance_km, distance_from_me, within_my_radius (location and radius columns live in foundation's user_profiles) |
| 20261223000003_feed.sql | posts, post_comments, post_likes, feed_posts view (radius-filtered, no coordinates), counter triggers, RLS |
| 20261231000001_fix_access_rules.sql | Fixes to the `users` update policy and the `feed_posts` grants |
| 20261231000002_feed_for_app.sql | neighbourhood, edits within 24 h, user_blocks, reports, author names and own likes in `feed_posts`, `feed_comments` view |
| 20261231000003_photos.sql | Private `photos` bucket (JPEG, 3 MB) and its access rules, `author_avatar` in `feed_posts` |
| 20261231000004_help_and_events.sql | help requests, offers, events, participants, discussion and their views; photos and reports for both |
| 20261231000005_messages.sql | conversations, messages, `send_message`, `mark_read`, `my_conversations`, live updates, reports on conversations |
| 20261231000006_activity.sql | notifications, the triggers that write them, `my_activity`, live updates |
| 20261231000007_privacy_and_limits.sql | full and shown name, closed `user_profiles`, `delete_my_account`, limit on new conversations |
| 20261231000008_export.sql | `export_my_data` |
| 20261231000009_saves_mutes_notifications.sql | saved posts, muted people, notification switches, `my_unused_photos` |
| 20261231000010_mutes_names.sql | a key that lets the API add names to muted people |
| 20261231000011_services_and_orders.sql | services, orders, history, reviews, their functions and views; messages, activity, reports, photos, export and deletion for them |
| 20261231000012_services_need_area.sql | a service needs an area |
| 20261231000013_service_rights.sql | rights for the views; history goes with the account |
| 20270101000001_hardening.sql | fixes from negative testing: flat lists, photos cannot be listed, `my_hidden_people`, rough distances, limit on moving, ids from the app, sign-up name |
| 20270101000002_price_seen.sql | `request_service` takes the price the customer saw |
| 20270101000003_medium_bugs.sql | deleted comments stay deleted, places at events after a block, suspended accounts, when a booking can be made and started |
| 20270101000004_low_bugs.sql | blocks cover reviews and order texts, `private.has_text`, the same thing sent at the same moment, photos of reported things, one open report each, long names |
| 20270101000005_keep_deleted.sql | deleted posts, help requests, services and event comments cannot be restored |

Migrations follow milestone by milestone, so each stays reviewable and tested.

## Suspended accounts

- `users.status` other than `active` hides everything the person shared (`private.can_see_author`), and triggers (`private.check_active`) refuse new or changed content, places at events, offers, orders and reviews with NB403. `send_message` refuses too.
- Deleting, cancelling, blocking, reporting, and declining or finishing orders still work, so nobody waits for a suspended person. Only the database can suspend someone so far.

## Names and account deletion

- `full_name` is private. `display_name` is worked out by a trigger: the full name when `privacy_settings.show_full_name` is on, otherwise first name and initial ("Amina K."). Clients cannot write `display_name`. Sign-up cuts a name to 80 characters, and uses the first part of the email when it is blank.
- Text that people write needs something that can be seen (`private.has_text`, a check on every such column). The app has the same list of invisible characters in `mobile/lib/core/data/text.dart`; change both together.
- The app deletes the photo files first, then calls `delete_my_account()`. The function refuses while files are left, because the database cannot delete them and nobody could afterwards. Photos under an open report are the exception: they cannot be deleted before the account, so the app deletes them right after it, while its token still works.
- Hosted events disappear without a notice to the people going. The delete page says so.
- `delete_my_account()` refuses (PT409) while an order is accepted, scheduled or in progress. The app checks this before it deletes the photos. Requests and quotes nobody agreed on go with the account, and so do finished orders with their reviews.

## Services and orders

- A service is seen by people inside their own radius and inside the radius of the service. The distance counts from where the provider's area is now, so moving moves the services too.
- `request_service` copies title and price into the order, so later changes to the service do not touch it. It takes the price the customer saw (null for a quote) and fails with 55000 when that is not the price any more. It refuses days the provider does not work (`user_profiles.work_days`), and more than ten requests in 24 hours (PT429).
- `order_act` makes every other step. One that is not possible (any more) fails with 55000, and the app loads the order again. The row is locked meanwhile, so two people acting at once cannot both succeed.
- Fixed price: the provider accepts. Otherwise they quote, at most twice, and the customer accepts within 7 days, naming the amount they saw; a quote that changed in between is not accepted by accident.
- A booking (`schedule`) needs the day where the customer is (`p_day`), and the provider must work on it. `my_orders.work_days` has those days for the customer. The provider can start from 12 hours before the booked time.
- Booked work can be completed by either side once its time has come, in case nobody pressed Start.
- `private.tell` informs the other side about every step. Both sides can write to each other about an order; this does not count towards the limit on new conversations.
- After a block, the one who blocked no longer sees the other's reason, quote text, review or reply in `my_orders`; the other one sees no difference there. `provider_reviews` hides reviews between the two both ways.
- No money goes through the app. The amount is what the two agreed on.

## Help and events

- Clients read them only through the views `nearby_help`, `help_offers`, `nearby_events`, `event_people` and `event_discussion`. The tables themselves are closed.
- The address of a help request goes to the author and the chosen helper. It is wiped when the helper withdraws, or the request is resolved or deleted.
- The address of an event goes to the host and people going, not to the waitlist.
- Nothing stores "going" or "waiting". The first `place_limit` people by order of joining are going (`my_place`), so the waitlist moves up by itself when someone leaves or the limit grows. The host always has the first place and cannot leave.
- A block removes both from each other's coming events, because neither could free the place any more.
- `event_people` hides people who turned off "Show my events to neighbours" (`privacy_settings.show_events_rsvp`), except from themselves and the host. They still count.

## Messages

- Clients cannot write to the tables. `send_message` creates the conversation when needed and `mark_read` moves the reader's mark, never back.
- A first message needs an item the other person shared and the sender can see: their post, help request or event, or the sender's own request when the other offered to help. Without this rule anybody could be written to by id. Later messages need nothing.
- Nobody can start more than 10 conversations in 24 hours (`PT429`, which the API returns as HTTP 429). Answers and existing conversations do not count.
- A block hides the conversation and stops messages both ways. Unblocking brings it back.
- `my_conversations` is the inbox: other person, last message, unread count, how far the other has read. Empty conversations are not listed.
- `messages` and `conversations` are in the `supabase_realtime` publication. Their select policies decide who gets a change.
- The People tab lists people who shared something nearby, taken from the lists the app already has. There is no way to list everyone in an area, because that would show where people live who never posted.

## Activity

- Triggers on comments, offers, requests, events and participants call `private.tell`. Clients can only change `read` on their own rows.
- There is one row per person, kind, item and actor. The same thing happening again moves the row up and makes it unread, so nobody can flood a list.
- Who is told: the author, about comments and offers; the host, about comments and people joining; everyone who commented, when the author or host comments; the helper, when chosen or thanked; people taking part, when the time, area or address changes or the event is cancelled; the one who moves up from the waitlist. Nobody is told about their own actions. A new title or description of an event is not announced.
- Moving up is worked out when someone leaves or the limit grows, because nothing else is written then. The event row is locked meanwhile, so two people leaving at once move two people up.
- `private.tell` leaves out people who muted the actor or switched that kind of news off (`user_profiles.notification_settings`; missing means on).
- `my_activity` adds the name and the title, and leaves out what is no longer true or visible: deleted comments, offers taken back, events left, deleted items, blocked people.

## Photos

- Files live in the private bucket `photos` as `<owner id>/<name>.jpg`. Only the owner adds or deletes them. Nothing is overwritten: a new picture gets a new name. While a post, help request, event or service has an open report, its photos cannot be deleted (`private.reported_photo`), nor taken out of the post.
- Who can open a file follows from where it is used: a photo of a post, help request, event or service needs access to that item (radius, blocks, not deleted), a profile picture needs `private.can_see_author`. An unused file is visible to its owner only.
- `posts.media_paths` and `user_profiles.avatar_path` only accept paths in the author's own folder. Without that check, a post could open someone else's unused photo.
- `my_unused_photos()` lists own files that are older than a day, used nowhere and not under an open report. The app deletes them when it starts.
- The app removes all metadata before upload, because phone photos can hold the exact place they were taken. The server does not check this.
