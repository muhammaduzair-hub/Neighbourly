# Neighbourly: bug report from negative testing

Date: 1 January 2027. Tested on the local server and the current, uncommitted code. **All 37 bugs were fixed the same day**, each covered by tests. One smaller note at the end of "Low" is open.

## Result

| Severity | Count | Open | Meaning |
|---|---|---|---|
| Critical | 2 | 0 | Fix before anyone outside the team uses the app |
| High | 6 | 0 | Privacy, or something users will run into |
| Medium | 16 | 0 | Wrong result in less common situations |
| Low | 13 | 0 | Small, or only possible by going around the app |

The tests are `supabase/tests/hardening_test.sql`, `mobile/test/hardening_test.dart`, `mobile/test/hardening_local_test.dart` and, for large text, `mobile/test/design_screens_test.dart`.

### How it was tested

- **Server:** scripts acting as real users sent wrong, hostile and simultaneous requests through the public API.
- **App:** new tests with bad input, slow or failing network, double taps, sign-out in the middle, large text and a small phone.
- **By hand** on the iPhone 17 simulator: create event, new post, search and dark mode. No bugs found there.

Every bug was reproduced, and the main ones were run a second time to confirm them. Where something was only read in the code, the text says "from the code". The bugs marked "API only" can't be caused from the app's own screens, only by someone who sends requests to the server directly.

---

## Critical

### 1. Someone else can own the account you sign up for ✓ fixed

1. An attacker signs up with your email and their own password, and never enters the code.
2. Later you sign up with the same email and your own password, and enter the code from your inbox.

- **Expected:** your password and name are used.
- **Actual:** your password is refused, the attacker's password works, and the profile has the name they chose.
- **Honest users hit this too:** sign up, go back, sign up again with a different password. Only the first password works.
- **Cause:** the server keeps the first password of an unconfirmed account, and the app never sets it again. `auth_repository.dart`, `signUp` and `verifyCode`.
- **Fixed:** the app saves the password and name you typed right after the code, before it signs in. The other person's password stops working.
- **Still possible:** if you stop on the code page and sign in later, only your password is saved, so check the name on your profile. If the connection drops between the two steps and you never try again, the first password stays until you reset it.

### 2. One malformed post leaves Home loading forever for every neighbour (API only) ✓ fixed

A post whose photo list is a list inside a list is accepted by the server and sent to everyone nearby.

- **Expected:** the server refuses it.
- **Actual:** the app can't read it, and the whole page of posts is lost. Home keeps loading, with no error and no way to retry. Proven with the app's own feed code against the real server.
- **Same hole:** photo lists of help requests and services, and the work days of a provider. Work days also accept 20,000 entries.
- **Cause:** the checks in the migrations `20261223000003_feed.sql`, `20261231000003_photos.sql`, `20261231000004_help_and_events.sql` and `20261231000011_services_and_orders.sql` ignore nested lists. `guard()` in `failure.dart` doesn't catch reading errors.
- **Fixed:** the database refuses lists inside lists for posts, help requests, services and work days, and more than 7 work days. An answer the app can't read now shows the normal error with Try again.

---

## High

### 3. Anyone can list all users who have a profile picture (API only) ✓ fixed

- **Steps:** any signed-in person, anywhere in the world, asks the photo storage for its folders. Each folder name is a user id. They can download the picture, and after muting that id they can read the shown name, bio, city and neighbourhood.
- **Expected:** `DATABASE.md` says nobody can list who has an account.
- **Actual:** all 14 users with a picture were listed.
- **Cause:** `can_see_photo` allows every profile picture without checking the distance, and the same rule decides what can be listed. Muting opens the profile row.
- **Fixed:** nobody can list the files of others, copy them or make links to them. Muting or blocking gives a name for your own list and nothing else.
- **Still possible:** someone who already has the exact path of a profile picture can open it from anywhere. Paths contain a random part and are only sent to people who can see that person in the app.

### 4. A neighbour's hidden location can be worked out (API only) ✓ fixed

- **Steps:** move your own area again and again, and read how far away a post is each time.
- **Expected:** the PRD says the location is never returned to others.
- **Actual:** about 70 tries gave exactly the stored point. That point is rounded to about 110 m, so it shows the street, not the house. For services the distance follows the provider's current area, so a move can be followed.
- **Cause:** the distance is exact to 0.1 km, and the area can be changed without limit.
- **Fixed, both as you decided:** distances count from the middle of a block of about 500 m and are rounded up to whole kilometres. The area can change 5 times in 24 hours. The same attack now ends 5.4 km away from the real point.
- **Still possible:** with many days or many accounts someone can find the block, but not the street. A provider who moves to another block can still be noticed.
- **What users notice:** "Within 4 km" instead of "3.3 km away", and nothing is closer than 1 km.

