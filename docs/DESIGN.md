# Neighbourly — Design Specification (complete, pre-development)

Status: complete spec for every MVP module in `PRD.md` §3 and every screen in `PRD.md` §7 (mapping in §0). Remaining work is build, not design. Prototype: `design/prototype/variants/luxury-noir.html` (final visual direction: Luxury: Noir). Interaction detail: `UI_DESIGN.md`.

How to read this file:
- Each screen has an ID (`S00`…`S50`), its purpose, layout, states, interactions, accessibility notes, and **Build status**: *Built* (clickable in prototype), *Partial*, or *Spec only*.
- "Built" means the prototype shows it and it was tested in a browser. It does not mean it is production code.
- Values marked **[token]** must be read from the theme, never hard-coded in widgets.

---

## 0. Coverage summary
| Area | Screens | Built | Partial | Spec only |
|---|---|---|---|---|
| App shell & navigation | S00 | 1 | 0 | 0 |
| Authentication | S01–S05 | 5 | 0 | 0 |
| Onboarding | S06 | 1 | 0 | 0 |
| Home / feed | S07–S10 | 4 | 0 | 0 |
| Explore & search | S11–S16 | 6 | 0 | 0 |
| Create & composers | S17–S21 | 5 | 0 | 0 |
| Help requests | S22, S23, S49 | 3 | 0 | 0 |
| Events | S24–S26, S50 | 4 | 0 | 0 |
| Services & marketplace | S27–S31 | 5 | 0 | 0 |
| Orders & reviews | S32–S36 | 5 | 0 | 0 |
| Messaging & notifications | S37–S40 | 4 | 0 | 0 |
| Profile, privacy & settings | S41–S44 | 4 | 0 | 0 |
| Discovery radius | S45–S46 | 1 | 0 | 1 |
| Moderation & safety | S47–S48 | 1 | 1 | 0 |
| **Total** | **51 screens** | **49** | **1** | **1** |

*Built* = in the prototype and tested in a browser. *Partial* = in the prototype but missing parts listed in the screen spec (S47: follow-up after report is spec only). *Spec only* = not in the prototype yet (S46: location and distance rules). The §24 matrix is the source of truth for per-screen status; §0 counts match it.

### PRD §7 screen mapping (all 24 PRD screens covered)
| PRD # | PRD screen | Spec IDs | Status |
|---|---|---|---|
| 1 | Splash / onboarding | S01, S06 | Built / Partial |
| 2 | Sign up / login / forgot / reset | S02–S05 | Built |
| 3 | Profile setup wizard | S06 (step 2) | Partial |
| 4 | Discovery radius setup | S45 | Built (onboarding step 3 and Profile sheet) |
| 5 | Home feed | S07 | Built |
| 6 | Post detail + comments | S08 | Spec only |
| 7 | Post composer | S18 | Built |
| 8 | Help request list | S49 | Spec only |
| 9 | Help request detail + responses | S22, S23 | Spec only |
| 10 | Help request composer | S19 | Built |
| 11 | Event list / detail / RSVP / participants | S50, S24 | Built |
| 12 | Event composer + organiser manage | S20, S25 | Built / Partial |
| 13 | Explore tabs | S11 | Built |
| 14 | Service search + filters | S27, S12 | Built / Spec only |
| 15 | Provider profile + reviews | S16, S35 | Spec only / Built |
| 16 | Service request form | S28 | Spec only |
| 17 | Provider profile, listings, availability, coverage | S29, S31, S41 | Built / Spec only / Built |
| 18 | Provider requests + quotation composer | S29, S30 | Built |
| 19 | Orders list + detail + timeline | S32, S33 | Built |
| 20 | Conversation list | S37 | Built |
| 21 | Chat thread | S38 | Built |
| 22 | Notifications list | S39 | Built |
| 23 | Own profile, edit, privacy, notification prefs, block list | S41, S42, S40, S43 | Built / Partial / Spec only |
| 24 | Report sheet | S47 | Partial |

Unmapped PRD screens: none. The prototype covers the main path of most screens; everything marked *Spec only* must be built at its milestone.

---

## 1. Principles
1. **Nearby first.** Every post, help request, event, service and person shows its distance from you in whole kilometres, rounded up ("Within 4 km"). Closer than 1 km is never shown.
2. **Trust before tap.** Real first names, distance, ratings and quote prices are visible before any action.
3. **One primary action per card.** Like, RSVP, Request, Message. Everything else is in `⋯`.
4. **Privacy by layout.** Exact addresses, phone numbers and full participant lists never appear in lists, previews or push payloads.
5. **Quiet luxury.** Ivory paper and ink, gold for accents and active states. Gold marks reactions, unread counts and the active tab; it is never used for body text on light surfaces.
6. **Recoverable everywhere.** Every destructive action asks once, names what will be lost, and offers an undo or a safe alternative where possible.

---

## 2. Sources
Open UI library (`github.com/21ar/open-ui`). Written guides were read; video frames could not be reviewed (ffmpeg is not installed), so all motion timings are design choices informed by the guides.

| Pattern | Reference | Used for |
|---|---|---|
| Like / thank pop | Duolingo `shots/1826` | Like button (S07, S09), help "thank" (S22) |
| Detail bottom sheet | Plasma `shots/2165` | `⋯` menus, report, quotation sheet |
| Multi-step sheet morph | Family `shots/1368` | Report and feedback flows |
| Snap cards | Must `shots/1609` | Feed card focus, event carousel |
| Carousel picker | Bevel `shots/2202` | Onboarding value picker |
| Segmented spring pill | Revolut `shots/2097` | All segmented controls |
| Segmented tier switch | Plasma `shots/2170` | Explore tabs |
| Search border glow | Uber `shots/2108` | Explore search idle state |
| Theme pulse | Blinkit `shots/1769` | Theme change from control |
| Typed intro | Grok `shots/1029` | Welcome screen |
| Password strength | Family `shots/1238` | Sign-up and reset |
| Onboarding story stepper | Adidas `shots/1897` | Onboarding progress |
| Story progress | Spotify story progress `shots/1735` | Progress bar in onboarding |
| Pull to refresh | `shots/1486` (guide not read; pattern is common) | Home refresh |
| Timeline tabs | Apple Sports `shots/1979` | Order timeline switching |

Not used: Threads, X, Instagram patterns (too close to a Facebook-style feed).

---

## 3. Foundations

### 3.1 Colour [token]
Source: `design/prototype/variants/luxury-noir.html` (Noir light and dark). Contrast ratios computed with the WCAG 2.x formula on the exact hex values.

