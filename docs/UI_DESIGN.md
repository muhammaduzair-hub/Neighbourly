# Neighbourly — UI Interaction & Design Spec

Scope: interaction patterns and visual direction for the MVP screens in `PRD.md` §7. Built with the design system in `core/widgets` (buttons, inputs, cards, dialogs, bottom sheets, loading, empty, error states).

## 1. References used (Open UI library)
Worked from the written guides only. Frame-by-frame video review was not done, so motion timings below are design choices, not measured values.

| Ref | App | Used for |
|---|---|---|
| shots/1826 | Duolingo | Like / reaction button: tap → shrink → spring overshoot → settle |
| shots/2165 | Plasma | Detail bottom sheet: slide up with spring, backdrop fades in, focus contained, restored on dismiss |

Note: a Duolingo "like" is also reused for the "thank" action on help responses.

## 2. Visual direction
- Feel: neighbourly and warm, marketplace-trustworthy. Not Facebook blue, not e-commerce orange-on-white.
- Shape: rounded cards (radius 16), pill chips, 12–16 dp spacing grid.
- Type: one rounded sans family for UI and headings; clear hierarchy (title / body / caption).
- Color (placeholder tokens, to be confirmed in M1):
  - Primary: deep teal `#0F766E` (trust, local)
  - Accent: warm coral `#F97362` (likes, CTA highlights)
  - Success `#15803D`, warning `#B45309`, danger `#B42318`
  - Light surface `#FAFAF7`, dark surface `#121719`
- All text/background pairs must meet WCAG AA (4.5:1 body, 3:1 large text).
- Light and dark themes from the same token set.

## 3. Core interactions

### 3.1 Like / thank button (Feed, Help responses)
- Rest: outlined heart, count beside it.
- Tap: icon shrinks to ~0.8 scale (80 ms), springs to ~1.2 with slight overshoot, settles at 1.0 (~300 ms total).
- Count updates optimistically; rolls back with a short shake and snackbar if the request fails.
- Double-tap on a post likes once (no toggle-off from double-tap).
- Reduced motion: no scale overshoot; color change only.
- Duplicate taps ignored while the request is pending.

### 3.2 Bottom sheets (Report, RSVP details, Quotation, Order actions, Filters)
- Opens with a spring slide-up; backdrop fades in to ~40% scrim. Background does not shrink.
- Rounded top corners (28), drag handle, dismiss by drag, scrim tap, or back gesture.
- Focus trapped inside the sheet; restored to the opener on dismiss.
- Partial drag releases back to rest or dismisses by velocity threshold.
- Keyboard visible: sheet lifts above it; partial dismiss still works.
- Reduced motion: fade only.

### 3.3 Post composer & Create
- Create tab opens a chooser sheet: Post · Help · Event · Listing.
- Composer is a full screen, not a sheet, when media is attached (avoid losing work on drag).
- Unsaved-changes guard on back.

### 3.4 Feed
- Pull-to-refresh with a branded indicator; keeps cached items visible during refresh.
- Infinite list with cursor pagination; loading row at end; retry on failure.
- Discovery radius chip at top ("Within 5 km · Change"); changing it clears to skeleton then results.

### 3.5 Marketplace
- Listing cards: image thumbnail, title, category, price or "Quote on request" badge, rating.
- Request flow: step cards (service → preferred time → requirements → confirm).
- Order timeline: vertical stepper showing the lifecycle; only allowed next actions appear as buttons.

### 3.6 Messaging
- Conversation list: unread count pill, last message preview, relative time.
- Chat bubbles: sender right in primary tint, receiver left in surface; timestamps grouped; read ticks.
- Keyboard-safe composer pinned to bottom.

### 3.7 Empty, loading and error states
- Loading: skeleton cards that match real card shapes (no spinners on lists).
- Empty: illustration-free icon, one-line message, single primary action (e.g. "Post the first update").
- Error: short message, retry button, no raw error text.

## 4. Motion tokens
| Token | Value |
|---|---|
| Micro (taps, toggles) | 120–180 ms, ease-out |
| Standard (sheets, page) | 260–320 ms, spring (damping ~0.8) |
| Like pop | ~300 ms total, overshoot ≤ 20% |
| Reduced motion | all springs → 0–120 ms linear fades |

## 5. Accessibility
- Every gesture has a button alternative (swipe-to-dismiss sheets have a close button; reorder via buttons).
- Tap targets ≥ 48 dp.
- Screen reader: state changes announced (liked, RSVP confirmed, order status changed), once.
- Dynamic type up to 200% without clipping; long names wrap, not truncate, in detail screens.
- Focus order follows visual order; focus returns to opener after sheets/dialogs.

## 6. Resilience checks (test list)
- Rapid repeated like taps: final state matches server.
- Sheet dismissed mid-animation; reopened immediately.
- Back navigation from sheet, composer and chat thread.
- Long titles (80 chars), long names, empty bios, no avatar.
- Slow then failed network on like, RSVP, order transition.
- Keyboard open on sheets and chat.

## 7. Open items
- Confirm palette and typeface with the owner.
- Frame-by-frame review of the two Open UI clips before M1 polish.
- Dark theme contrast audit at M1 exit.