### 5. A name that starts with an emoji breaks pages ✓ fixed

- **Steps:** use the name "😀 Ali" or "Ali 🌻". Open your own profile, or have a neighbour open your post or chat.
- **Expected:** initials in the circle.
- **Actual:** drawing the initials fails with an error, for neighbours too. How this looks in a release build wasn't checked.
- **Cause:** `app_state.dart:41` takes half of the emoji.
- **Fixed:** initials take the first whole character.

### 6. "Discard draft" while publishing still publishes ✓ fixed

- **Steps:** on a slow network tap Publish, then Close, then "Discard draft".
- **Expected:** nothing is posted.
- **Actual:** the post goes out without a message. Help requests, events and services use the same code.
- **Cause:** `composer_page.dart`, `_close` ignores that a publish is running.
- **Fixed:** while it is sending, Close and the back button only say "Still sending. One moment."

### 7. Trying again after a lost connection posts twice ✓ fixed

- **Steps:** tap Publish. The post is saved, but the answer gets lost. The app says "Could not connect". Tap Publish again.
- **Expected:** one post.
- **Actual:** two. From the code, the same goes for comments, help requests, events and services. Chat messages and service requests are safe.
- **Cause:** new items carry no id from the phone, so the server can't recognise the second try.
- **Fixed:** posts, comments, help requests, events and services carry an id from the phone, and a second try finds the first one.
- **Still possible:** if you change the text before trying again, it counts as something new, so both can appear.

### 8. Forgot password: going back can leave you signed in ✓ fixed

- **Steps:** enter the right code and tap Back before the answer arrives.
- **Expected:** leaving without a new password signs out.
- **Actual:** the phone stays signed in, although the app shows the sign-in pages. The next start opens Home. From the code, closing the app on the "new password" page does the same.
- **Cause:** `auth_pages.dart:761` stops before the sign-out.
- **Fixed:** the code no longer signs the phone in. It only allows choosing a new password, and that is forgotten when you leave the page or close the app.

---

## Medium

All fixed.

| # | Bug | Now |
|---|---|---|
| 9 | **Booked at a price never seen.** The customer saw Rs 500 and got an accepted order for Rs 9,999,999. | The app sends the price on screen. If it is not right any more, the server refuses, and the app shows the new price to send again or not. |
| 10 | **Comment count could be pushed down** on someone else's post by deleting and restoring your own comment (API only). | A deleted comment cannot be restored. |
| 11 | **Places at events.** A host could leave their own event (API only) and land on the waitlist. A blocked guest kept their place. | The host's place stays. After a block, both lose their places at each other's coming events, and the next person waiting moves up and is told. The block question says so. |
| 12 | **Booking started months early**, and booked on a day the provider has switched off. | The provider can start from 12 hours before the booked time; until then the button is not there. The date picker and the server only take days the provider works. |
| 13 | **Suspended accounts could still post, join events and order.** | They can add and change nothing others see, and the app says why. They can still delete, cancel, block, report, and decline or finish orders. There is still no screen to suspend someone. |
| 14 | **A chat message could be sent from the next person's account** after signing out while it was waiting. | Waiting messages stop at sign-out. They are not sent and there is no notice about it. |
| 15 | **A privacy switch could end up the wrong way round** after switching on and off while the first save failed. | A failed save goes back to what the server has, and a later tap on the same switch decides. |
| 16 | **Refresh undid what you just did,** such as blocking or posting. | An answer from before the change is thrown away and asked for again. |
| 17 | **Photo counter showed "4/2"** after the post above was removed. | The counter belongs to its post. |
| 18 | **It worked, but the app said "Could not connect"** when only the reload failed. | The app reports the change itself. Also fixed for joining an event, help requests and working days. The screen shows the change after the next refresh. |
| 19 | **Saving a post twice quickly showed the wrong state.** | The second tap waits for the first, as with Like. |
| 20 | **The next person got the last person's filters** on the same phone. | Signing out resets them. |
| 21 | **Distance chosen in the welcome tour was lost** on a slow network. | The choice stays and is saved, also when the first try to load fails. |
| 22 | **Forgot password was stuck for 30 seconds** after going back. Sign-up too. | The code page opens again, if this email got a code before. Otherwise the app still says to wait. |
| 23 | **Large text broke the layout** on Home, in the bottom bar, in chat, Explore and Activity. | Every screen was checked at 130% and 200%, on a normal and on the smallest phone: no text is cut off, drawn over another or broken inside a word. Badges and buttons move below the text when there is no room. Labels in the bottom bar, initials and very large titles grow less than other text. |
| 24 | **Emoji were counted differently** by the app and the database. | The app counts and stops where the database does. One emoji can count as several characters. |

