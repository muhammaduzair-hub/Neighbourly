# Neighbourly — Product Requirements (MVP)

Tagline: Your Neighbourhood. Your Community. Your Opportunities.

## 1. Goal
Hyperlocal app combining social networking, neighbour help, local events and a local services marketplace. Single Flutter codebase (Android + iOS). Backend: Supabase. Keep running cost near zero during MVP.

## 2. Users
- **Resident** — sets a discovery radius (1–20 km); posts, asks for help, joins events. Sees content from neighbours within that radius.
- **Service provider** — same account, optionally enables a provider profile and lists services.
- **Moderator** — reviews reports on posts, help requests, events, listings and messages.

## 3. MVP scope (in)
| Area | MVP | Notes |
|---|---|---|
| Auth | Email/password, login, logout, password reset | Phone auth later (provider config dependent) |
| Profile | Name, avatar, bio, city, coarse location, discovery radius, contact prefs, privacy | Avatar compressed + thumbnail. Location never shown to others |
| Discovery radius | Set 1–20 km (default 5) in onboarding and Profile. Feed, help, services, events and people within it are visible | Distances shown in whole km, rounded up. No communities or memberships |
| Feed | Text + photo posts, edit/delete own, like, comment, share link, report | Cursor pagination, pull-to-refresh |
| Help requests | Create, browse by distance and category, respond, contact, resolve, thank/review helper | Not a paid order |
| Events | Create, cover image, date/time, location text, limit, public/private, RSVP, cancel, organizer manage | Reminders via push. Exact address only to people who RSVP |
| Marketplace | Provider profile, listings (fixed or quotation), search by category + distance, service radius per listing, requests, quotations, order lifecycle, reviews | Core revenue module |
| Messaging | 1:1 text, timestamps, read status, realtime, unread count, order-linked threads, block/report | Subscribe only to open conversation + list |
| Notifications | Push via FCM (+APNs) for listed events, per-type preferences | No sensitive data in payloads |
| Reviews | Star rating, text, provider average, one review per completed order, provider reply, report | |

## 4. Out of scope (MVP)
Buy & Sell, Borrow & Give Away, Lost & Found, Community Groups, Neighbourhood Alerts, Local Deals, Volunteering, AI assistant, smart recommendations, group buying, reward points. Architecture leaves room (feature folders, generic `reports`, `notifications`).

## 5. Order lifecycle
```
requested → quoted → accepted → scheduled → in_progress → completed → reviewed
```
Alternative terminal/side states: `rejected`, `cancelled`, `expired`, `disputed`, `refunded`.
- Fixed-price listing: `requested → accepted` directly.
- Quotation listing: `requested → quoted → accepted` (customer accepts quotation) or `rejected`.
- `expired`: no provider response within the configured window (scheduled job, Edge Function).
- `disputed`: either party opens dispute from `completed` (before review window closes); resolved to `completed` or `refunded` by admin (admin tooling post-MVP; MVP stores dispute and status history).
- Every transition goes through a database function (`order_act`) that checks the actor's role and the allowed transition, and the history is written in the same transaction. This replaced the planned Edge Function `order-transition`: one step less over the network and nothing extra to deploy.
- Built so far: the main line, `declined` (the `rejected` above) and `cancelled`. A quote expires after 7 days without changing the status. `disputed` and `refunded` wait until payments go through the app.

## 6. Security & cost principles
- RLS on every exposed table. Service-role key only in Edge Functions / server env.
- Client never sends totals or commission; server computes from listing + quotation.
- Location is a coarse point (3 dp, about 110 m), stored per user and copied onto their content. Never returned to other users. Distance is computed in the database (haversine) and returned in whole km, rounded up, counted from the middle of a block of about 500 m, only where it falls inside the viewer's radius. The own area can change 5 times in 24 hours. Both stop people from working out where someone lives. PostGIS deferred.
- Pagination everywhere; thumbnails; compressed uploads; realtime limited to open chat + unread counter.
- Supabase Free tier during development; monitor DB/storage/bandwidth.
- Currency: PKR only (Pakistan). Store amounts as integer paisa or as `numeric(12,2)` with a `currency = 'PKR'` column; no currency conversion in MVP.

## 7. UI screen inventory
Bottom nav: **Home · Explore · Create · Messages · Profile**.

| # | Screen | Section |
|---|---|---|
| 1 | Splash / onboarding | Auth |
| 2 | Sign up / Login / Forgot password / Reset | Auth |
| 3 | Profile setup wizard (name, photo, bio, city, neighbourhood) | Auth |
| 4 | Discovery radius setup (onboarding step 3) | Auth |
| 5 | Home feed (radius chip, pull-to-refresh, pagination) | Home |
| 6 | Post detail + comments | Home |
| 7 | Post composer (text, photos, edit) | Create |
| 8 | Help request list (category, distance) | Home/Explore |
| 9 | Help request detail + responses | Home |
| 10 | Help request composer | Create |
| 11 | Event list / event detail / RSVP / participants | Explore |
| 12 | Event composer + organizer manage | Create |
| 13 | Explore: people, services, events (tabs) | Explore |
| 14 | Service search + filters (category, distance) | Explore |
| 15 | Provider profile + reviews | Explore |
| 16 | Service request form (preferred time, requirements) | Explore |
| 17 | Provider: enable profile, listings CRUD, availability, coverage areas | Profile |
| 18 | Provider: incoming requests + quotation composer | Profile |
| 19 | Orders list (customer + provider tabs) + order detail + timeline | Profile |
| 20 | Conversation list (unread badges) | Messages |
| 21 | Chat thread | Messages |
| 22 | Notifications list | Messages |
| 23 | Own profile / edit profile / privacy / notification prefs / block list | Profile |
| 24 | Report sheet (bottom sheet, shared component) | Shared |

Shared design system: buttons, inputs, cards, dialogs, bottom sheets, loading (skeletons), empty state, error state. Light + dark theme.

## 8. Milestones
| Milestone | Phase | Exit criteria |
|---|---|---|
| M1 Foundation | 1 | App boots, nav shell, theme, Supabase connected via env, auth working, tests green |
| M2 Location & feed | 2 | Profiles, location and radius, feed, posts, comments, likes, RLS tests for radius visibility |
| M3 Assistance & Events | 3 | Help requests/responses, events, RSVP, reminders |
| M4 Marketplace | 4 | Providers, listings, search, requests, quotes, order lifecycle, reviews |
| M5 Communication | 5 | Realtime chat, FCM/APNs, notification prefs |
| M6 Release | 6 | Test suite, security review, perf pass, Android/iOS release prep |

MVP = M1 + M2 + M3 + M4 + M5 with M6 before store release. Build M1 first; each milestone ships a working app.

## 9. Open questions
1. Phone auth: enable now or post-MVP? (needs SMS provider cost decision)
2. Payments: MVP is off-platform (cash/bank); confirm before adding payment provider.
3. Map provider: Google Maps vs. no maps in MVP (distance and area text are enough for MVP).
4. Commission rate and whether it applies in MVP.
5. ChatGPT reference chat could not be read (login-gated). Export its text into the repo or paste it to merge any extra requirements.
