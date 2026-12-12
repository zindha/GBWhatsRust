# Plus coverage audit — 2026-12-05

Derived from `docs/zapfast-plus-matrix.md` (121 rows). This audit is about what
exists in the code today, not about what the upstream fork claims.

## Summary

- **121** rows total.
- **66 wired** (many partial; not an acceptance count): PLUS-03, 05, 06, 07, 12,
  13, 14, 15, 17, 18, 24, 25, 29–38, 39, 40, 41, 42, 43, 48, 49, 50, 54, 55,
  56, 57, 58, 59, 60, 61, 62, 63, 65, 66, 67, 68, 72, 73, 88, 91, 92, 93, 94,
  95, 96, 97, 98, 99, 100, 105, 112, 113, 114, 115, 116, 117, 118.
- **55 not implemented**, grouped below. The earlier count omitted the already
  partial PLUS-38 from the wired list while mentioning it below.
- Completed code rows and previously present implementations (the status-cap
  cycle did not complete nine workflows; no fresh end-to-end certification is
  implied):
  **PLUS-07** preserves a revoked status with a marker and hard-caps the store at
  200 rows; **PLUS-12** defaults to anonymous status views with explicit
  receipts; **PLUS-18** suppresses receipts per contact; **PLUS-36** absolute
  schedule + month picker; **PLUS-38** local-hour windows; **PLUS-54** per-kind
  cleanup with preview and safe media deletion; **PLUS-65** caption/selectable
  excerpt; **PLUS-105** crimson default with migration-safe profile detection;
  **PLUS-113** global local-pin ordering; **PLUS-48** now includes 15-minute,
  one-hour and tomorrow-at-09:00 reminders, a pending list with cancel and
  go-to-message, in-app banner and native alert; **PLUS-114** uses native generic
  offline→online alerts and click-to-open. Plus-114 live subscription acceptance
  remains unverified. **PLUS-72/73** emit native status alerts with watch
  filtering, and a click opens the status page scrolled to and highlighting the
  exact status. **PLUS-59** adds @all/@admins composer shortcuts; resolved
  roster JIDs are encoded as real `mentioned_jid` metadata, and direct chats
  never claim group mentions. Live notification-set acceptance is unverified.
- Still partial: **PLUS-17** sends composing/paused chatstate from actual input,
  expires after five seconds, and supports a per-chat hide. No recorder exists
  yet.
- Still partial status rows: **PLUS-66/67** list/save retained status media
  without playback or automatic downloads. Status rows stay out of chat
  inventory and search.
- **PLUS-14 implementation delta, 2026-12-07:** one bubble-level gate now hides
  quoted replies, all attachment descriptors/previews, translations and errors,
  rather than only body text. Hidden photos do not decode or enqueue downloads.
  Hover reveal is transient and re-masks on pointer exit; click reveal persists.
  Tests cover image/video/audio/document descriptors and a real local JPEG;
  native debug desktop/360px captures verify masked conversation layout.
  This does not add missing video/audio renderers or operating-system privacy.
- **Native notification delta, 2026-12-07:** message, status, watched-contact and
  due-reminder events now use a lazy Windows shell notifier with generic titles
  and bodies. No sender, avatar, text, filename, or file path enters the OS
  payload; chat identity remains only in the activation target. The queue is
  bounded, DND/lock/focus suppress new alerts, clicks are deferred while locked,
  and activation opens the relevant chat, status page or reminder. `NIM_SETVERSION`
  requests version 4, so balloon clicks are read from `LOWORD(wParam)`. The
  worker is created only after the first alert, keeping startup/QR-idle free of
  its thread, window and icon. Opt-in native shell test passes for icon and
  balloon acceptance. PLUS-48 remains partial because a pending-reminder
  list/removal UI is still absent; PLUS-114 remains live-acceptance-unverified.

Partial within the wired set: 03 (live peer observation unverified), 06 (live
revoke unverified),
42/43 (live GTX service unverified), 49/50 (text forwarding only; no audio/Ptt
metadata), 55 (always-on barrier, local identity), 56 (text-only reader; no
JavaScript/images), 91 (sequential
messages, not albums), 93 (always-on routing, no per-chat
toggle), 94 (text export only), 95/96/98/99 (images only), 97 (images only).

Additional acceptance gaps visible in source: PLUS-25 changes presence/alerts but
does not pause the connection; PLUS-29–34 use a local shared credential rather
than independent app/folder PBKDF2 verifiers and the inventory's complete change,
backoff and pattern-normalization flows. PLUS-57 lacks roster search/filters;
PLUS-105 is not the required
new-install crimson default. These rows are wired, not complete.

Current dispatch foundations: composer/batch, schedule, quick send, broadcast and
auto reply now share durable outgoing-row admission. A reviewed batch uses one
reserved command slot and one SQLite transaction; no file is silently dropped
when the eight-slot channel fills. Staged batches stay with their chat and are
stored in the existing draft attachment column. Scheduled claims survive
interruption, retain their record and use their stable ID for ACK reconciliation;
an enqueue is not labelled sent. Failed persistence prevents dispatch. PLUS-37
accepts empty-keyword catch-all rules and per-rule enable/disable; PLUS-41 handles
case-insensitive exact sends and case-sensitive whitespace-delimited suffixes.

