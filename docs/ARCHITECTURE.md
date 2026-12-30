# Neighbourly — Architecture

## 1. Stack
- **Mobile:** Flutter (stable), Dart, Riverpod, GoRouter, Dio (non-Supabase HTTP only), Freezed + json_serializable, CachedNetworkImage, flutter_secure_storage (only if a local credential must persist; Supabase session is handled by supabase_flutter).
- **Backend:** Supabase — Auth, PostgreSQL, Storage, Realtime, Edge Functions, RLS.
- **Push:** FCM for Android and iOS (APNs key uploaded to Firebase).
- **Maps:** deferred; distance and area text in MVP.
- **Media:** Supabase Storage now; Cloudflare R2 is a later swap behind a storage repository.

## 2. Layering (per feature)
```
presentation/   screens, widgets, Riverpod controllers (Notifier/AsyncNotifier)
domain/         entities (Freezed), repository interfaces, use cases (pure Dart)
data/           DTOs (json_serializable), data sources (Supabase/Dio), repository impls, mappers
```
Rules:
- Widgets never import `supabase_flutter`. Only `data/` does.
- Controllers call use cases or repository interfaces; no business rules in widgets.
- Repositories return `Either`-style results or throw typed `Failure`s mapped at the data boundary.
- Cross-feature access goes through domain interfaces, not other features' data layers.

## 3. Folder structure
```
neighbourly/
├── README.md
├── docs/
│   ├── PRD.md
│   ├── ARCHITECTURE.md        (this file)
│   └── DATABASE.md
├── mobile/                     Flutter app (created in M1)
│   ├── pubspec.yaml
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/                router.dart, app.dart, theme/
│   │   ├── core/               config/ (env), errors/, network/, storage/, utils/, widgets/ (design system)
│   │   └── features/
│   │       ├── auth/           presentation | domain | data
│   │       ├── profile/
│   │       ├── discovery/
│   │       ├── feed/           posts, comments, likes
│   │       ├── help_requests/
│   │       ├── events/
│   │       ├── services/       listings, search, provider profile
│   │       ├── orders/         orders, quotations, status history, reviews
│   │       ├── messaging/
│   │       ├── notifications/
│   │       └── moderation/     reports, blocks
│   └── test/                   unit/, widget/, integration/, fixtures/
├── supabase/
│   ├── config.toml             (created by `supabase init`)
│   ├── migrations/             versioned SQL, timestamp-prefixed
│   ├── functions/              Edge Functions (Deno/TS)
│   │   ├── _shared/            auth, validation, db helpers
│   │   ├── order-transition/
│   │   ├── order-create/       server-side totals
│   │   ├── send-notification/  FCM dispatch
│   │   └── order-expiry/       scheduled
│   ├── tests/                  pgTAP RLS tests
│   └── seed.sql
```

## 4. Backend boundaries
- **Direct from client (RLS-protected):** profiles, posts, comments, likes, help requests/responses, events/RSVP, listings (own), messages (members only), reviews (eligible customer), reports, blocks.
- **Edge Functions only (privileged):** order creation with price computation, every order status transition, quotation acceptance, review eligibility check, notification dispatch, expiry job, commission calc, storage signed uploads if needed.
- Rule: client may propose; server decides. Client never sends totals, commission or status values that skip the state machine.

## 5. Auth & session
- Supabase Auth email/password; email confirmation on. Password reset via Supabase deep link.
- Session managed by supabase_flutter (secure storage under the hood). Anon key only in app config; service-role never in app.
- Config via `--dart-define-from-file=env/dev.json` (gitignored); `env/example.json` committed.
- Profile creation: DB trigger on `auth.users` insert creates `users` + `user_profiles` rows (see migration 0001).
- Roles: global role (resident, moderator); provider capability is a flag on `users.is_provider` plus provider profile row (same account).

## 6. Realtime
- Messages: subscribe only to the open conversation (`messages` filtered by `conversation_id`) plus one lightweight list subscription on `conversation_members` for unread badges. No global firehose.
- Feed: pull-to-refresh and pagination, no realtime in MVP.
- Realtime publication limited to `messages`, `conversation_members`, `notifications`.

## 7. Caching & performance
- Cursor pagination (`created_at, id`) on feeds, comments, messages, listings.
- Images: client compresses before upload (max 1600px, JPEG/WebP ~80%); server thumbnail via Storage image transform or Edge Function on upload; `CachedNetworkImage` with thumbnail URLs in lists.
- Riverpod `keepAlive` only for session, discovery radius, and config.
- Indexes per table (see DATABASE.md). Monitor with Supabase dashboard usage pages.

## 8. Navigation map (GoRouter)
```
/splash
/auth/login · /auth/signup · /auth/forgot · /auth/reset
/onboarding/profile · /onboarding/radius
/home                       (tab 1) feed
   /home/post/:id           post detail + comments
   /home/help/:id           help request detail
/explore                    (tab 2) people | services | events
   /explore/events/:id
   /explore/services/search
   /explore/providers/:userId
   /explore/listings/:id
   /explore/listings/:id/request
/create                     (tab 3) chooser sheet
   /create/post · /create/help · /create/event · /create/listing
/messages                   (tab 4) conversations + notifications tab
   /messages/:conversationId
   /messages/notifications
/profile                    (tab 5)
   /profile/edit · /profile/privacy · /profile/notifications · /profile/blocked
   /profile/provider         enable/manage provider profile
   /profile/provider/listings · /profile/provider/requests
   /profile/orders · /profile/orders/:orderId
   /profile/radius
```
Redirect guard: unauthenticated → `/auth/login`; authenticated without profile → `/onboarding/profile`.

## 9. Error & state handling
- Every async screen renders: loading (skeleton), empty, error (retry), data. Shared widgets in `core/widgets`.
- Network/Supabase errors mapped to `Failure` subclasses (`NetworkFailure`, `AuthFailure`, `ValidationFailure`, `ForbiddenFailure`, `NotFoundFailure`, `ConflictFailure`).

## 10. Testing strategy
- **Unit:** domain use cases, order state machine, controllers with fake repositories.
- **Repository:** data layer against a fake Supabase client or pgTAP for SQL.
- **Widget:** key screens with overrides for providers.
- **Database/RLS:** pgTAP tests asserting cross-user access denied (other user's posts, orders, messages, reviews).
- **Integration:** auth → profile → post → comment flow on a local Supabase (`supabase start`).

## 11. Decisions
| Decision | Why |
|---|---|
| Supabase single backend, modular monolith | Lowest cost, no microservices in MVP |
| Edge Functions for money/status | Server-side validation, prevents client tampering |
| Feature-first clean architecture | Swap backend without rewriting UI |
| Denormalized counters (`like_count`, `comment_count`) updated by triggers | Avoid count queries on feed |
| `reports` polymorphic (`target_type`, `target_id`) | One moderation pipeline for all content |
| Soft delete on posts, comments, messages, listings, help requests | Preserve history; `deleted_at` filtered in RLS/views |