| Token | Light | Dark | Use |
|---|---|---|---|
| `bg` | `#FAF7F0` | `#0A0A0A` | Screen background (ivory paper / near-black) |
| `surface` | `#FFFDF8` | `#131313` | Cards, sheets, inputs, tab bar |
| `text` | `#141414` | `#F4EFE3` | Primary text |
| `muted` | `#6F675A` | `#9C9585` | Secondary text, meta, labels |
| `primary` | `#111111` | `#C9A227` | Primary buttons (ink in light, gold in dark), focus ring, brand dot |
| `on-primary` | `#FAF7F0` | `#0A0A0A` | Text on primary fills |
| `primary-soft` | `#F1EBDD` | `#1E1A10` | Pill and badge fills, pressed tints, info banners, media gradient start |
| `accent` | `#A8842C` | `#E8D08A` | Reactions, unread counts, active tab, media gradient end |
| `on-accent` | `#141414` | `#0A0A0A` | Text on accent fills (unread counts) |
| `success` | `#15803D` | `#4ADE80` | Confirmations |
| `warning` | `#B45309` | `#FBBF24` | Attention |
| `warn-bg` / `warn-text` | `#FEF3C7` / `#78350F` | `#3B2F12` / `#FDE68A` | Warning banners |
| `danger` | `#B42318` | `#FDA29B` | Errors, destructive |
| `line` | `#E2D9C6` | `#2A2620` | Dividers, card borders (decorative only) |
| `field-border` | `#6F675A` | `#6E7F7C` | Input borders (must be 3:1 to show the field) |
| `star` | `#D97706` | `#FBBF24` | Rating stars (graphic, 3:1) |

Measured contrast (text pairs):

| Pair | Ratio | Result |
|---|---|---|
| text on bg (light) | 17.22 | AAA |
| text on surface (light) | 18.12 | AAA |
| muted on bg (light) | 5.21 | AA |
| muted on surface (light) | 5.49 | AA |
| on-primary on primary (light) | 17.65 | AAA |
| text on primary-soft (light) | 15.50 | AAA |
| muted on primary-soft (light) | 4.69 | AA |
| on-accent on accent (light) | 5.27 | AA |
| success on surface (light) | 4.93 | AA |
| warn-text on warn-bg | 8.15 | AAA |
| danger on surface (light) | 6.47 | AA |
| **accent on surface (light)** | **3.44** | **Fails AA for text. Graphics and large text (≥ 18.66 px bold) only. See gap below.** |
| **accent on bg (light)** | **3.27** | **Same limit as above.** |
| text on bg (dark) | 17.25 | AAA |
| text on surface (dark) | 16.19 | AAA |
| muted on bg (dark) | 6.65 | AA |
| muted on surface (dark) | 6.24 | AA |
| on-primary on primary (dark) | 8.18 | AAA |
| primary on surface (dark) | 7.68 | AAA |
| accent on surface (dark) | 12.23 | AAA |
| on-accent on accent (dark) | 13.03 | AAA |
| success on surface (dark) | 10.66 | AAA |
| warn-text on warn-bg (dark) | 10.53 | AAA |
| danger on surface (dark) | 9.57 | AAA |

Non-text contrast (WCAG 1.4.11, 3:1):
- `field-border` light on surface: 5.49 (pass). Dark on surface: 4.41 (pass). `line` is 1.38 (light) and 1.24 (dark), so it must not be the only input boundary.
- Stars `#D97706` on light surface: 3.13 (pass for graphics). Dark `#FBBF24` on dark surface: 11.13.

Rules:
- Body text is `text` or `muted` only. Gold (`accent`, and `primary` in dark) is never used for body text on a light surface.
- **Known gap:** the active tab label uses `accent` (3.44:1 on light, 11 px bold). It fails text AA. Until fixed, keep the gold filled icon and set the label in `text` on light. The Flutter build currently uses gold for both (see §26).
- Never convey state by colour alone: pair colour with an icon, label or shape (e.g. "Going" with a tick).
- Dark theme is near-black with ivory text. No pure `#000000` or `#FFFFFF` surfaces.

### 3.2 Typography [token]
Two families, one rule: **serif for headings and names, sans for everything you read or tap.**
- Serif (display): Playfair Display, falling back to Cormorant Garamond, then Georgia. The Flutter build uses Georgia (ships on iOS; Android uses the system serif). Bundling a licensed serif is open (§26).
- Sans (UI and body): system UI sans (SF Pro on iOS, Roboto on Android).

| Style | Family | Size / line | Weight | Tracking | Use |
|---|---|---|---|---|---|
| `display` | serif | 28 / 34 | 400 | −0.5 | Auth and welcome headlines |
| `title-1` | serif | 24 / 30 | 400 | +0.5 | Screen titles, header with gold dot ("Home ·") |
| `title-2` | serif | 19 / 24 | 400 | 0 | Section and sheet titles, card names |
| `body` | sans | 15 / 22 | 400 | 0 | Post text, descriptions |
| `body-strong` | sans | 15 / 22 | 600 | 0 | Names in lists, labels |
| `caption` | sans | 13 / 18 | 400 | 0 | Secondary text, hints |
| `micro` | sans, uppercase | 10.5 / 14 | 500–600 | +1.4 | Meta line (time · distance), type pills, form labels, tab labels |
| `button` | sans, uppercase | 14 / 20 | 600 | +2.0 | Button labels |

Rules: minimum 11 pt. Support Dynamic Type up to 200% (Android font scale to 200%). Never truncate a person's name on a detail screen; wrap. Sentence case for body and titles. Uppercase is used only for `micro` and `button` styles. Serif is never used for input text or body copy.

### 3.3 Space, shape, elevation
- Spacing grid: 4 pt base. Common steps: 4, 8, 12, 16, 20, 24, 32.
- Screen horizontal padding: 16 pt (24 pt on auth screens).
- Radius (Noir): card 2, media 12, input 12, buttons 0 (square), chips 0 (square), type pills and badges 999, sheet top 28, avatar circle, icon button circle.
- Elevation: cards use a 1 pt `line` border. Light theme adds a 1 pt gold hairline under cards (`rgba(168,132,44,.18)`). Dark theme has no card shadow. Sheets and floating controls use a soft shadow (light) or a lighter surface (dark).
- Card padding 20 (Noir), not 16. Spacing between cards 14.
- Minimum touch target: 48 × 48 dp (Android) / 44 × 44 pt (iOS), 48 dp where possible.

