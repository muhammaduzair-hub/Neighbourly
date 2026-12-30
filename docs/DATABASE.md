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
service_categories 1─* service_listings *─1 users(provider)
service_listings (geo point + service_radius_km)
service_listings 1─* service_orders ; service_orders 1─* service_order_status_history
service_orders 1─* quotations
service_orders 0..1─1 conversations
conversations 1─* conversation_members ; conversations 1─* messages
service_orders 0..1─1 reviews
users ─ reports (polymorphic target)
users ─ user_blocks
```

## 2. Tables (summary)

| Table | Purpose | Key constraints |
|---|---|---|
| users | Account mirror of auth.users; status, provider flag | PK = auth.users.id; `is_provider` bool |
| user_profiles | Name, avatar, bio, city, coarse location, discovery radius, contact/privacy prefs | PK user_id; discovery_radius_km 1–20 (default 5); loc_lat/loc_lng both null or both set |
| posts | Feed posts | author_id, kind (update/tip/recommendation), geo_lat/geo_lng copied from author at insert; soft delete; counters |
| post_comments | Comments (one reply level optional via parent_id) | soft delete |
| post_likes | Likes | PK(post_id, user_id) |
| help_requests | Ask-for-help posts | category, status, preferred_at, geo_lat/geo_lng |
| help_responses | Helper responses | unique(request_id, helper_id) |
| events | Events | ends_at > starts_at; participant_limit > 0; geo point; venue address visible to RSVPs only |
| event_participants | RSVP | PK(event_id, user_id); status |
| service_categories | Seeded categories | unique(slug) |
| service_listings | Provider listings | pricing_type fixed/quotation; price check; geo point; service_radius_km 1–20 |
| service_orders | Booking/order | status enum; amounts server-set; unique per (listing, customer, requested_at) optional |
| service_order_status_history | Audit trail | append-only (no update/delete policies) |
| quotations | Provider quotes per order | status; amount > 0 |
| conversations | Thread (direct or order-linked) | kind; unique(order_id) |
| conversation_members | Members + read state | PK(conversation_id, user_id); last_read_at |
| messages | Chat messages | body length check; soft delete |
| notifications | In-app notification rows | payload without sensitive data |
| reviews | Customer review of completed order | unique(order_id); rating 1–5 |
| reports | Moderation reports | polymorphic target; status |
| user_blocks | Block list | PK(blocker_id, blocked_id); blocker <> blocked |

## 3. Status enums
- `service_order_status`: requested, quoted, accepted, rejected, scheduled, in_progress, completed, reviewed, cancelled, expired, disputed, refunded
- `quotation_status`: pending, accepted, rejected, superseded, expired
- `help_request_status`: open, resolved, cancelled
- `event_visibility`: public, private

Allowed transitions are enforced by the `order-transition` Edge Function and mirrored in SQL (`service_order_can_transition(from, to)`), so direct updates that skip the rules are rejected by a trigger.

## 4. Deletion policy
| Table | Policy |
|---|---|
| posts, post_comments, messages, help_requests, service_listings | soft delete (`deleted_at`) |
| reviews | never hard-deleted; `status` = visible / hidden |
| service_order_status_history | never deleted |
| reports | retained |
| users | soft via `status = 'deleted'`; profile anonymised |
| Everything else | hard delete with cascade where it is owned data (likes, participants, members) |

## 5. Indexes (commonly queried)
- posts(created_at desc, id) where deleted_at is null; posts(geo_lat, geo_lng)
- post_comments(post_id, created_at, id)
- post_likes(post_id), post_likes(user_id)
- help_requests(status, created_at desc); help_requests(geo_lat, geo_lng)
- events(starts_at) where status = 'scheduled'; events(geo_lat, geo_lng)
- event_participants(user_id)
- service_listings(category_id, is_active); service_listings(geo_lat, geo_lng)
- service_orders(customer_id, created_at desc), (provider_id, status, created_at desc)
- messages(conversation_id, created_at desc, id)
- conversation_members(user_id)
- notifications(recipient_id, read_at, created_at desc)
- reports(status, created_at)

## 6. Counters & triggers
- `posts.like_count`, `posts.comment_count`, `help_requests.response_count`, `event_participants` count via trigger; never recomputed on read.
- `updated_at` trigger on every table with the column.
- `service_orders` status trigger: validates transition and writes history row in same transaction.
- `reviews` insert: allowed only when order status = `completed` and customer = order customer; provider average kept on `user_profiles.rating_avg`, `rating_count` (trigger).

## 7. Security model (summary; detail in migrations)
- RLS enabled on every public table.
- Helpers (SECURITY DEFINER, `search_path` fixed): `within_my_radius(lat, lng)`, `distance_from_me(lat, lng)`, `is_order_party(order_id)`, `is_conversation_member(conversation_id)`. `distance_km(...)` is a pure, immutable haversine function.
- Radius visibility: a content row is visible to a user when `within_my_radius(geo_lat, geo_lng)` is true for them. Coordinates are read inside the database; `loc_lat`, `loc_lng` and `discovery_radius_km` are not granted to other users, and distances returned to clients are rounded to 0.1 km.
- Private addresses are not stored in any table exposed to others; the `user_profiles` view exposes only public fields.

## 8. Migration plan
| File | Contents |
|---|---|
| 20261223000001_foundation.sql | extensions, enums, helper functions, updated_at trigger, users + user_profiles + signup trigger |
| 20261223000002_location_radius.sql | distance_km, distance_from_me, within_my_radius (location and radius columns live in foundation's user_profiles) |
| 20261223000003_feed.sql | posts, post_comments, post_likes, feed_posts view (radius-filtered, no coordinates), counter triggers, RLS |
| 20261223000004_assistance_events.sql | help requests/responses, events, RSVP |
| 20261223000005_marketplace.sql | categories, listings, coverage, orders, history, quotations, reviews |
| 20261223000006_messaging_notifications_moderation.sql | conversations, messages, notifications, reports, blocks |

Only `foundation`, `location_radius` and `feed` are written so far; the rest follow milestone by milestone so each stays reviewable and tested.
