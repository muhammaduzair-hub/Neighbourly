# Neighbourly

> Your Neighbourhood. Your Community. Your Opportunities.

Hyperlocal neighbour app: social feed, ask-for-help, local events and a local services marketplace. One Flutter codebase for Android and iOS, Supabase backend.

## Layout
```
neighbourly/
├── docs/            PRD, architecture, database design
├── mobile/          Flutter app (milestone M1)
├── supabase/        migrations, Edge Functions, seed, tests
└── README.md
```

## Status
- [x] Product requirements, architecture, database design (`docs/`)
- [x] Migration 0001 foundation (users, profiles, signup trigger, RLS)
- [x] Migration 0002 location and discovery radius (distance helpers, RLS-safe radius checks)
- [ ] Migrations 0003–0006 (feed, assistance/events, marketplace, messaging/moderation)
- [ ] Flutter app scaffold and design system (M1)
- [ ] Edge Functions (order transitions, notifications)

## Prerequisites
- Flutter stable (`flutter --version`)
- Supabase CLI (`brew install supabase/tap/supabase`)
- Docker (for local Supabase)
- Node 20+ (optional, for tooling)

## Supabase setup (local)
```bash
cd neighbourly
supabase init            # once, creates supabase/config.toml
supabase start          # local stack
supabase db reset       # applies migrations + seed
```

Hosted project: create a Supabase project (free tier), then:
```bash
supabase link --project-ref <your-project-ref>
supabase db push
```

## Environment variables
The app reads Supabase config from `--dart-define-from-file`. Never commit real values.

`mobile/env/example.json` (committed):
```json
{
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_ANON_KEY": "<anon key from `supabase status`>",
  "FCM_SENDER_ID": "<firebase sender id>"
}
```
`mobile/env/dev.json` is gitignored. Copy the example and fill in values.

Edge Functions read server-only values from `supabase/.env` (gitignored):
```
SUPABASE_SERVICE_ROLE_KEY=<service role key>   # server only, never in the app
FCM_SERVICE_ACCOUNT_JSON=<firebase service account json>
```

Service-role key must never appear in the Flutter app or in committed files.

## Running the app (once `mobile/` exists)
```bash
cd mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=env/dev.json
```

## Tests
```bash
cd mobile && flutter test                 # unit + widget
supabase test db                          # pgTAP RLS tests (once added)
```

## Conventions
- Schema changes only through new timestamped migrations; never edit an applied one.
- New feature = `features/<name>/{presentation,domain,data}`.
- No business rules in widgets; no `supabase_flutter` imports outside `data/`.
- Money, commission and order status changes go through Edge Functions only.

## Docs
- [PRD](docs/PRD.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Database](docs/DATABASE.md)
