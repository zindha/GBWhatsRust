# Paired-account acceptance pass — 2026-12-12

Live-account verification of the current GBWhatsRust release, run with the
account holder at the keyboard. Everything before this pass was verified with
offline/demo fixtures only. Work through the sections in order; record
Pass / Fail / Blocked plus a one-line note per item. Do not mark an item
passed from a fixture or demo run.

## Safety rules

- Default send target is the **self chat** ("Message yourself"). Send to a
  real contact only if that contact is named in the item's note first.
- Calls and group tests need a consenting peer. Arrange times before
  starting sections D/E; never cold-call a contact for a test.
- The test group created in section E is disposable: leave/delete it when
  done and note that here.
- Published test statuses must be deleted right after checking them on the
  phone, and noted here.
- If a fresh isolated profile is used, unlink the device when the pass ends
  (Linked devices on the phone) and note it here.
- Never paste message bodies, phone numbers or codes into this file. Chat
  names, ticks, timings and error text are enough.

## Baseline (fill in before starting)

- [ ] Release executable: `target\plus-base\release\gbwhatsrust-native.exe`
- [ ] SHA-256: `A70AD65DE03BC08E32B1A25345D5A02185D46583AF205E9941FACD1AC1933482`
- [x] Git commit: `19427a4` (plus acceptance commits, head `2e592fc` at pass start)
- [x] Profile used: existing linked profile (`%APPDATA%\WhatsRust\WhatsRust-Plus`), chosen 2026-12-12
- [x] Date/time started: 2026-12-12
- [ ] Peer for calls/group tests (first name only): ______________

## A. Session, sync and identity

- [x] App launches from `Start-GBWhatsRust.cmd` to the chat list (no QR screen)
  with the expected account; no repeated reconnect/banner loop.
  (Passed 2026-12-12, reported at the keyboard.)
- [x] History sync completes; chat list order, unread counts, names, previews
  and timestamps match the phone for at least three spot-checked chats.
  (Passed 2026-12-12, reported at the keyboard.)
- [ ] Opening one unread chat marks it read on desktop and phone; unread
  badge clears in the rail/title.
- [ ] Window close hides to tray (if enabled) and tray reopen restores the
  same window; second launch surfaces the running copy instead of opening a
  duplicate (single-instance).
- [ ] Media/profile pictures render for chats that have them (no blank or
  stale avatars after sync).

## B. Messaging core (self chat, then one named peer)

- [ ] Send text: single ✓ → double ✓✓ → blue ✓✓ progression matches the
  phone; no "unconfirmed"/uncertain banner remains after a minute.
- [ ] Long message with emoji, multiple lines and a link: renders correctly
  on the phone, link preview appears.
- [ ] Reply/quote a message; quoted context shows correctly on both sides.
- [ ] Edit a sent message inside the window; peer/phone shows "edited".
- [ ] Delete-for-everyone a sent message inside the window; phone shows the
  deletion marker. (Do this on the disposable self-chat copy too.)
- [ ] React to a message with emoji; reaction appears on the phone.
- [ ] Forward a message to the self chat; forwarded label state matches the
  GB forwarding settings (tagged/untagged as configured).
- [ ] Star a message, then find it from Starred in the rail.
- [ ] Typing indicator: peer sees "typing…" while composing here, and here
  sees the peer's indicator (unless a privacy override is on — note which).
- [ ] Global search: find a known old phrase, jump to the message, correct
  chat opens at the right place.
- [ ] Draft persistence: type in a chat, switch away and back — draft
  intact; restart app — draft still intact.

## C. Media transfer

- [ ] Send a photo (HD setting off, then on): arrives sharp/with expected
  quality on the phone; progress and completion states are sane.
- [ ] Send a document (~10 MB) and a short video: playback works on phone;
  progress/cancel behave if cancelled once.
- [ ] Receive a photo/video/voice note sent from the phone: downloads,
  plays in-app, voice speed control works.
- [ ] Record and send a voice note from desktop; phone plays it correctly.
- [ ] View-once photo received from the peer (if peer agrees): opens once,
  UI state after viewing matches GB preserve/mask settings as configured.

## D. Calls (consenting peer required — arrange first)

- [ ] Outgoing voice call from desktop rings the peer; answer → two-way
  audio; mute toggle works; hang up → call-log entry with correct
  direction/duration on both.
- [ ] Outgoing video call: camera preview, peer video renders, switch
  audio/video devices mid-call if available.
- [ ] Incoming voice call (peer calls this account): rings, accept connects,
  decline ends cleanly with correct log entry.
- [ ] Missed incoming call (let it ring out): missed-call log + notification
  behaviour correct, no stuck ringing surface.
- [ ] Group call with one extra participant (3 total): join/leave leaves
  call state consistent for everyone.
- [ ] Call-controls hidden setting / confirm-before-call setting: if
  enabled, verify the settings-page toggles actually gate the call buttons
  and the confirmation dialog appears.

## E. Groups (disposable test group)

- [ ] Create test group (subject + the named peer); it appears on the phone.
- [ ] Rename group and set/clear a description from desktop; phone updates.
- [ ] Member list loads with correct roles; promote the peer to admin and
  demote back; changes reflect on the phone.
- [ ] Invite link copies and opens the group join preview; QR renders.
- [ ] Send a group message with @mention of the peer; phone notifies/highlights
  as a mention.
- [ ] Leave the test group from desktop (or the peer removes this account);
  group disappears from the list; delete the group if you're the last admin.

## F. Status

- [ ] Rail **Status** button (and Ctrl+Shift+3): opens the viewer, lights
  while open, closes with Esc, does not toggle closed on re-click.