---

## Low

All fixed.

| # | Bug | Now |
|---|---|---|
| 25 | A blocked person can find out that they were blocked, because muting then fails (API only). | Anyone can be muted, whether they blocked you or not. |
| 26 | Blocks don't cover everything: reviews by someone you blocked stay visible, and a blocked customer can still send a text as the reason for cancelling. | Reviews by people you blocked, or who blocked you, are hidden. In an order, you no longer see the reason, quote text, review or reply of someone you blocked. Unblocking brings them back. The star average still counts every review. |
| 27 | Posts made only of invisible characters can be published from the app. Posts, comments, titles, names and reviews of only spaces are accepted by the server (API only). | The app and the server have the same list of characters that show nothing. Text made only of those counts as empty, everywhere. |
| 28 | The same service request sent three times at once gives an error for two of them, although the order exists. Three replies to one review at once overwrite each other (API only). | The same request waits for the first one and then succeeds. Of several replies, the first stays and the others are refused. |
| 29 | The author can delete the photo of a reported post, and the same person can report the same thing any number of times (API only). | The photos of a reported post, help request, event or service can't be deleted while the report is open, except by deleting the account. There is one open report per person and thing; reporting again is thanked and changes nothing. |
| 30 | A name with a very long first part (78 letters) is refused in the profile although it is within the limit, and gives a server error at sign-up (API only). The sign-up half wasn't run a second time. | Long first names are shortened for neighbours. At sign-up, a name is cut to 80 characters, and a blank one is replaced by the first part of the email. |
| 31 | A like given in Saved posts doesn't show on Home until a refresh. | Already solved by the fix for number 14; now there is a test for it. |
| 32 | A profile save that ends after sign-out shows the old name and bio to the next person. Needs a very slow save. | After a sign-out, nothing that was still being saved is shown any more: profile, working days, photo, area, blocked and muted people. |
| 33 | Help can be asked for a time today that has already passed. | The form asks for a time in the future. |
| 34 | "Discard draft?" appears after opening Edit and changing nothing. | The question only comes when something was changed. |
| 35 | Loose checks: emails like `a@b..com` pass, and a place limit of "2.5" passes. From the code, 2.5 becomes 2, and a pasted "NaN" would leave the form loading. City and neighbourhood have no length limit in the form. | Such emails are refused, and the limit must be a whole number. City and neighbourhood stop at 120 characters, like in the database. |
| 36 | If the session has ended on the "new password" page, the app only says "Something went wrong", with no way to get a new code. Partly from the code. | The app says that it took too long, with a link to get a new code. |
| 37 | Accessibility: switches are 28 px and tabs about 40 px high, where the design asks for 44. Three buttons in My services have low contrast in dark mode. From the code, Like doesn't tell a screen reader whether it is on. | Switches, tabs and choice buttons are at least 44 px high. Tabs now react on their whole height, not only on the text. Hidden services are no longer faded. Like tells screen readers its state and the count. |

### Smaller notes

- ~~Authors can restore their own deleted post through the API. This would undo a removal by a moderator.~~ Fixed: deleted posts, help requests, services and event comments stay deleted.
- **Open:** a file that isn't a picture is stored when it is labelled as one. The database only sees the label, so this needs a small function on the server that looks into the file.
- ~~A photo link made before a block keeps working afterwards.~~ Fixed with number 3: such links can't be made any more.
- ~~Passwords such as `12345678` are accepted by the server.~~ Fixed: the server and the app ask for 8 characters with letters and a number. The app used to accept `12345678` as well. On a hosted project this is set under Authentication, not by a migration.

---

## What held up

- **Signed-out visitors** get nothing: no tables, no photos, no functions.
- **Other people's data:** nobody could change or delete it, read others' orders or chats, or send messages in someone else's name. Email addresses didn't leak.
- **Uploads** into other people's folders, wrong types and too large files were refused.
- **Orders:** wrong order of steps, wrong person, own service and a second review were refused. The limit of 10 requests a day held.
- **Events:** two people taking the last place at the same moment worked correctly.
- **Codes:** wrong, used and other people's codes were refused.
- **Account deletion** left no profile, messages, photos or sessions behind.
- **Forms** refuse empty text and spaces, and ask before throwing away a draft.

## Not tested

- A real iPhone or Android phone, the Android app, VoiceOver, push and real email delivery
- Live updates arriving out of order, and something being deleted by someone else while you have it open
- Right-to-left text, change of year and daylight saving
- Guessing codes by trying many, and heavy load
- Anything that takes days, such as quotes running out after 7 days