### 3.4 Iconography
- Outline icons, 24 dp, 2 dp stroke. Filled variant only for the selected tab.
- Icon-only buttons always have a label (`semanticLabel` / `accessibilityLabel`).
- Emoji in the prototype are placeholders. Production uses a consistent icon set.

### 3.5 Motion tokens
| Token | Value | Use |
|---|---|---|
| `motion-micro` | 120–180 ms, ease-out | Toggles, press states |
| `motion-standard` | 260–320 ms | Page slides, fades |
| `motion-spring` | damping ~0.8, 320–420 ms | Sheets, pills, like pop |
| `motion-stagger` | 70 ms per item, max 6 items | Lists on first load |
| `motion-reduced` | Fade ≤ 120 ms or instant | Replaces every spring and slide |

Reduced motion (OS setting) removes overshoot, parallax, stagger, typing and the theme circle. State changes stay visible through colour, label and icon.

### 3.6 Layering (z-order)
Content (0) → sticky action bars (5) → bottom navigation (6) → sheets and scrim (8–9) → toasts (10) → full-screen overlays: onboarding and auth (20) → system dialogs (OS). Toasts never cover a primary action on the same screen; they sit above the bottom navigation and clear after 2.5 s.

---

## 4. Components [token-driven]

| Component | Variants | States | Notes |
|---|---|---|---|
| Button | Primary (solid ink in light, gold in dark), Ghost (1 pt ink outline), Text, Danger (outline red), Icon | Default, pressed (scale 0.97), focus (3 pt ring), disabled (45% opacity, no press), loading (spinner, label kept) | Square, 54 pt high, `button` style. One primary per screen. |
| Text field | Default, with helper, with error, password (show/hide), multiline | Focus ring 3 pt, error line below in `danger`, disabled | Visible label always. `autocomplete` set. |
| OTP field | 6 boxes | Filled, focused, error (shake) | Auto-advance, back on delete, paste a 6-digit code fills all. |
| Password meter | 3 bars: weak, moderate, strong | Empty, filled by level | Text label always says the level. |
| Checkbox / switch | Checkbox (terms), switch (settings) | On, off, disabled | Switch has text label; checkbox uses visible text. |
| Chip | Single select, multi select, filter | Default (1 pt line border), selected (inverted: `text` fill, `bg` label), disabled | Square, uppercase `micro` label. Single-select chips use `aria-pressed`. |
| Segmented control | 2–3 options | Selected pill slides (spring) | Only for peer views (Explore, Messages, theme). |
| Card | Post, listing, event, person, request, notification, review | Default, pressed (scale 0.985), unread (primary border) | Padding 20, radius 2. |
| Avatar | Initials, photo, stack (up to 5) | Default, loading (skeleton) | Initials on gradient when no photo. |
| Badge / pill | Type (Help, Event, Tip), visibility, status | Per status colour + text | Status pills: Quoted, Accepted, Scheduled, In progress, Completed, Reviewed, Declined, Cancelled. |
| Bottom sheet | Options, form, confirm | Opening, open, closing | Handle, title, scrim 40%. Closes on scrim, drag, back gesture, ✕. |
| Dialog | Confirm, destructive confirm | Open, closed | Used only for destructive or irreversible choices. |
| Toast | Success, info, error | Showing, dismissed | ≤ 2.5 s. Errors that need action use inline text or a dialog. |
| Progress bar | Capacity, onboarding steps | Determinate, indeterminate | `role=progressbar` with value. |
| Stepper | Order timeline | Done, current, to-do, ended | Vertical. Current has a halo ring. |
| Empty state | Icon, title, body, one action | — | Never more than one primary action. |
| Skeleton | Matches the real card shape | Shimmer | Replaces spinners in lists. |
| Error state | Message, retry | — | Plain language; never raw error text. |
| Notification row | Unread, read | Tap target 56 pt+ | Unread dot and bold text. |
| Input chip / tag | Removable | Default, removed | Used for coverage areas and skills. |

---

## 5. App shell and navigation

### S00 App shell — *Built*
- Bottom navigation with five tabs: **Home, Explore, Create, Messages, Profile**. Labels always visible.
- Active tab: filled icon and label in `accent` (gold), small bounce on select (motion-spring). Light-theme label contrast gap: see §3.1.
- Create opens a chooser sheet (S17), not a screen.
- Back: system back returns to the previous screen inside the current tab. Back from a tab root returns to Home; back from Home exits the app.
- Each tab keeps its own scroll position and stack when switched.
- Deep links: notification and email links open the target screen with the correct tab selected (e.g. `order/{id}` → Profile → Orders → detail).
- Offline: a persistent slim banner under the header ("You're offline. Showing saved posts.") and cached content where available.

---

## 6. Authentication

### S01 Welcome — *Built*
- Purpose: first screen for signed-out users.
- Layout: brand mark (72 pt, gradient), headline typed out (tagline "Your Neighbourhood. Your Community. Your Opportunities."), one line of explanation, two buttons, legal line.
- Buttons: **Create account** (primary), **I already have an account** (ghost).
- Motion: mark pops in (spring), tagline types at 42 ms per character, buttons rise after the typing ends. Reduced motion: full tagline appears at once.
- Accessibility: tagline has an `aria-label` with the full text; buttons are reachable before typing ends (tap skips nothing, but the typing never blocks focus).
- Legal line links to Terms and Privacy Policy.

### S02 Sign in — *Built*
- Fields: email (type email, autocomplete email), password (show/hide, autocomplete current-password).
- "Forgot password?" below the password field, right-aligned.
- Primary: **Sign in**. Footer: "New here? Create an account".
- Validation on submit (not on each keystroke): invalid email → "Enter a valid email, like name@example.com."; short password → "Password must be at least 8 characters."; unknown account → "No account found for that email. Create an account?" with a link.
- Wrong password: "That password does not match this email." (Plain; no hint about which part is wrong.)
- Loading: button shows spinner and keeps its label; fields are disabled during the request.
- Rate limit: after 5 failed tries, "Too many attempts. Try again in 10 minutes."
- Success: check ring, then Home (returning user).

### S03 Create account — *Built*
- Fields: name (as neighbours know you), email, password (meter with words), terms checkbox ("I agree to the Terms and the Community Guidelines").
- Create button disabled until name, valid email, password score ≥ moderate and terms are all set.
- Password rules: 8+ characters; the meter rewards length and a mix of letters, digits and symbols.
- Errors appear when the field loses focus or on submit.
- Success: goes to S04 (verify).
- Email already in use: "An account already uses this email. Sign in instead." with a link (no hint beyond that).