PLUS-88 is **partial**: file-backed bounded upload/download now enforce a 2 GiB
plaintext ceiling, separate encrypted-wire budget and actual sink limits. Image
decode and automatic-download limits are not raised. The protocol still has a
120-second operation deadline; 2 GiB server acceptance and progress/upload-permit
workflows are not verified or complete. PLUS-100 exposes cancellation on each
queued/active attachment; cancellation drops the download future, invokes the
SDK's cancellation guard and never publishes the partial file. Completed files
are not recalled. Native and local-fixture checks are recorded in `status.md`.

## Not implemented, by subsystem

| Group | Rows | Count | Why it is not there |
|---|---|---:|---|
| Privacy / stealth | 1–2, 4, 8–11, 16, 19–20, 26–28 | 13 | Needs privacy-preserving protocol work (last-seen/typing/read suppression, view-once capture) plus notification interception. Always-online/DND, freeze-last-seen, anti-delete, status anti-delete, anonymous status views, per-contact status suppression, read-after-reply/per-chat read suppression, typing hide and hover reveal are wired; the rest is not faked. |
| Calls | 21–23, 46–47 | 5 | No call stack: SDK `voip` is off and there is no call UI, so call rejection/silencing/hiding has nothing to act on. |
| App lock / locked chats | — | 0 | Wired but partial: local PIN/password/pattern gates exist; independent folder credentials, PBKDF2 compatibility, normalized gestures and retry backoff remain incomplete. |
| Translation | — | 0 | Wired: explicit per-message GTX translation with a 4 KiB request bound and pt/en/es/fr/de/it/ja target selector. Live service acceptance is unverified; this is not offline translation. |
| Media send (voice/sticker confirm) | 44–45, 51–53 | 5 | No recording/PTT pipeline, no voice changer, no sticker send path to confirm. |
| Forwarding metadata | — | 0 | Wired for text: default untagged dispatch and per-dispatch override. No audio/Ptt or forward-context transformation exists, so the width of the Plus row is not claimed. |
| Integrated HTTP reader | — | 0 | Wired as a bounded text-only reader: http/https validation, private-address refusal, 2 MiB response and 200k-character text limits, navigation and external open. No JavaScript, inline images or subresources. |
| Groups | — | 0 | Done: member discovery, roster CSV, text mention shortcuts, invite link + QR, per-member and **bulk** promote/demote/remove with confirmation, join-request list with approve/reject. |
| Backup / device transfer | 64 | 1 | PLUS-63 exports an authenticated encrypted local snapshot, but restore, re-keying, media inclusion and device-to-device transfer are not implemented. |
| Copy/excerpt actions | — | 0 | Done: plain text, text with sender/time, separate media caption, and a selectable excerpt dialog with Copy all. |
| Status | 69–71 | 3 | Text publishing, a bounded status viewer with download/save for retained media, new-status alerts and an author watch list are wired. Photo/video/HD publishing, split video and revoke protection remain absent. |
| Video/sticker/audio media | 74–87 | 14 | No video player, transcode, sticker engine or audio pipeline; the app only downloads images. |
| Large/batch/policy transfers | 89–90 | 2 | Video send policy and inline fitting are absent. PLUS-88 has bounded 2 GiB local streaming but remains partial; PLUS-100 cancellation is wired; PLUS-94 protects text export only. |
| Sticker sync/export, JPEG q98 | 101–104 | 4 | No sticker model; no image re-encode pipeline (only bounded JPEG decode of received photos). |
| Emoji styles | 106–108 | 3 | Requires emoji font packs/downloads and a cache; the picker uses system glyphs only. |
| Updater | 109–111 | 3 | No update feed, signature or installer. Would need a release channel and integrity design before code. |
| Online alerts | — | 0 | Wired for direct contacts: bounded SDK presence subscriptions and offline→online transition alerts. Current presentation is taskbar attention plus status, not a native desktop notification. |
| Fork branding | 119 | 1 | Not applicable: WhatsRust is its own product, not a rebrand of ZapFast Plus. |
| Localisation | 120 | 1 | UI strings are hard-coded across many modules; a real localisation pass is a multi-round refactor. |
| Distribution identity | 121 | 1 | Not applicable: no AUR/package identity to rename. |

## Suggested order for the remaining rounds

1. **SDK-backed chat/privacy rows** — blocking (`block`/`unblock`/`get_blocklist`),
   labels/favorites sync, server quick replies, per-chat lock/archive actions; the
   APIs already exist and each is a small UI + command pair.
2. **Media subsystem (video/sticker/status/voice)** — the largest block (31+ rows);
   needs a real player, transcode and sticker pipeline before individual rows are
   honest.
3. **Small message actions (65) and caption/excerpt copy** — cheap, visible.
4. Only then consider media/video work, which is 27+ rows but needs an entire
   send/render pipeline and would consume most remaining rounds.

Privacy rows (24) and status (8) are the largest blocks and also the least honest
to fake; they should be scoped explicitly rather than marked "done" by UI labels.