- [ ] View a contact's text and photo status: renders, and — with anonymous
  viewing at its configured setting — the author's viewer list on the phone
  matches the claim (anonymous on ⇒ absent; produce a receipt only via the
  explicit viewed action when anonymity is off).
- [ ] Publish a text status from desktop; it appears on the phone under
  Status; delete it from the phone or desktop and confirm removal.
- [ ] Publish a photo status; check audience/quality on the phone, then
  delete it.
- [ ] Unviewed-status badge on the rail Status button clears after viewing.
- [ ] Immersive viewer (Open on a status row): full-height media with
  animated progress segments that auto-advance (hold to pause);
  ←/→/Space/Escape and edge taps step between statuses and authors;
  stepping past the last closes it. A typed reply sends to the author and
  opens their chat; stepping to another author clears a half-typed reply.

## G. Channels (includes today's rail work)

- [ ] Rail **Channels** button (and Ctrl+Shift+4): list filters to channels
  only, header title reads "Channels", button lights; switching back via
  **Chats** (Ctrl+Shift+1) restores the normal list.
- [ ] Open a followed channel: history loads, composer is absent/read-only
  as expected for a follower, reactions shown by others render.
- [ ] React to a channel post (if enabled by the channel): receipt appears
  for the channel/phone.
- [ ] Mute and unmute the channel; mute state matches on the phone.
- [ ] Unread badge on the rail Channels button appears/clears correctly.
- [ ] Leave the channel from its menu (chat-list right-click or the
  conversation menu → Leave channel), confirm the leave lands and the
  channel leaves the filtered list; rejoin from the phone and confirm it
  returns.
- [ ] Join by invite: with no channels followed, the Channels header's Join
  button opens the dialog; pasting a real channel invite link joins it,
  the dialog closes, and the channel opens in its chat. A bogus link shows
  an error and sends nothing.
- [ ] Own channel: create one from the Channels header (name + optional
  description), post a text update and a photo to it, edit the text post,
  delete it for everyone; a channel you only follow must still show no
  composer. Rename it and change the description from Edit channel. In a
  disposable channel, change and remove the photo from channel info. Publish
  single-answer and multiple-answer polls. Verify both on the phone and
  remove the test posts. Desktop voting and admin management remain open.
- [ ] Sidebar hidden (Ctrl+B): Status/Channels stay in the rail above the
  avatar column and keep working.

## H. Privacy / GB toggles (spot-check, defaults first)

- [ ] Ghost mode on: peer observes no read ticks, no typing, no status-view
  receipt for messages sent during the test; turning it off restores normal
  behaviour. Note any leak.
- [ ] DND (rail button): connection pauses (banner/state), local chats stay
  readable, resume reconnects without relinking.
- [ ] Privacy blur (Ctrl+Shift+B): chat list names/previews mask until
  hovered; toggling off restores.
- [ ] Read-receipts-on-reply (if enabled): opening the peer chat sends no
  ticks until this account replies there.
- [ ] Notification privacy: with hide-sender/hide-preview on, a test message
  from the phone produces a desktop notification without name/text.

## I. Persistence and restart

- [ ] Full quit (tray → Quit), relaunch: same account, chats, drafts,
  unread/divider state and settings intact; no re-pairing or resync storm.
- [ ] Sending immediately after relaunch works (first message after restart
  reaches `sent`, no uncertain state).

## K. Communities (live — deferred to the home session)

Implemented offline (rail destination, fetch, panel, tests) but only
verifiable live. Needs an account that participates in at least one
community; if this account has none, note that and skip to the join check.

- [ ] Rail **Communities** button (and Ctrl+Shift+5): panel replaces the
  list, header reads "Communities", button lights; Back button, Escape and
  the rail's Chats button all leave it.
- [ ] First open shows the loading state, then this account's communities
  with correct names and participant counts (spot-check against the phone).
- [ ] Expanding a community lists its subgroups: announcement subgroup
  first with its badge, general chat badged, others by name; counts match
  the phone.
- [ ] Opening a joined subgroup opens that group chat (messages load,
  sending works); opening the announcement subgroup shows its read-only
  state for non-admins correctly.
- [ ] A subgroup this account has not joined shows a Join button instead of
  opening; clicking it shows "Joining…", then the subgroup becomes
  openable and also appears in the normal chat list. An approval-only
  subgroup shows the "admin must approve" message instead.
- [ ] Community management: create a community from the panel header
  (name + optional description); its announcement/general subgroups open.
  Add a subgroup, link an existing group, and unlink a non-announcement
  subgroup; deactivate a throwaway community behind its confirmation and
  confirm its groups survive as standalone groups.
- [ ] Unread badge on the rail Communities button matches the total unread
  across joined subgroups; reading a subgroup clears its share.
- [ ] Retry after a forced failure (e.g. DND on, then open Communities):
  error state appears, Retry recovers when DND is off.
- [ ] If the phone joins a new community/group while the app is open,
  Retry/refresh shows it without restarting the app.
- [ ] Narrow window: list shows rail + Communities; opening a subgroup
  slides to the chat and Back returns to the panel.

## Results

| Section | Pass | Fail | Blocked | Defects |
|---|---|---|---|---|
| A | | | | |
| B | | | | |
| C | | | | |
| D | | | | |
| E | | | | |
| F | | | | |
| G | | | | |
| H | | | | |
| I | | | | |
| K | | | | |

Defects found (one line each: section, what happened, expected vs actual):

1.
2.
3.

## Sign-off

- [ ] Disposable test group left/deleted; test statuses deleted.
- [ ] Isolated profile (if used) unlinked on the phone and noted above.
- [ ] Failures filed as follow-up tasks/commits before Communities work starts.