### S04 Verify email — *Built*
- Six single-digit boxes, numeric keyboard, auto-advance, back on delete, paste fills all six.
- Verify enables at six digits. Wrong code: "That code is not right. Check it and try again." and shake.
- Resend: countdown "Resend in 30 s", then a **Resend code** link. Resend cooldown doubles after each resend (30 s, 60 s, 120 s).
- Code expires after 10 minutes: "This code has expired. Resend it to continue."
- Masked address shown: `a•••@example.com`.
- Success: onboarding tour (S06) on first sign-up.

### S05 Forgot and reset password — *Built*
- Forgot: email field, **Send code**. An email without an account gets "No account uses this email. Check it or create an account." Sign-up also says when an email is taken, so hiding it here would protect nothing.
- Code: the same six boxes as at sign-up. A code instead of a link, so that it also works when the email is opened on a computer.
- Reset: new password with meter, confirm field, **Save new password** enabled when the password is moderate or stronger and both fields match. Mismatch: "Passwords do not match yet."
- Success: "Password updated", then Sign in.
- Security: the code works once, for 10 minutes. Leaving the page without a new password signs out. Using a new password signs out other sessions (build detail).

### Sign-out
- Profile → Sign out (danger text). Clears session, returns to S01 with a slide back and a toast "Signed out".

---

## 7. Onboarding

