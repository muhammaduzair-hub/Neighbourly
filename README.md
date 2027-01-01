# Neighbourly

> Your Neighbourhood. Your Community. Your Opportunities.

Hyperlocal neighbour app: social feed, ask-for-help, local events and a local services marketplace. One Flutter codebase for Android and iOS, Supabase backend.

## Layout
```
neighbourly/
├── docs/            PRD, architecture, database design
├── mobile/          Flutter app (milestone M1)
├── supabase/        migrations, database tests
└── README.md
```

## Status
- [x] Product requirements, architecture, database design (`docs/`)
- [x] Migration 0001 foundation (users, profiles, signup trigger, RLS)
- [x] Migration 0002 location and discovery radius (distance helpers, RLS-safe radius checks)
- [x] Migration 0003 feed, and database tests for accounts, location and feed
- [x] Flutter app UI on sample data, sign-up, sign-in and password reset on Supabase (M1)
- [x] Profile, location, radius, posts, comments, likes, blocks and post reports on Supabase (M2)
- [x] Photos on posts and profiles: private bucket, shrunk on the phone, location data removed
- [x] Account deletion with everything shared, saved privacy and contact switches, first name and initial shown to others by default
- [x] Download of all own data and photos as a ZIP, saved posts, muting people, sharing posts and events as text, and switches for what shows in Activity
- [x] Photo files that nothing uses are removed after a day, when their owner starts the app. Photos under an open report stay
- [ ] Left from M2: the phone and email switches are saved but change nothing yet; shared texts have no link, because there is no website to open it
- [x] Help requests with offers and thanks, events with RSVP, waitlist and discussion on Supabase (M3)
- [ ] Left from M3: no "members only" events; photos cannot be changed later
- [x] Messages between neighbours with live updates and read ticks, and the People tab, on Supabase
- [ ] Left from messages: no push notifications, no photos, messages cannot be edited or deleted
- [x] Services, orders with quotes, and reviews on Supabase (M4), with their messages and activity
- [ ] Left from services: no payments, commission, disputes or refunds; requests nobody answers stay open until they are cancelled; service photos cannot be changed later; no reminders before a booking
- [x] Activity list with live updates: comments, offers, being chosen or thanked, people joining, places from the waitlist, changed and cancelled events
- [ ] Left from the activity list: no push notifications, no event reminders, likes are not listed
- [x] App icon (light, dark and tinted on iOS; adaptive and one-colour on Android) and start screen
- [ ] Push notifications (needs Firebase and Apple accounts, and the first Edge Function)
- [ ] Before the stores: a hosted project with SMTP, signing

## Prerequisites
- Flutter stable (`flutter --version`)
- Supabase CLI (`brew install supabase/tap/supabase`)
- Docker (for local Supabase)
- Node 20+ (optional, for tooling)

## Supabase setup (local)
With Docker running:
```bash
supabase start          # local stack, applies migrations
supabase migration up   # applies migrations added since
supabase db reset       # wipes the local data and applies everything again
```
Emails are not sent locally. Read the codes for sign-up and for a new password at http://127.0.0.1:54324.

Look at the data in the terminal:
```bash
docker exec -it supabase_db_neighbourly psql -U postgres -c "select display_name, city from user_profiles"
```
Or in the browser with Supabase Studio at http://127.0.0.1:54323. It only runs when the stack was started
without `-x studio`.

Hosted project: create a Supabase project (free tier), then:
```bash
supabase link --project-ref <your-project-ref>
supabase db push
supabase config push    # auth settings and email templates from supabase/config.jsonc
```
Hosted projects also need their own SMTP server (Authentication → Emails) before real users can
sign up: the built-in one only sends a few emails per hour.

## Environment variables
The app reads Supabase config from `--dart-define-from-file`. Never commit real values.

`mobile/env/example.json` (committed):
```json
{
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_ANON_KEY": "<publishable key from `supabase status`>"
}
```
`mobile/env/dev.json` is gitignored. Copy the example and fill in values.

There are no Edge Functions yet. They will read server-only values from `supabase/.env` (gitignored):
```
SUPABASE_SERVICE_ROLE_KEY=<service role key>   # server only, never in the app
FCM_SERVICE_ACCOUNT_JSON=<firebase service account json>
```

Service-role key must never appear in the Flutter app or in committed files.

## Running the app
```bash
cd mobile
flutter run --dart-define-from-file=env/dev.json
```
Android reaches the local stack after `adb reverse tcp:54321 tcp:54321`.

Posts need an area. The iOS Simulator can fake one: `xcrun simctl location booted set 31.520,74.359`.
For App Store builds set `BYPASS_PERMISSION_LOCATION_ALWAYS=1`, so that the location package leaves out
the "always" permission the app never asks for.

## Tests
```bash
cd mobile && flutter test                 # unit + widget
supabase test db                          # access rules, needs the local stack
cd mobile && flutter test test/*_local_test.dart --dart-define-from-file=env/dev.json   # against the real database, need the local stack
```

## App icon and start screen
Both are drawn by a script. Change the drawing or its colours in `mobile/tool/app_icon.py`, then:
```bash
cd mobile && python3 tool/app_icon.py     # needs Pillow (pip install pillow)
```
The sky is also written down in `ic_launcher_background.xml`, `launch_sky.xml` and `colors.xml` in the Android resources.
The start screen is always light, because the app always starts in its light theme. iOS keeps an old start
screen until the app is deleted from the phone.

## Conventions
- Schema changes only through new timestamped migrations; never edit an applied one.
- New feature = `features/<name>/{presentation,domain,data}`.
- No business rules in widgets; no `supabase_flutter` imports outside `data/`.
- Prices and order status change only through the database functions `request_service`, `order_act` and `review_order`.

## Docs
- [PRD](docs/PRD.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Database](docs/DATABASE.md)