### S06 Welcome tour and profile setup — *Partial (prototype has the welcome, name, radius and permission steps; photo, bio, city and area fields are spec only)*
- Four full-screen steps. Progress bar at top: one segment per step, filled to the current step.
1. **Welcome:** hero panel, headline "Your neighbourhood, connected.", promise "Your address is never shown." CTA **Get started**.
2. **Profile:** display name (prefilled from sign-up), helper "Shown to neighbours", **Continue**, **Skip for now**.
3. **Discovery radius** (PRD §7 #4): chips 1, 2, 5, 10, 20 km (default 5 km). Helper: "Choose how far you want to see posts, help requests, services and events." **Continue**, **Skip for now** (keeps 5 km). Location is taken from the Approximate area permission in step 4 and stored coarse (about 110 m).
4. **Permissions:** two cards, each with its own **Allow**: Notifications (replies, RSVP reminders, booking updates) and Approximate area (nearby discovery only; never the exact home). Explain before the OS prompt. Denied permission is respected; no repeat prompts.
- Step change: fade out 250 ms, fade in. Reduced motion: instant.
- Finish closes the tour and lands on Home.
- Interrupted tour: progress and chosen radius are saved; the tour resumes on next launch.

---

## 8. Home (feed)

### S07 Home feed — *Built (main path; refresh and paging to build in the app)*
- Header: title, and a discovery radius chip ("Within 5 km · Change"), which opens the radius sheet (S45).
- Post card: avatar and name, time and distance ("2 h ago · 1 km"), type pill (Help / Event / Tip), `⋯`, body (6 lines max, then "Read more"), optional photos (4:3 at 12 pt radius; several are swiped sideways, with a counter and dots, also on the pages of posts, help requests and services), footer actions: Like (count), Comment (count), Share.
- Like: pop animation, optimistic count, reverts with a message if the request fails.
- Radius change: skeleton for about 500 ms, then results. The feed updates live while the radius slider moves.
- Pull to refresh: drag past 70 pt, spinner, toast "Up to date." (prototype). Production shows new-post count.
- Infinite list: cursor pagination, 20 items per page, loading row at end.
- Stagger on first load (70 ms per card, max 6 cards).
- States: loading (three skeleton cards), empty ("No posts within 5 km yet." + "Widen your radius" → S45), error ("We couldn't load posts." + Try again), offline (cached posts + banner).
- Accessibility: each post is one focusable group with a clear name ("Post by Ravi Patel, 2 hours ago, Maple Park").

### S08 Post detail and comments — *Spec only*
- Full post at top, then comment list (oldest first, "Load earlier" at top after 20), comment composer pinned at bottom.
- Comment: avatar, name, time, text, Like, Reply (one level deep), `⋯` (report, delete own).
- Comment composer: 500 characters max, send disabled while empty, "Posting…" state with the comment shown at once and marked failed if it does not save, with Retry.
- Edit own post: available for 24 h after posting, marked "Edited".
- Delete own post: confirm dialog ("Delete this post? Comments will be removed too.") with Delete (danger) and Cancel.
- Blocked user's comments are hidden with "Comment hidden because you blocked this person. Show" (one tap).

### S09 Post options sheet — *Built*
- Options by role. Author: Edit, Delete. Anyone: Save, Share, Report, Block (author name shown).
- Report opens S45.

### S10 Share — *Spec only*
- Opens the system share sheet with a neighbourhood deep link. The shared link does not include the author's exact address or contact details.

---

## 9. Explore

### S11 Explore (tabs) — *Built*
- Segmented control: Services · Events · People (pill slides between tabs).
- Each tab: its own list, its own empty state, its own filter button (opens S12/S13 sheets).
- Search field at top of Explore (S14), with the idle border glow (Uber reference) only when empty and the screen is idle. Glow stops when the field has focus or when Reduced motion is on.

### S12 Filters sheet — *Spec only*
- Services: category (multi-select chips), distance (within the user's radius, always applied), price (fixed / quote / any), rating (4+), available now.
- Events: date range, distance (within the user's radius, always applied), visibility (public events only for people who are not invited), free / paid (MVP: all free).
- Footer: "Show 24 results" (count updates live) and "Reset".
- Accessible: applies on button press, not per tick, to avoid list jumps.

### S13 Explore search — *Spec only*
- Single field, recent searches (max 5, clearable), suggested categories.
- Results grouped: Services, Events, People, with counts. Each group shows 3 items and "See all".
- Empty result: "No matches within 5 km yet. Try a broader term, or widen your radius." with one action.
- Search only returns content inside the user's discovery radius. Content outside it is never shown, not even as a count.

### S14 People — *Spec only*
- Person card: avatar, name, distance ("Within 1 km"), what they help with (tags, max 3), badge (Helper, Organiser, Provider), **Message** (primary).
- Public profile (S40) shows only shared fields per privacy settings.

### S15 Services list — *Built (in Explore)*
- Service card: title, category, area and distance ("Elm Rd · 0.9 km"), price or "Quote on request", rating (stars + count) or "New".
- Primary action: **Request**. Second action in `⋯`: Save, Share.

### S16 Service provider profile — *Spec only*
- Header: avatar, name, "Home services · Maple Park, Riverside Society", rating and review count, "Usually replies within 1 h" (only if the response time is known).
- Tabs: Services · Reviews · About.
- Services: listing cards (S15).
- Reviews: average, distribution bars (5 to 1), list of reviews (star, text, date, provider reply under the review). "Report review" in `⋯`.
- About: bio, languages, years of experience (optional), coverage areas. Exact address never shown.
- Actions: **Message** and **Request** (sticky at bottom).

---

## 10. Create and composers

### S17 Create chooser — *Built*
- Sheet with four options: Post an update · Ask for help · Create an event · List a service. Each option names what it's for in one line.
- Hidden for users who are not signed in (they see S01).

### S18 Post composer — *Built*
- Visibility line: "Visible to people within 5 km of you." (set by the radius, not per post). Text (500 max with counter), photos (up to 4, compressed before upload, 12 pt radius thumbnails with remove).
- Publish disabled until text is set. Status line names what is missing.
- Upload: thumbnails show progress; a failed photo shows "Couldn't upload. Retry or remove."
- Success: post appears at top of feed; toast "Posted to Maple Park".

### S19 Help request composer — *Built*
- Title (80 max), category (required), description (required), preferred time (optional, framed as a suggestion), photos (optional).
- Help requests are free. The screen states "Helpers reply in the app. Nothing is paid here." (keeps help separate from paid orders).
- Publish enables when title, category and description are set.

### S20 Event composer — *Built*
- Title, start date and time (required), location (area shown to non-members; exact address to RSVPs only), participant limit (2 or more), visibility (Public / Members only), description (required), cover photo.
- Date rules: start must be in the future; end time optional. Time zone shown beside the time.
- Publish enables when required fields are valid. Success: event in Explore; toast "Event published. RSVPs are open."

### S21 Service listing composer — *Built*
- Title, category (required), pricing (fixed → price field appears; quote → hidden), coverage areas (one or more, chips), what is included (required), portfolio photos.
- Price must be above zero. Currency is PKR (Pakistan) for MVP; the field label reads "Price (PKR)".
- Submit: "Listing submitted for review" (if moderation is on) or live.

---

## 11. Help requests

### S22 Help request detail — *Spec only*
- Title, category pill, distance from you, time posted, preferred time (suggestion), description, photos.
- Author card: first name, initials, distance from you, "Member since 2025".
- Responses list: helper avatar, first name, short message, time, status (Offered / Accepted / Withdrawn).
- Primary action for a helper: **I can help** (opens a short reply sheet with a message, 280 max). For the author: **Choose helper** on each response (accepts one; others close), **Mark resolved**, **Edit**, **Close request**.
- Thank and review: after resolution, the author can thank a helper (like-style control, Duolingo reference) and optionally leave a short review. Reviews here are not marketplace reviews; they carry no money.
- Privacy: the author's exact address is shared only with the chosen helper, after acceptance.
- States: no responses yet ("No responses yet. Neighbours nearby will see this."), resolved (banner "Resolved · thanks sent"), closed.

### S23 Help request responses (author view) — *Spec only*
- Sorted: accepted first, then newest. Each response has Message, Accept, Decline.
- Accept confirms: "Share your address with Ravi? Only Ravi will see it." with Share and Cancel.

---

### S49 Help request list — *Spec only*
- Purpose: browse open help requests within the user's discovery radius (PRD §7 #8).
- Header: radius chip (opens S45), category chips (multi select), sort (Newest, Nearest).
- Card: title, category pill, distance, time posted, response count, status (Open / Resolved). Primary action in the card: none; tap opens S22.
- Empty: "No open requests within 5 km." with **Ask for help** → S19.
- States: skeleton list, error with Try again, offline (cached list and banner).
- Accessibility: each card is one focusable group with a name, for example "Help request: Fuse board check, within 1 km, 2 responses".

## 12. Events

### S50 Event list (Explore → Events) — *Built*
- Purpose: upcoming events within the user's discovery radius (PRD §7 #11).
- Segmented under Explore: Services · Events · People. Events tab shows Upcoming first, then Past behind a "Show past events" link.
- Card: cover thumbnail, date chip (day and month), title, area, going count with limit, visibility pill, **RSVP** (primary).
- Sort: start date. Filter button opens S12 (date range, distance, visibility).
- Empty: "No events nearby yet." with **Create an event** → S20.
- Non-members see public events only; members-only events show with a lock label and the area only.

### S24 Event detail — *Built*
- Cover, visibility pill, title, date and time (local time zone), place (exact address only to RSVPs; non-members see the area), host with "Hosted by", privacy hint.
- Capacity: "14 going · 6 spots left · limit 20" with progress bar. Full: "Join waitlist".
- Participants: avatar stack; full list visible to members per privacy setting. Non-members see a count only.
- Reminder switch: "Remind me 1 hour before".
- Discussion: questions list, input (200 max).
- Sticky bar: RSVP / Cancel RSVP / Join waitlist. Going count updates at once.
- Cancelled event: banner "This event was cancelled." and RSVP disabled; comments stay readable.
- Past event: "This event has ended." and a "Leave a note" discussion entry only.

### S25 Event organiser tools — *Partial (RSVP and reminder built; organiser controls spec only)*
- Visible to organisers only, in `⋯` on S24 and at the top of the Profile → Hosting list.
- Actions: Edit details, Change limit (cannot go below current going count), Message all going (one message per 24 h), Check-in (tap each guest; shows a count), Cancel event (confirm: "Cancel this event? Going neighbours will be told.").
- Cancelling notifies participants; no personal data is included in the push.

### S26 Event waitlist and RSVP changes — *Spec only*
- When someone cancels, the first waitlisted person is offered the spot by notification with a 2 h hold ("Spot held for 2 hours").
- RSVP cancel: one tap, with a reason option (optional).

---

## 13. Services and marketplace

### S27 Service search results — *Built (Explore → Services)*
- Results list with sort (Nearest, Rating, Price) and filters (S12).
- Empty: "No services match yet within your radius." with "Clear filters" action.

### S28 Service request form — *Spec only*
- Steps: service (summary of the listing) → preferred appointment (date and time options; provider's availability) → requirements (text, 500 max; photos optional) → confirm.
- Confirm button: "Send request". The request is free to send; the provider replies with a quote or accepts.
- Privacy: area shown to provider; the exact address is shared only after a quote is accepted.
- States: provider unavailable at chosen time ("Choose another time"), network failure (draft saved).

### S29 Provider dashboard — *Built*
- Summary card (name, coverage, rating), segmented control Listings · Requests (count).
- Listing card: title, category, price, coverage, views and requests, Visible or Hidden status, active switch, Edit, Duplicate.
- Request card: first name, initials, service, preferred time, note, area only. Actions: Decline, Send quote.
- Empty: "No open requests right now." with a tip (clear photos and prices attract requests). "No listings yet." with **Create your first listing**.

### S30 Quotation (provider side) — *Built (send quote sheet)*
- Price (required, above zero, inline error "Enter a price above zero."), what is included (optional, 160), validity (7 days default; 3 / 14 options).
- Sending moves the order to Quoted and the customer is notified.
- Quote can be revised once before acceptance; revision shows "Revised quote" to the customer.

### S31 Listing editor / availability — *Spec only (availability calendar)*
- Availability: weekly template (days and time windows) plus date overrides (holidays, time off). Requests outside availability are shown as "Unavailable at that time" to customers.
- Service radius: km (1–20) from the provider's location within which they take jobs. Customers outside it cannot request the listing.
- Listing active/hidden switch is separate from availability.

---

## 14. Orders and reviews

### S32 Orders list — *Built (Profile → My orders, entry point)*
- Segmented: **As customer** · **As provider** (provider tab only if provider mode is on).
- Order row: service, counterpart first name, status pill, date, next action hint ("Quote waiting for you").
- Filters: Active · Completed · Closed.
- Empty: "No orders yet. Request a service from Explore to start."

### S33 Order detail and timeline — *Built*
- Timeline: Requested → Quoted → Accepted → Scheduled → In progress → Completed → Reviewed (7 stages). Ended orders show one closing row (Rejected, Cancelled, Expired, Disputed, Refunded) with the reason.
- Each completed stage shows time and who acted.
- Action bar shows only valid next actions for the current status (see table below).
- Footer note: "Status changes are recorded with time and who made them."
- Alert banner states what needs attention now.

| Status | Customer actions | Provider actions |
|---|---|---|
| Requested | Cancel request | Send quote, Accept (fixed price), Decline |
| Quoted | Review quote (Accept / Decline), Message, Cancel | Revise quote (once), Withdraw |
| Accepted | Pick a date, Cancel | Propose date |
| Scheduled | Cancel booking (free up to 24 h before) | Start work (from 12 h before), Cancel (with reason) |
| In progress | Message | Mark completed |
| Completed | Confirm completed (or auto after 48 h), Leave a review, Open dispute | — |
| Reviewed | — | Reply to review |
| Expired | Request again | — |
| Disputed | Message support, add evidence | Add evidence |
| Refunded | — | — |

- "Open dispute" is available 48 h after completion. A dispute pauses the review window.

### S34 Quotation sheet (customer) — *Built*
- Price in large type, what is included, validity ("Valid for 7 days"), **Accept Rs 4,500** and **Decline**. Decline asks for an optional reason.
- Accepting shows a confirmation sheet first only if the quote is over the configured threshold (build detail).

### S35 Review form — *Built*
- Summary card, stars (5 large radio targets, 34 pt glyphs; hint names the rating in words), written review (20 min, 800 max, counter), optional "Would you hire again?" (Yes / No), publish disabled until stars and 20 characters.
- Edits allowed for 24 h. Reports go to moderators.
- Provider reply: appears under the review; provider can reply once (max 500 characters).
- Rules: only the order's customer can review, once, after Completed. Duplicate prevented by the server.

### S36 Provider reply to a review — *Spec only*
- Reply field under a review, 500 max. Shows "Replied" badge. Provider cannot delete the customer's review.
- Reply can be edited for 24 h.

---

## 15. Messaging and notifications

### S37 Conversation list (Chats) — *Built*
- Row: avatar, name, last message (one line), time, unread count pill (accent, with text count and "unread" in the accessible name).
- Order-linked rows show a small order status pill.
- Swipe to mute or archive (with a button alternative in the row's `⋯`).
- Empty: "No conversations yet. Messages from neighbours and providers appear here."

### S38 Chat thread — *Built*
- Header: back, avatar, name, sub-line (provider response time if known), `⋯` (mute, report, block).
- Order chip under header for order-linked threads.
- Bubbles: incoming left (surface), outgoing right (primary). Timestamps inside bubble. Read ticks on the last outgoing message (`✓` sent, `✓✓` read).
- Composer: pinned above keyboard, 500 max, send disabled while empty, failed send shows Retry.
- Load: latest 30 messages; "Load earlier" at top. Realtime: only the open thread and the conversation list badge are subscribed.
- Block: confirm "Block Ravi? They won't be able to message you, and you won't see their posts." with Block (danger) and Cancel.
- Empty thread: "Say hello. Mention what you need and when."

### S39 Activity / notifications — *Built*
- Segmented: Chats · Activity. Header: unread count, Mark all read.
- Items: icon, one-line text, time, unread (bold, primary border, accent dot).
- Tap routes to the object (order, chat, event, post, help request). Marks read.
- Push content: no addresses, no message text, no payment details. Push example: "New message from Ravi Patel".
- Empty: "Nothing yet. Replies, RSVPs and order updates appear here."

### S40 Notification settings — *Spec only*
- Per-type switches, grouped: Activity (new comments, likes, help responses, event reminders), Nearby (new posts and help requests within your radius), Messages (new messages), Orders (service requests, booking accepted, quotations, order status changes, reviews).
- Likes default off unless the user turns them on (PRD).
- Quiet hours (default 22:00–07:00): push held, in-app shown.
- Permission denied at OS level: banner "Notifications are off in your phone settings" with **Open settings**.

---

## 16. Profile, privacy and settings

### S41 Profile (own) — *Built*
- Header: avatar, name, city and area, short bio, **Edit profile**. Discovery radius row ("📍 Discovery radius · 5 km") opens S45.
- Sections: My orders, Provider dashboard (toggle on in provider mode), Replay welcome tour, Preferences (reply notifications, show my events, appearance Light / Dark / System), Sign out.
- Appearance change uses the circular theme reveal from the control.

### S42 Edit profile and privacy — *Partial (edit profile spec only; privacy toggles built in Profile)*
- Edit: photo (crop, compressed), display name, bio (500), city, area (text), location (set once from the Approximate area permission, stored coarse, never shown).
- Privacy: show my events to neighbours; show my full name (default off, first name + initial only; the row says what neighbours see); show my rating on public profile (on by default for providers).
- Contact preferences: in-app messages (always on), phone (off by default), email (off by default). Phone number is never shown publicly.
- Blocked users list (S43 entry): unblock button with confirm.

### S43 Blocked users — *Spec only*
- List of blocked people (first name, initial), Unblock. Blocking removes existing conversation visibility for both sides' unread counts.

### S44 Data and account — *Spec only*
- Download my data (export request), delete account (two steps: explain what is deleted and what is kept; type "DELETE" to confirm).
- Deletion happens at once and cannot be undone. Only reports to moderators stay, without the name. Orders both sides agreed on must be finished or cancelled first.

---

## 17. Discovery radius

### S45 Discovery radius — *Built (onboarding step 3, Profile row, radius sheet)*
- Entry points: Home radius chip, Profile → "Discovery radius", onboarding step 3.
- Sheet: title "Discovery radius", one-line explanation ("You see posts, help requests, services and events within this distance of you. Your exact address is never shown."), large current value (e.g. "5 km"), slider 1–20 km in 1 km steps, quick chips 1 · 2 · 5 · 10 · 20 km, **Done**.
- The feed, Explore lists and search update live while the slider moves. Done closes the sheet and toasts "Showing posts within 5 km."
- Default 5 km. Changing it never deletes or hides the user's own content.
- Empty states use the current value: "No posts within 5 km yet." with **Widen your radius**.
- Accessibility: slider has a name and value, quick chips are toggle buttons, values are announced on change.

### S46 Location and distance rules — *Spec only*
- Location is taken once from the Approximate area permission (S06 step 4), rounded to 3 decimal places (about 110 m), and stored per user. The user can update it in Edit profile; each change is logged.
- Other users never see coordinates, addresses or a map. They see only distance, rounded to 0.1 km, and only for content inside the viewer's radius.
- Content (posts, help requests, events, service listings) copies the author's coarse point at creation. Visibility uses the viewer's radius: a viewer sees an item when the distance is within their own radius.
- Events show the area and distance to everyone who can see them. The exact venue address is shared only with people who RSVP (S24).
- Services: each listing has its own service radius (1–20 km) from the provider's point. Customers outside it cannot request the listing.
- Known risk: repeated searches at different radii can narrow down someone's position. Mitigations: distances rounded to 0.1 km, no distance shown below 0.1 km, and rate limits on search (to be built with the feed).
- Copy when the radius is changed: "Your address stays private. Only distances are shown."

---

## 18. Moderation and safety

### S47 Report sheet — *Partial (report reasons built; submission confirmation built; follow-up spec only)*
- Reasons: Spam or misleading · Harassment · Unsafe or illegal offer · Something else (text, 300).
- Copy: "Reports go to moderators. The person is not told who reported."
- After submit: "Thanks. Report sent to moderators." Then the reporter can block the author.
- Moderator queue (admin, spec only): case list, evidence, actions (hide content, warn, remove member, no action). Each action logs who acted and when.

### S48 Block and mute — *Spec only (block dialog built in chat)*
- Block: removes posts from their feed, hides their comments, stops messaging both ways.
- Mute: hides their posts from the feed; messages still arrive.

---

## 19. System states (applies to every screen)
| State | Pattern |
|---|---|
| Loading first time | Skeleton shaped like the real content. No spinner over a blank screen. |
| Loading more | Row spinner at the end of the list. |
| Empty | Icon, one line, one action (see screen specs). |
| Error (recoverable) | Message in plain words, Try again button. Keep entered data. |
| Error (permission) | Explain what the user can do ("Ask a moderator to add you.") |
| Offline | Slim banner at top; cached content visible; actions queued and marked "Waiting to send". |
| Session expired | Sheet: "Please sign in again to continue." Draft is kept. |
| Maintenance | Full-screen message with time when service returns, if known. |

Rules: never show raw server messages, codes or stack traces. Errors name the next step.

---

## 20. Content and microcopy
- Tone: warm, direct, plain. Use "you" and "your neighbours". Avoid jargon ("transaction", "tenant").
- Sentence case for everything. Buttons are verbs ("Send quote", "Leave a review"), not "OK" unless confirming.
- Destructive buttons name the action ("Delete post", "Block Ravi"), never "Yes".
- Errors: what happened and how to fix it. No blame ("You entered…" → "Enter…").
- Money: all amounts in PKR, shown as "Rs 4,500" with thousands separators (en-PK). "fixed" or "from" wording for price types. MVP: no payment is taken in the app.
- Dates: relative for under 24 h ("2 h ago", "Yesterday"); absolute after that ("12 Dec"). Times in the user's locale. Time zone shown for events.
- Numbers: "1.2k" above 999 in lists; full number in detail screens.
- Plurals: use platform plural rules (e.g. "1 spot left", "6 spots left").
- Names: first name and initial in lists where privacy requires; full name only where the person has allowed it.

---

## 21. Privacy in the interface
| Data | Where shown | Rule |
|---|---|---|
| Exact home address | Nowhere public | Shared only to a helper or provider after acceptance of a request or quote |
| Area (neighbourhood / society name) | Posts, listings, events, requests | Always shown |
| Full name | Member lists, reviews | Only if the user allowed it; default first name + initial |
| Phone number | Nowhere public | Only if the user opts in to phone contact, and then only to the person they chose |
| Event participant list | Event detail | Members only, per privacy setting; non-members see a count |
| Message text | In-app thread only | Never in push or email |
| Payment details | Not stored in the app (MVP) | — |
| Reports | Moderators only | Reporter identity never shown to the reported person |

---

## 22. Responsive, platform and dark mode

### 22.1 Sizes
- Phones: 360 × 640 to 430 × 932 pt. Layouts tested at 360 and 430 wide.
- Tablets (later): two-column feed and detail; sheets become side panels above 600 pt.
- Landscape: forms and chats keep one column; the keyboard never hides the active field.

### 22.2 iOS
- Safe areas respected (Dynamic Island, home indicator). Sticky bars sit above the home indicator.
- Swipe back from left edge on every pushed screen. Sheets close on swipe down.
- SF Symbols for icons where available. Haptics on like and send (light).

### 22.3 Android
- Edge-to-edge layouts with system bar insets. Predictive back animation supported.
- Material-style ripples on tap; keep the `primary-soft` tint on pressed states.
- Font scale up to 200% supported.

### 22.4 Dark mode
- Same layouts, tokens switched. Near-black base (`#0A0A0A`) with `#131313` surfaces, gold primary. No pure `#000000`. Shadows replaced by surface lightness.
- Photos get a 10% dark scrim behind white text on cards.
- Status colours checked against the dark surface (see §3.1).

---

## 23. Accessibility checklist (WCAG 2.2 AA target)
- [ ] Text contrast ≥ 4.5:1; large text ≥ 3:1 (§3.1 measured).
- [ ] Non-text UI (input borders, focus, icons that carry meaning) ≥ 3:1. Input borders use `field-border`, not `line`.
- [ ] Focus visible on every interactive element (3 pt ring, offset 2).
- [ ] Every gesture (swipe, drag, pull, long press) has a button alternative.
- [ ] Touch targets ≥ 44/48 pt.
- [ ] Icon-only buttons labelled.
- [ ] Forms: labels visible, errors linked to fields, errors announced (live region).
- [ ] State changes announced once (liked, RSVP confirmed, order changed).
- [ ] Reduced motion honoured (§3.5).
- [ ] Dynamic type to 200% without clipping; layouts reflow.
- [ ] Colour is never the only cue (status always has text or icon).
- [ ] Headings structure for screen readers (one H1 per screen).
- [ ] Keyboard and switch access for every action on web/tablet builds.
- [ ] Captions and alt text: user photos get an optional alt-text field; default alt "Photo shared by [first name]".

---

## 24. Prototype coverage matrix
| Screen | Prototype | Notes |
|---|---|---|
| S00 Shell | Built | Five tabs, back behaviour not simulated |
| S01–S05 Auth | Built | Codes come by email, also for a forgotten password |
| S06 Onboarding | Built | Profile step has photo (optional), name, bio, city, neighbourhood. Permission cards show state |
| S07 Home | Built | Refresh is a toast, not new content |
| S08 Post detail | Built | Comments list and comment form |
| S09 Post options | Built | Save, mute, share, report, block. Saved posts are listed from Profile |
| S10 Share | Built | The phone's own share sheet with the text, without the author's name. No links until there is a website |
| S11 Explore | Built | Idle search glow stops once tapped |
| S12 Filters | Built | Category, price, rating; live result count |
| S13 Explore search | Built | Live search across services, events, people, help |
| S14 People | Built | People tab; Message opens chat |
| S15 Services list | Built | On the server |
| S16 Provider profile | Partial | The page of a service shows its provider and their reviews; no separate profile page. Owner view shows Reply |
| S17 Create chooser | Built | |
| S18 Post composer | Built | |
| S19 Help composer | Built | |
| S20 Event composer | Built | |
| S21 Listing composer | Built | On the server. Live at once, no review by moderators |
| S22 Help detail | Built | Offer, choose helper (address confirm), resolve, thank |
| S23 Help responses | Built | Author view inside S22 (Choose helper) |
| S24 Event detail | Built | |
| S25 Organiser tools | Built | Edit, limit, attendees, message, cancel |
| S26 Waitlist | Built | Full event opens waitlist screen |
| S27 Service results | Built | |
| S28 Request form | Built | On the server. Only days the provider works can be picked |
| S29 Provider dashboard | Built | On the server. Requests are counted, views are not. The provider mode switch is gone: the dashboard is always there |
| S30 Quote sheet (provider) | Built | On the server. A quote can be changed once |
| S31 Availability | Built | Open days per week, on the server. No hours |
| S32 Orders list | Built | My orders as customer; the ones I got are in the provider dashboard |
| S33 Order detail | Built | On the server, live. No disputes, no refunds, no automatic confirmation, no rule for late cancelling |
| S34 Quote sheet (customer) | Built | |
| S35 Review form | Built | On the server. A review cannot be edited |
| S36 Provider reply | Built | Once, up to 300 characters, from the order or the reviews |
| S37 Chats | Built | |
| S38 Chat thread | Built | On the server. Subtitle names the item it started from, also for orders |
| S39 Activity | Built | On the server, with every step of an order. No likes; the segment and the tab show the unread count |
| S40 Notification settings | Partial | Switches per kind for what shows in Activity. Push, email and quiet hours come with push |
| S41 Profile | Built | |
| S42 Edit profile & privacy | Built | On the server. The rating toggle hides rating and reviews; phone and email are saved but change nothing yet |
| S43 Blocked users | Built | Unblock with confirm. Muted people are listed below |
| S44 Data & account | Built | The download is a ZIP with all data and photos. Deletion waits for agreed orders |
| S45 Discovery radius | Built | Radius sheet (1–20 km) from Home, Profile and onboarding; feed, help, services, events and people filter live |
| S46 Location and distance rules | Spec only | What others see: distance rounded to 0.1 km, only inside the viewer's radius, no coordinates |
| S47 Report | Partial | Reasons and confirmation built |
| S48 Block & mute | Built | On the server. Mute stops news in Activity from that person; posts and messages stay |
| S49 Help request list | Built | Explore → Help: radius filter, category filter, sort |
| S50 Event list | Built | Explore → Events tab |

Known prototype gaps (all closed; remaining work is Flutter build):
1. Fixed: input, OTP and composer borders use the `--field` token (5.49:1 light, 4.41:1 dark), not `line` (1.38:1 light, 1.24:1 dark).
2. Fixed: onboarding profile step has photo, bio, city and neighbourhood.
3. Fixed: Explore search idle glow.
4. Fixed: chat block is wired to the blocked list, unblock and inbox.
5. Fixed: S49 help request list is in Explore → Help.

---

## 25. Handoff to Flutter
- Build one `ThemeExtension` with the tokens in §3.1 (light and dark), type scale §3.2, spacing §3.3, motion §3.5.
- Components in §4 map to `core/widgets`. Each has golden or widget tests for default, pressed, disabled and error states.
- Feature folders follow `ARCHITECTURE.md`. Screen IDs (S00–S48) appear in route names and test names.
- Assets to produce: app icon (adaptive), splash, empty-state icons (8), onboarding hero images (4), notification icons, status illustrations.
- Copy: all strings in ARB files, with plural rules and the microcopy in §20.

---

## 26. Open decisions for the owner
| # | Decision | Recommendation | Status |
|---|---|---|---|
| 1 | Brand palette and typeface | Palette: Luxury: Noir (adopted, §3.1). Open: a licensed serif for production, and the light-theme tab label contrast gap (§3.1) | Palette decided; typeface and tab label open |
| 2 | Copy tone | Warm and plain (§20) | Recommended, open |
| 3 | Create as centre tab or floating button | Centre tab (current prototype) | Open |
| 4 | Onboarding and order timeline before M1 | Yes, both are specified | Done in spec |
| 5 | Payments in MVP | No; help is free, orders are arranged off-app | Open |
| 6 | Maps in MVP | No; distance and area text only | Open |
| 7 | Phone sign-in | Post-MVP | Open |
| 8 | Reviews with provider reply | Yes (S36, M4) | Specified |
| 9 | Likes default | Off for notifications, on for reactions | Specified |
| 10 | Account deletion behaviour | Anonymise reviews, delete personal data | Specified (legal review needed) |
