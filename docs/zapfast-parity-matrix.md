# ZapFast–WhatsRust parity matrix

> Finalized: 2026-11-30. Official product sources retrieved 2026-11-29.
> Product baseline: **ZapFast v0.21.3**, released 2026-11-17. Includes the
> ZapFast product inventory, a read-only WhatsRust implementation audit,
> exact gaps, tester acceptance criteria, and a proposed implementation order.

## Reading this matrix

- **Public desktop** means the capability is documented for the public ZapFast
  desktop product or in a stable release. The official sources establish public
  distribution and an MIT-licensed repository, but do **not** publish a price
  or a Free-versus-paid entitlement table. Therefore “Public desktop” is not a
  claim that a commercial free tier exists.
- **ZapFast Plus — unverified / not present in allowed authoritative sources.**
  The official `zapfast.rocks` sitemap and the official repository's current
  and v0.21.3 README/docs/release material contain no ZapFast Plus or pricing
  page and establish no Plus entitlements. No gated features are inferred.
- **Release status:** the release baseline is v0.21.3. Versioned README/docs and
  release notes establish the stable inventory, subject to the explicit
  development exclusions below. A public docs page is not by itself proof
  that every detail shipped. The retrieved release page reported 66 commits
  on `main` after v0.21.3; that is a dated observation, not a fixed live count.
  Starred messages, pinned messages, enhanced reaction roster UI, and clickable
  read/delivery info are excluded from shipped counts because the current user
  guide explicitly labels them **Development builds**, despite conflicting
  older release notes.
- Tester criteria are acceptance checks for a parity implementation. They are
  not evidence that ZapFast itself was launched here.

## Tier and release evidence

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| ENT-01 | Public desktop product | Public desktop | Native WhatsApp companion client; Rust/egui/fastframe; no browser engine. | Linux, macOS, Windows; v0.21.3 product baseline. | [product](https://zapfast.rocks/what-is-zapfast/) · [README](https://github.com/crmne/zapfast/blob/v0.21.3/README.md) | Verify the product is a local native desktop client and does not require an embedded web browser. |
| ENT-02 | Open-source distribution | Public desktop | Repository is MIT licensed and source/build/package artifacts are public. | Official GitHub repository; no paid entitlement stated. | [README/license](https://github.com/crmne/zapfast/blob/v0.21.3/README.md) · [LICENSE](https://github.com/crmne/zapfast/blob/v0.21.3/LICENSE) | Verify the public source and license links are reachable; do not add a subscription gate without official evidence. |
| ENT-03 | ZapFast Plus / paid entitlements | Unverified — not present in allowed official sources | No official Plus page, pricing page, tier table, or Plus-gated feature is present in the reviewed official site/repository sources. | Searched official sitemap, product/docs, repository README, current docs tree, v0.21.3 docs tree, and release material only. | [official sitemap](https://zapfast.rocks/sitemap.xml) · [repo docs at v0.21.3](https://github.com/crmne/zapfast/tree/v0.21.3/docs) · [repo docs on main](https://github.com/crmne/zapfast/tree/main/docs) · [releases](https://github.com/crmne/zapfast/releases) | Do not invent Plus-only features, account/billing flows, or gates. Keep any Plus row unverified until an official first-party source establishes it. |
| ENT-04 | Stable release and version drift | Public desktop | v0.21.3 is the current stable/download version in the official site and was released 2026-11-17. | GitHub release page says `main` is 66 commits ahead; current docs can include development-build text. | [download](https://zapfast.rocks/download/) · [v0.21.3 release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Run release-parity checks against v0.21.3 behavior first; separately label any `main`-only behavior. |

## Product, linking, and installation

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| CORE-01 | Link WhatsApp companion device | Public desktop | Pair by QR code or eight-character phone-number code; recent chats sync, and older history can be fetched while scrolling. | Phone remains the source companion; link survives restart. | [README linking](https://github.com/crmne/zapfast/blob/v0.21.3/README.md#link-your-phone) · [how it links](https://zapfast.rocks/how-it-links/) | Pair a test account by both supported methods; confirm recent history appears and relinking is not required after restart. |
| CORE-02 | Multiple WhatsApp numbers | Public desktop | Link more than one number and switch accounts in one window. | Per-account state, archive, cache, and settings are kept separate. | [product](https://zapfast.rocks/what-is-zapfast/) · [settings/files](https://zapfast.rocks/settings-and-files/) | Link two test numbers; switch between them and confirm chats, notifications, drafts, and files do not cross accounts. |
| CORE-03 | Linux packages | Public desktop | AUR, Nix/Home Manager, Debian/Ubuntu `.deb`, Fedora/openSUSE RPM, Flatpak, tarball, and AppImage are documented. | v0.21.3 includes x86_64 and ARM Linux artifacts; Flatpak is not on Flathub. | [download/Linux](https://zapfast.rocks/download/#linux) · [v0.21.3 assets](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Verify each target package has a v0.21.3 installation path; do not require Flathub. |
| CORE-04 | macOS distribution | Public desktop | Universal DMG and Homebrew cask; signed and notarized app. | One universal artifact for Apple Silicon and Intel. | [download/macOS](https://zapfast.rocks/download/#macos) · [release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Verify the universal artifact can be selected for both supported Mac architectures and uses native macOS window/Dock behavior. |
| CORE-05 | Windows distribution | Public desktop | x86_64 and ARM64 MSI installers; portable ZIP also documented. MSI needs no administrator rights. | OpenGL 2.1+ required; v0.21.3 release includes both architectures. | [download/Windows](https://zapfast.rocks/download/#windows) · [release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Verify install and portable launch paths are distinct; confirm no admin prompt is required for the documented MSI path. |
| CORE-06 | Native/lightweight operation | Public desktop | Product claims under-one-second startup and about 200 MB idle RAM in a Linux test; no Chromium/browser engine. | Benchmark is a Linux measurement, not a cross-platform guarantee. | [benchmarks](https://zapfast.rocks/benchmarks/) · [product](https://zapfast.rocks/what-is-zapfast/) | On a comparable Linux test host, record startup and idle memory separately; do not convert the Linux claim into a Windows/macOS SLA. |
| CORE-07 | No ZapFast-operated backend | Public desktop | Product boundary says no hosted backend, telemetry, or ZapFast-operated account system; it links to WhatsApp directly. | This is a product boundary, not an offline-mode promise. | [PRODUCT.md](https://github.com/crmne/zapfast/blob/main/PRODUCT.md) · [CONTRIBUTING](https://github.com/crmne/zapfast/blob/v0.21.3/CONTRIBUTING.md#before-opening-an-issue) | Inspect network behavior in a controlled test and confirm account/message data is not routed through a ZapFast service. |

## Messages, chats, and interaction

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| MSG-01 | Formatted text composer | Public desktop | Supports WhatsApp-style bold, italic, strikethrough, monospace, block quotes, emoji, multiline input, and configurable Enter-to-send. | Ctrl shortcuts; Command equivalents on macOS. | [using ZapFast](https://zapfast.rocks/using-zapfast/#writing) · [v0.21.3 README](https://github.com/crmne/zapfast/blob/v0.21.3/README.md#your-chats-on-your-desktop) | Send each format and a multiline message; verify the setting changes Enter/Shift+Enter behavior without losing draft text. |
| MSG-02 | Drafts and reconnect handling | Public desktop | Saved drafts return when revisiting a chat; the client reconnects after loss and returns refused offline text to the composer. | Behavior is per chat/account. | [using ZapFast](https://zapfast.rocks/using-zapfast/#writing) | Disconnect a test link, attempt a send, reconnect, and verify the text remains recoverable in the correct composer. |
| MSG-03 | Replies, edits, ordinary reactions, forwards, deletion | Public desktop | Reply, edit, add/remove an emoji reaction, forward, and delete messages; forwarding supports up to five writable chats with recipient review. | Ordinary reaction add/remove is released. **Delete for me is local-only in the released v0.21.3 build**; device-synced individual deletion is development-build-only. Enhanced reaction roster and clickable read/delivery info are also excluded; see DEV-03–04. | [using ZapFast](https://zapfast.rocks/using-zapfast/#writing) · [what is ZapFast / limitations](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) · [v0.21.3 release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Exercise reply/edit, ordinary reaction add/remove, both deletion choices and multi-recipient forwarding; stable Delete for me must affect only this computer, while device-sync is not expected; verify failed edits retain prior text and no partial forward is sent. |
| MSG-04 | Message selection and copy | Public desktop | Select individual or ranges of messages, copy in WhatsApp sharing format, forward selected messages, or delete selected messages. | Keyboard and screen-reader navigation documented; Ctrl on Windows/Linux, Command on macOS. | [selecting messages](https://zapfast.rocks/using-zapfast/#selecting-messages) · [copying](https://zapfast.rocks/using-zapfast/#copying) | Select a range spanning off-screen messages; copy and verify sender/time/order are preserved and attachments contribute labels rather than files. |
| MSG-05 | Chat search and contact search | Public desktop | Search chats by name, number, latest message, or locally stored message; New chat matches starts of words and can open the first result with Enter. | v0.21.2 release explicitly shipped word-start search and compact result list. | [chats](https://zapfast.rocks/using-zapfast/#chats) · [v0.21.2](https://github.com/crmne/zapfast/releases/tag/v0.21.2) | Search `will shak`/equivalent fixture and verify the intended contact appears; search message text and jump to the result. |
| MSG-06 | New chat, unsaved number, and group creation | Public desktop | Message an unsaved number with country code; create a group with selected contacts, name, and optional cropped group photo. | WhatsApp privacy may refuse adding a participant; ZapFast reports the refused person. | [chats](https://zapfast.rocks/using-zapfast/#chats) · [v0.21.3 README](https://github.com/crmne/zapfast/blob/v0.21.3/README.md#link-your-phone) | Create a direct chat and a group; verify invalid number input is rejected rather than silently normalized and group creation reports per-person refusal. |
| MSG-07 | Mentions and @all | Public desktop | Mention group members; when member data/permissions allow, mention everyone using localized trigger text that is sent as `@all`. | Groups over 32 require admin permission for everyone mention. | [writing](https://zapfast.rocks/using-zapfast/#writing) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Test ordinary mention, allowed @all, and disallowed @all; verify forwarded/quoted @all does not notify everyone again. |
| MSG-08 | Link previews for sent messages | Public desktop | A paused link in a new text message gets a locally fetched preview card; user can remove the card before sending. | Respects phone setting to disable link previews; local/private-network targets are refused; edits/captions get no card. | [writing](https://zapfast.rocks/using-zapfast/#writing) · [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) | Send a public link, remove its preview, test a local-network URL, and confirm no preview is generated for an edit or caption. |
| MSG-09 | Interactive messages | Public desktop | Displays business templates, reply buttons, simple lists, carousel cards, web links, and copy-code buttons; supported button/list replies quote the original. | Forms, payments, shopping, calls, and carousel choices are unavailable; interactive forwarding is unavailable. | [interactive messages](https://zapfast.rocks/using-zapfast/#interactive-messages) · [compatibility notes](https://github.com/crmne/zapfast/blob/main/docs/interactive-message-actions.md) | Feed synthetic fixtures for each supported action; verify unsupported options are visibly unavailable and never fall back to guessed text. |
| MSG-10 | Polls | Public desktop | Create polls with 2–12 answers; vote, withdraw vote, and inspect result tracks, voter names, and vote times. | Poll creation in disappearing-message chats is documented as unsupported. | [polls](https://zapfast.rocks/using-zapfast/#polls) · [lists/polls](https://zapfast.rocks/using-zapfast/#lists-polls-and-carousels) | Create single- and multi-answer polls; vote/withdraw and reopen results; verify incomplete history is disclosed rather than shown as complete. |
| MSG-11 | Locations | Public desktop | Send a static location from coordinates or supported full map/geo links; preview is shown before send and opens in the system browser. | ZapFast does not fetch map tiles, place names, addresses, or live location updates. | [locations](https://zapfast.rocks/using-zapfast/#locations) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Test valid coordinates, supported map links, a short link, and invalid text; verify invalid input is refused without a guessed location. |
| MSG-12 | Chat state, labels, and group administration | Public desktop | Pin/favorite/archive/mute/mark unread chats; local label chips; clear/delete chats; manage group name/description/photo, invite link, members, admins, permissions, and membership approval where WhatsApp permits. | Pinning a chat differs from development-labeled message pinning (DEV-02). Labels stay local. Group actions require connection/permission. | [chats](https://zapfast.rocks/using-zapfast/#chats) · [settings/labels](https://zapfast.rocks/settings-and-files/#settings) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Test chat pin/favorite/archive/mute/unread, local label persistence and group permissions; verify refusal keeps last confirmed state and labels are not represented as phone-synced. |

## Media, stickers, and files

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| MED-01 | Attachments and captions | Public desktop | Paste/drop/select pictures and files, stage multiple files for review, add caption/reply, remove staged items, and send in staged order. | Wayland and Flatpak clipboard behavior is specifically documented. | [attachments](https://zapfast.rocks/using-zapfast/#attachments) · [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) | Stage a mixed batch, reorder only by restaging if needed, add a caption, cancel, and verify no canceled file reaches the chat. |
| MED-02 | Image review, crop, rotate, and view-once | Public desktop | Review one photo full-size; crop/rotate/reset; send a single supported photo as WhatsApp view-once. | View-once is unavailable for documents and attachment batches. | [attachments](https://zapfast.rocks/using-zapfast/#attachments) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Crop without modifying the original input file; send view-once photo and verify it is a placeholder locally and cannot be enabled for a batch/document. |
| MED-03 | Photo/video albums | Public desktop | Consecutive WhatsApp albums display together; download all and save all are available, with per-item retry. | v0.21.3 fixed automatic album-item downloads when automatic downloads are enabled. | [attachments](https://zapfast.rocks/using-zapfast/#attachments) · [v0.21.3 release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Receive a multi-item album, exercise individual retry and Save all, and verify one failed item does not mark the whole album failed. |
| MED-04 | Video and photo viewer | Public desktop | Full-window viewer supports photo zoom/copy, video seek/mute/speed, album navigation, and message actions; unsupported video formats open in system player. | Built-in video playback supports H.264 in MP4; other formats are not in-app. | [videos/photos](https://zapfast.rocks/using-zapfast/#videos-and-photos) · [v0.21.1 release](https://github.com/crmne/zapfast/releases/tag/v0.21.1) | Open JPEG/PNG/WebP and H.264 MP4; verify navigation/actions; send/open a non-MP4 video and verify system-player fallback. |
| MED-05 | Voice messages and audio | Public desktop | Record/send OGG/Opus voice messages; play with seek and 1x/1.5x/2x speed, preserve pitch, and continue playback across chats. | Microphone and audio stack use the host platform; read/played receipts follow privacy settings. | [voice messages](https://zapfast.rocks/using-zapfast/#voice-messages) · [product](https://zapfast.rocks/what-is-zapfast/) | Record, cancel, send, seek, change speed, switch chats, and verify the recording only starts after microphone input is available. |
| MED-06 | Stickers and GIFs | Public desktop | Search/use emoji, GIFs, WhatsApp stickers, imported Signal sticker packs, favorites, custom packs, and sticker-from-picture creation. | Animated WebP and received Lottie stickers play; sending/favoriting `.was` Lottie stickers is not offered. GIF search uses a GIPHY API key. | [stickers](https://zapfast.rocks/using-zapfast/#stickers) · [settings/GIPHY](https://zapfast.rocks/settings-and-files/#settings) | Send/favorite/search stickers, import a pack, create a pack, and create a sticker from PNG/JPEG/WebP/GIF; verify `.was` restriction. |
| MED-07 | Automatic and manual downloads | Public desktop | Attachments up to 64 MiB may auto-download when visible; larger files download only on click, and any size can be manually downloaded. | Visible stickers auto-download even when the setting is off; failed/expired downloads can retry or request phone re-upload. | [attachments](https://zapfast.rocks/using-zapfast/#attachments) · [product limits](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) | Test files just below/above 64 MiB with auto-download on/off; verify manual click remains available for large files. |
| MED-08 | Download folder and storage controls | Public desktop | Configure download folder, store new downloads under account/chat folders, show storage by media type, clear cache, preserve existing files and avoid overwrites. | Paths and permission conventions differ on Linux, macOS, Windows, and Flatpak. | [settings/files](https://zapfast.rocks/settings-and-files/) · [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) | Change folder, download duplicate filenames, clear one account cache, and verify other accounts/messages and existing chosen-folder files remain. |
| MED-09 | Chat export | Public desktop | Export locally stored messages to UTF-8 text; optionally include downloaded attachments and `_chat.txt` in a ZIP. | Exports are unencrypted; locked chats cannot export; export does not fetch missing history. | [chat exports](https://zapfast.rocks/settings-and-files/#chat-exports) · [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) | Export a normal chat and a chat with missing attachment; verify UTC timestamps, captions, unavailable marker, and cancellation cleanup. |

## Calls

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| CALL-01 | One-to-one voice calls | Public desktop | Start/answer/decline/hang up voice calls; mute; choose microphone/speaker; keep call running while browsing chats. | Call audio follows Linux PipeWire/PulseAudio/ALSA, macOS Core Audio, or Windows WASAPI. | [calls](https://zapfast.rocks/using-zapfast/#calls) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Place and receive a voice call; verify ringing/notification, device selection, mute, minimized call strip, and correct call history. |
| CALL-02 | One-to-one video calls | Public desktop; alpha | Start/switch video in a one-to-one call; camera can be toggled; remote video remains available without a local camera. | Official release calls video alpha; up to 720p/25 fps and adaptive quality are documented. | [calls](https://zapfast.rocks/using-zapfast/#calls) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Test camera permission, no-camera receive-only case, camera toggle, device switch, and degraded network; record alpha limitations instead of treating them as failures. |
| CALL-03 | Group calls | Public desktop; experimental | Group voice/video calls, call links, participant tiles, and group call history are implemented experimentally. | v0.21.3 still warns that group video can freeze briefly; account capability may prevent starting from desktop. | [group calls](https://zapfast.rocks/using-zapfast/#group-calls) · [v0.21.3 limitations](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Test incoming and outgoing group call, call-link join, participant roster, and account refusal; verify the known video limitation is surfaced in test notes. |
| CALL-04 | Calls page and history | Public desktop | Calls rail lists all/missed calls, supports search/callback, and records calls in the originating chat. | Group rows can show participant count; one active call across linked numbers. | [calls](https://zapfast.rocks/using-zapfast/#calls) · [v0.20.0 release](https://github.com/crmne/zapfast/releases/tag/v0.20.0) | Verify newest-first ordering, All/Missed filter, search, callback, account separation, and busy handling for a second number. |

## Privacy, storage, background operation, and settings

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| PRIV-01 | Encrypted local message archive | Public desktop | Per-account message archive is SQLCipher-encrypted; random key is held in the OS credential store. | Linux Secret Service, macOS Keychain, Windows Credential Manager; media/settings remain ordinary files. | [archive encryption](https://zapfast.rocks/settings-and-files/#archive-encryption) · [how it links](https://zapfast.rocks/how-it-links/) | Link an account, restart, and verify history persists; test locked/missing key handling without falling back to a plaintext or disposable archive. |
| PRIV-02 | Locked chats | Public desktop | Local code hides locked chats in a Locked view; locked chats stay out of normal lists and related exports/views until unlocked. | Code is local privacy UI and adds no encryption beyond the archive. | [settings/files](https://zapfast.rocks/settings-and-files/#settings) · [what it is](https://zapfast.rocks/what-is-zapfast/) | Lock a chat, restart, search, notify, export, and attempt access; verify it remains hidden until the correct local code is entered. |
| PRIV-03 | App lock | Public desktop | Optional password screen lock; configurable lock-after interval; notifications hide content while locked; forgotten password path unlinks the computer. | Password verifier is salted; app lock is not an additional archive-encryption layer. | [app lock](https://zapfast.rocks/settings-and-files/#app-lock) | Enable lock, wait/force lock, click notification, enter wrong password, and verify content stays hidden and recovery warns about unlink/data deletion. |
| PRIV-04 | Background/tray operation | Public desktop | Closing can keep the account linked in tray/menu bar; notifications open the announced chat; unread badge supported where desktop allows. | Linux/Windows tray setting; macOS Dock/menu-bar behavior differs; OS permissions apply. | [product](https://zapfast.rocks/what-is-zapfast/) · [settings/system](https://zapfast.rocks/settings-and-files/#settings) | Close the window with background mode enabled, receive a message, click notification, and verify the existing window/chat is restored. |
| PRIV-05 | Desktop notifications | Public desktop | Notifications can show chat picture/content, use message/mention sounds, limit repeats, and respect muted chats/account-level mute. | OS notification presentation and permission settings still apply; macOS Dock badge in v0.21.3. | [settings/notifications](https://zapfast.rocks/settings-and-files/#settings) · [v0.21.3 release](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Test muted chat, hidden content, mention sound, repeat limit, account mute, and notification click-through. |
| PRIV-06 | Privacy/account controls | Public desktop | Configure read receipts, typing/recording presence, last seen/online/profile/about/groups/calls privacy, and blocked contacts. | These account settings are stored on WhatsApp and require connection for changes. | [settings/privacy](https://zapfast.rocks/settings-and-files/#settings) · [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) | Change each supported setting, disconnect/reconnect, and verify the UI keeps the last confirmed state after a refused request. |
| PRIV-07 | Proxy | Public desktop | Proxy applies to WhatsApp connection, media, profiles, GIF search, sticker imports, link previews, and update checks. | Supports HTTP/SOCKS variants; call media audio/video still uses UDP to WhatsApp relays. | [settings/proxy](https://zapfast.rocks/settings-and-files/#settings) | Configure a controlled proxy and verify documented traffic uses it; verify a call’s signaling/media distinction is not silently misreported. |
| PRIV-08 | Local-only product boundaries | Public desktop | No telemetry, browser engine, hosted backend, other protocol bridges, bot/MCP/API, scheduled/bulk/automatic replies. | Official contribution/product boundaries; this does not mean all operations work without a WhatsApp link. | [PRODUCT.md](https://github.com/crmne/zapfast/blob/main/PRODUCT.md) · [CONTRIBUTING](https://github.com/crmne/zapfast/blob/v0.21.3/CONTRIBUTING.md#before-opening-an-issue) | Confirm there is no automation or external-message API surface; reject parity requirements that depend on bots, scheduled replies, or a hosted ZapFast account. |

## Appearance, accessibility, localization, and updates

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| UI-01 | Themes and wallpaper | Public desktop | Light/dark/system, Messages theme, custom JSON palettes, WhatsApp light/dark wallpaper, doodles, and zoom. | Messages translucency uses native materials where available; custom title bar is Windows/Linux only. | [themes](https://zapfast.rocks/themes/) · [settings/appearance](https://zapfast.rocks/settings-and-files/#settings) | Switch every documented theme, restart, change zoom, and verify wallpaper/theme state persists and remains readable in narrow windows. |
| UI-02 | Keyboard and narrow-window behavior | Public desktop | Keyboard shortcuts for search/chat switching/reply/recording; selectable/copyable message text; layout collapses to chat list or chat in narrow windows. | Command replaces Ctrl on macOS for documented shortcuts. | [README](https://github.com/crmne/zapfast/blob/v0.21.3/README.md#your-chats-on-your-desktop) · [using ZapFast](https://zapfast.rocks/using-zapfast/) | Exercise key navigation and text selection in a narrow viewport; verify composer focus and message order are preserved. |
| UI-03 | Screen reader support | Public desktop | Message list is keyboard/screen-reader navigable; messages expose sender, text, time; status/toast changes are announced. | Release v0.21.0 introduced this area; exact assistive technology support is not a certification claim. | [v0.21.0 release](https://github.com/crmne/zapfast/releases/tag/v0.21.0) · [selecting messages](https://zapfast.rocks/using-zapfast/#selecting-messages) | With a supported screen reader, navigate message list and selection controls; verify labels contain sender/time/summary and status changes are announced. |
| UI-04 | Localization | Public desktop | Interface translations are available for the locales listed in the current README/site docs; Auto follows system language. | Locale lists differ between v0.21.3 tag and current `main` docs; use the stable tag list for release acceptance. | [v0.21.3 README](https://github.com/crmne/zapfast/blob/v0.21.3/README.md) · [settings/language](https://zapfast.rocks/settings-and-files/#settings) · [v0.21.2](https://github.com/crmne/zapfast/releases/tag/v0.21.2) | Verify stable-release locale list and fallback to English; verify message contents/names/logs are not translated unexpectedly. |
| UI-05 | Platform media/device integration | Public desktop | Uses native camera/audio APIs and system player fallback where in-app codec support is absent; Flatpak permissions cover camera/microphone/keyring/notifications and file picker access. | Linux Video4Linux/audio stack, macOS AVFoundation/Core Audio, Windows Media Foundation/WASAPI. | [calls/device notes](https://zapfast.rocks/using-zapfast/#calls) · [download](https://zapfast.rocks/download/#linux) | Verify camera/microphone enumeration and permission handling on each platform; verify Flatpak file access occurs through the system picker. |
| UI-06 | Update checking and verified updates | Public desktop | Can check daily, download in background, verify checksums/signature, keep backup, and restart when user chooses. Package-manager installs update through their manager. | AppImage is replaced by downloading a new file; release artifacts provide checksum/signature files. | [settings/updates](https://zapfast.rocks/settings-and-files/#updates) · [v0.21.3 assets](https://github.com/crmne/zapfast/releases/tag/v0.21.3) | Test update discovery, invalid checksum/signature, deferred restart, rollback path, and package-manager guidance without auto-restarting the app. |

## Explicitly documented limitations / negative parity

| ID | Feature / entitlement | Tier | Behavior | Platform / version notes | Source URL(s) | Tester acceptance criteria |
|---|---|---|---|---|---|---|
| LIM-01 | Create call links and screen sharing | Public desktop — limitation | ZapFast can join a call link received in a message, but does not create call links or provide screen sharing. | Current limitation in the v0.21.3 product docs. | [what it does not do](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) | Verify a received call link can be handled where supported; do not add create-link or screen-share parity based on the desktop call buttons. |
| LIM-02 | Status posts, communities, and channel publishing | Public desktop — limitation | Official product docs list status posts, communities, and publishing to channels as unsupported. | Reading followed channels or receiving a community-related group is not evidence of a community management/publishing workflow. | [what it does not do](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) | Verify these workflows remain absent or clearly unavailable; do not infer support from a received group/channel message. |
| LIM-03 | Interactive forms, payments, shopping, carousel choices | Public desktop — limitation | These actions require WhatsApp Web or the phone; unsupported actions never send guessed text. | Includes forms/payments/shopping flows and carousel choices. | [interactive messages](https://zapfast.rocks/using-zapfast/#interactive-messages) · [limitations](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) | Feed each unsupported interactive fixture; verify explanatory unavailable state and zero outgoing message. |
| LIM-04 | Forward interactive messages | Public desktop — limitation | Interactive messages cannot be forwarded from ZapFast. | Text/media forwarding remains separate. | [interactive messages](https://zapfast.rocks/using-zapfast/#interactive-messages) | Select an interactive message and verify it has no forward action or produces a clear unsupported result. |
| LIM-05 | Automatic download size limit | Public desktop — limitation | Attachments over 64 MiB never auto-download; user click/manual download is required. | Manual download is documented for any size; this is not a hard send-size claim. | [attachments](https://zapfast.rocks/using-zapfast/#attachments) | With automatic downloads enabled, receive >64 MiB and verify it stays pending until clicked. |
| LIM-06 | In-app video codec coverage | Public desktop — limitation | Built-in video player supports H.264 MP4; other formats open in the system player rather than being decoded in-app. | v0.21.1 fixed some H.264 layout variants; it did not broaden the documented non-MP4 in-app coverage. | [videos/photos](https://zapfast.rocks/using-zapfast/#videos-and-photos) · [v0.21.1](https://github.com/crmne/zapfast/releases/tag/v0.21.1) | Test H.264 MP4 and a non-MP4 sample; verify correct player selection and no false “unsupported message” state for the fallback case. |
| LIM-07 | Message automation/API/MCP | Public desktop — explicit boundary | No bots, MCP server, API, CLI/scripting interface that reads or sends messages, scheduled replies, bulk sends, or automatic replies. | Opening a chat via CLI/deep link for manual use is documented and is not message automation. | [AGENTS](https://github.com/crmne/zapfast/blob/main/AGENTS.md) · [CONTRIBUTING](https://github.com/crmne/zapfast/blob/v0.21.3/CONTRIBUTING.md#before-opening-an-issue) | Verify no supported message-automation surface exists; do not misclassify opening a chat by link as automation or a Plus feature. |
| LIM-08 | Delete-for-me sync to phone | Public desktop — stable limitation | In v0.21.3, individual **Delete for me** removes only this computer's copy and does not sync to/from the phone. Device-synced individual deletion is described as a development-build change, not stable parity. | Whole-chat Clear/Delete behavior is separately documented as synced; do not conflate the two. | [what is ZapFast / limitations](https://zapfast.rocks/what-is-zapfast/#what-it-does-not-do-yet) · [writing](https://zapfast.rocks/using-zapfast/#writing) | On v0.21.3, delete an individual message for me and verify only the local copy disappears; do not expect individual deletion sync from phone or peer devices. |

## Development-labeled inventory — excluded from shipped v0.21.3 counts

The current official guide explicitly marks these as **Development builds**.
Earlier release notes mention related features, creating a source conflict.
For this requested matrix, these four items are **unreleased/unverified for
v0.21.3**, not counted as shipped capabilities. They have no verified Plus gate.

| ID | Feature | Tier / release classification | Documented behavior | Official source URL | WhatsRust reality / tester acceptance |
|---|---|---|---|---|---|
| DEV-01 | Starred messages | Public development; v0.21.3 shipped status unverified | Star/unstar, phone sync, and Starred rail view; hides locked-chat entries. | [Starred messages](https://zapfast.rocks/using-zapfast/#starred-messages) | Missing in WhatsRust; keep outside stable acceptance until exact release evidence resolves the conflict. If later targeted, test phone sync, navigation, and locked-chat exclusion. |
| DEV-02 | Pinned messages | Public development; v0.21.3 shipped status unverified | Message pins for everyone, seven-day duration, maximum three, header cycling. | [Pinned messages](https://zapfast.rocks/using-zapfast/#pinned-messages) | Missing in WhatsRust; distinguish from chat pinning. Once targeted, test expiry, three-pin cap and deletion cleanup. |
| DEV-03 | Enhanced reaction roster UI | Public development; v0.21.3 shipped status unverified | Compact three-emoji badge, total count and a grouped participant roster. Ordinary reaction add/remove remains in MSG-03. | [Writing](https://zapfast.rocks/using-zapfast/#writing) | Missing in WhatsRust; its received reaction text summary is not a reaction roster. Once targeted, verify grouping/count and self-reaction removal. |
| DEV-04 | Clickable delivery/read info | Public development; v0.21.3 shipped status unverified | Click message time/ticks to inspect delivery/read details. | [Writing](https://zapfast.rocks/using-zapfast/#writing) | Missing in WhatsRust; coarse receipt state labels are not a timestamp/participant info view. Once targeted, verify actual server receipts and privacy handling. |

## Source register and unresolved claims

### Primary sources used

1. [ZapFast home](https://zapfast.rocks/) — public product positioning and current stable banner.
2. [What is ZapFast?](https://zapfast.rocks/what-is-zapfast/) — capabilities, limitations, account-safety/product boundary context.
3. [Using ZapFast](https://zapfast.rocks/using-zapfast/) — message, media, sticker, location, interactive-message, poll, voice, and call behavior.
4. [Settings & Files](https://zapfast.rocks/settings-and-files/) — settings, paths, encryption, app lock, updates, and exports.
5. [Download](https://zapfast.rocks/download/) — platform packages and v0.21.3 artifact requirements.
6. [Repository README at v0.21.3](https://github.com/crmne/zapfast/blob/v0.21.3/README.md) and [MIT license](https://github.com/crmne/zapfast/blob/v0.21.3/LICENSE).
7. [v0.21.3 release](https://github.com/crmne/zapfast/releases/tag/v0.21.3), plus [v0.21.0](https://github.com/crmne/zapfast/releases/tag/v0.21.0), [v0.20.0](https://github.com/crmne/zapfast/releases/tag/v0.20.0), and [v0.21.2](https://github.com/crmne/zapfast/releases/tag/v0.21.2) for shipped-feature history.
8. Repository [PRODUCT.md](https://github.com/crmne/zapfast/blob/main/PRODUCT.md), [AGENTS.md](https://github.com/crmne/zapfast/blob/main/AGENTS.md), and [CONTRIBUTING.md](https://github.com/crmne/zapfast/blob/v0.21.3/CONTRIBUTING.md) for explicit product boundaries.

## WhatsRust implementation reality (local read-only source audit)

This section records the **current local project source/package**, not ZapFast
behavior. Source was inspected read-only on 2026-11-30; no app was launched and
no build/test command was run for this audit. The repository is `whatsrust-native`
0.1.0, Rust 2024, and pins `whatsapp-rust` revision
`719f29498124acaede51c555c8f1c7a1c423fb3d` with SQLite/Tokio/native transport
features and **without `voip`** ([Cargo.toml](../Cargo.toml#L21)).
The packaged artifact is Windows x64 only. Release evidence confirms QR-ready
launch and same-profile restart, but **no account was paired**, so authenticated
send/receive/media behavior remains unverified in a live account ([release
proof](../artifacts/release-20261129/RELEASE-PROOF.md#L1-L4)).

### Current implementation map

Status definitions: **Present** = source supports the core behavior described;
**Partial** = a smaller/basic implementation exists but misses material
ZapFast behaviors; **Missing** = no implementation found in the local source;
**Unverified** = evidence is insufficient to claim parity either way. These are
implementation classifications, not Plus entitlements.

| ZapFast IDs | WhatsRust status | Exact current evidence / gap |
|---|---|---|
| CORE-01 | Partial | QR pairing and persisted protocol session are wired; phone-number pairing-code UI is not. UI only renders the QR flow. [protocol](../src/protocol.rs#L72-L100) · [pairing UI](../src/main.rs#L336-L352) |
| CORE-02 | Missing | One `%APPDATA%\\WhatsRust\\default` profile, one session store, and one conversation DB; no account collection/switcher. [launch/profile](../src/main.rs#L820-L881) |
| CORE-03 | Missing | No Linux package/build target evidence in the local delivered product; accepted distribution is Windows x64. [release proof](../artifacts/release-20261129/RELEASE-PROOF.md#L5-L14) |
| CORE-04 | Missing | No macOS package/build target evidence in the local delivered product. [release proof](../artifacts/release-20261129/RELEASE-PROOF.md#L5-L14) |
| CORE-05 | Partial | Portable Windows x64 executable/ZIP exists; not the ZapFast cross-architecture installer matrix. [release proof](../artifacts/release-20261129/RELEASE-PROOF.md#L5-L14) |
| CORE-06 | Unverified | Local Windows unlinked-QR memory sampling exists, but is not a matched ZapFast workload/metric comparison; no superiority claim is supported. [release proof](../artifacts/release-20261129/RELEASE-PROOF.md#L46-L65) |
| CORE-07, PRIV-08 | Present | Native egui desktop directly uses WhatsApp protocol; manifest includes no browser engine/service dependency or other messaging protocol/API surface. This is a source-level architecture check, not a network capture. [manifest](../Cargo.toml#L8-L22) · [protocol](../src/protocol.rs#L56-L70) |
| MSG-01 | Partial | Plain multiline text and Ctrl+Enter send exist; WhatsApp markup/selection formatting, mentions, configurable Enter behavior, and emoji/GIF/sticker picker do not. [composer](../src/main.rs#L520-L549) |
| MSG-02 | Partial | Per-chat text/file drafts are held in process memory and restored on switching; disconnected sends preserve draft, but protocol reconnect is user-triggered and drafts are not durable across restart. [draft handling](../src/main.rs#L154-L184) · [disconnect/send](../src/main.rs#L354-L386) · [reconnect](../src/main.rs#L721-L735) |
| MSG-03 | Partial | Text send, server ACK, and delivered/read/played receipt state are persisted; reply/edit/react/forward/delete actions and their UI are absent. [send](../src/main.rs#L354-L444) · [protocol commands](../src/protocol.rs#L19-L31) · [receipts](../src/protocol.rs#L278-L287) |
| MSG-04 | Missing | No multi-message selection, copy/export formatting, batch forward, or batch delete UI/action. [chat UI](../src/main.rs#L552-L648) |
| MSG-05 | Missing | Conversation list is recent JIDs derived from stored messages; no contact directory, chat/message search, or New chat result picker. [chat list](../src/history.rs#L261-L272) · [UI](../src/main.rs#L478-L518) |
| MSG-06 | Partial | Direct number/JID entry (including group JID syntax) can open a conversation; contact lookup, group creation, contact saving, and group management are absent. [recipient normalization](../src/lib.rs#L9-L57) · [open conversation](../src/main.rs#L478-L518) |
| MSG-07 | Missing | No mention parsing, member roster, or @all send path. [protocol event handling](../src/protocol.rs#L86-L142) |
| MSG-08 | Missing | No preview fetch/card/security setting workflow. [protocol send path](../src/protocol.rs#L194-L208) |
| MSG-09 | Missing | Incoming content is reduced to text/caption or basic contact/location/reaction summaries; no interactive templates/buttons/lists/carousels actions. [message projection](../src/transfers.rs#L13-L50) |
| MSG-10 | Missing | No poll creation, voting, history, or results view. [supported protocol commands](../src/protocol.rs#L19-L31) |
| MSG-11 | Partial | A received location becomes a plain textual summary; no location sender, map preview, or coordinate parser. [preview projection](../src/transfers.rs#L13-L50) |
| MSG-12 | Missing | No pin/favorite/archive/mute/unread/chat-clear/delete controls or group metadata/admin actions. [chat UI](../src/main.rs#L478-L518) |
| MED-01 | Partial | One file path or one dropped file can accompany a caption; no multi-file staging/review, file picker, paste attachment, or multiple-item send UI. [composer](../src/main.rs#L520-L549) · [submit](../src/main.rs#L354-L444) |
| MED-02 | Missing | No image crop/rotate/view-once/photo review workflow. [composer](../src/main.rs#L520-L549) |
| MED-03 | Missing | No album grouping, batch download, or save-all action. [media descriptor](../src/transfers.rs#L52-L119) |
| MED-04 | Missing | Media is displayed as a label and local path; no in-app photo/video viewer, player, navigation, zoom, or system-player fallback. [message rendering](../src/main.rs#L552-L648) |
| MED-05 | Partial | Generic file upload/download recognizes audio MIME categories; voice recording, waveform/player, playback controls, speed, and cross-chat playback are absent. [file type mapping](../src/transfers.rs#L134-L151) · [composer](../src/main.rs#L520-L549) |
| MED-06 | Partial | Received sticker metadata can be identified/downloaded as an attachment; no sticker picker, GIF search, favorite/import/custom pack, or sticker creation UI. [descriptor](../src/transfers.rs#L52-L119) |
| MED-07 | Partial | Manual download is offered; both upload and download enforce a hard 64 MiB ceiling. No automatic-download preferences or 64 MiB+ manual transfer. [transfer limits](../src/transfers.rs#L121-L132) · [download](../src/transfers.rs#L299-L359) |
| MED-08 | Partial | Fixed profile-local `downloads` folder and collision-resistant unique names; no configurable folder, storage accounting, cache controls, or account/chat folder layout. [download destination](../src/transfers.rs#L323-L359) |
| MED-09 | Missing | No chat export or ZIP/export cancellation workflow. [history API](../src/history.rs#L119-L273) |
| CALL-01–CALL-04 | Missing | `voip` is not enabled in Cargo features. There is no call event handling, microphone/camera capture, call page, or call history. SDK call APIs alone do not count as app support. [manifest](../Cargo.toml#L21) · [event subscriptions](../src/protocol.rs#L86-L142) |
| PRIV-01 | Partial | Message history persists in SQLite, but the app's `conversations.db` has no SQLCipher/keyring encryption. Session is stored separately through the SDK's SQLite store. [history open/schema](../src/history.rs#L9-L17) · [protocol session](../src/protocol.rs#L72-L77) |
| PRIV-02–PRIV-05 | Missing | No locked-chat code, app lock, tray/background resident mode, or notification pipeline. [app UI/lifecycle](../src/main.rs#L673-L793) |
| PRIV-06 | Partial | Delivery/read/played receipts update message status; no read-receipt/privacy controls, blocked-contact list, or account privacy editor. [receipt mapping](../src/protocol.rs#L278-L287) · [settings absent from UI](../src/main.rs#L713-L781) |
| PRIV-07 | Missing | No app-level proxy setting or proxy UI is present in the inspected manifest/launch settings. Whether inherited environment proxy settings affect all pinned SDK traffic is **unverified**. [manifest](../Cargo.toml#L8-L22) · [launch options](../src/main.rs#L814-L853) |
| UI-01 | Missing | No theme palette, wallpaper, zoom, or language settings UI. [main UI](../src/main.rs#L713-L781) |
| UI-02 | Partial | Basic resizable side panel and Ctrl+Enter exist; no shortcut system, message selection/navigation, narrow-window adaptation, or configured zoom behavior. [composer](../src/main.rs#L520-L549) · [layout](../src/main.rs#L713-L781) |
| UI-03 | Missing | No explicit message-list screen-reader semantics or accessibility acceptance evidence in the inspected UI. [chat rendering](../src/main.rs#L552-L648) |
| UI-04 | Missing | UI strings are English literals; no localization catalog/locale selector is present. [main UI](../src/main.rs#L713-L781) |
| UI-05 | Partial | Current packaged/runtime evidence is Windows x64 only; ZapFast's cross-platform call device stack is absent. [release proof](../artifacts/release-20261129/RELEASE-PROOF.md#L5-L14) · [call event gap](../src/protocol.rs#L86-L142) |
| UI-06 | Missing | No in-app update check, verified updater, or package-manager update integration. [manifest](../Cargo.toml#L8-L22) · [launch options](../src/main.rs#L814-L853) |

### SDK capability is not implemented application behavior

The following pinned-SDK facts were supplied by the parallel implementation
audit. They indicate possible integration points, not tested WhatsRust user
workflows. Source locations refer to the official `oxidezap/whatsapp-rust`
revision pinned by WhatsRust; they are implementation evidence, not ZapFast
product/Plus sources.

| Area | Pinned SDK capability / source location | Current WhatsRust integration |
|---|---|---|
| Groups | `src/features/groups.rs`: create, add/remove, promote/demote, invite/join/leave | None of these workflows is exposed; existing `@g.us` recipient routing only. |
| Chat actions | `src/features/chat_actions.rs`: archive/pin/mute/star/delete; label and quick-reply APIs also exist | No corresponding app protocol commands or UI. |
| Edits and message actions | `src/features/message_edit.rs` received-edit decryption requires target-store/message-secret lookup; `src/send/actions.rs` has reactions/revoke/pin, and `Client` has edit/forward support | No edit/action workflow or target-message store integration is implemented. Protocol/library availability does not establish UI or history parity. |
| Status, communities, newsletters | `src/features/status.rs`, `community.rs`, `newsletter.rs` provide APIs | WhatsRust does not use these publishing/management APIs. They are not ZapFast parity targets where LIM-02 says unsupported. |
| Calls | SDK Cargo feature `voip` and native call integration exist | App does not enable `voip`, supply media I/O, or provide audio/camera/call UI. |

Local SDK checkout inspected by the parallel audit:
`C:/Users/ZK Tech/.cargo/git/checkouts/whatsapp-rust-6e26428647c827f3/719f294`.
Application-side absence is independently grounded in its three command types
([protocol.rs](../src/protocol.rs#L19)) and its current
[UI](../src/main.rs#L478). No SDK capability has been counted as a present
WhatsRust capability.

### Exact current WhatsRust gaps

1. **Core/platform:** only one WhatsApp account/profile; QR-only linking; Windows x64-only packaged product; no contact roster, display names, search, group creation/administration, or cross-platform package support.
2. **Conversation behavior:** plain text only (no WhatsApp formatting, reply/edit/reaction/forward/delete, mentions, polls, interactive messages, chat actions, or location sending); current delivery states cover queued/sent/failed/unconfirmed and coarse delivery/read receipts only.
3. **History/privacy:** `conversations.db` is ordinary SQLite rather than the encrypted SQLCipher+OS-keyring archive; no app lock or locked chats. History retains the newest 10,000 completed messages with queued rows protected during pruning, while the live window caps at 1,200 messages, 8 KiB per body, and 2 MiB total text. No full first-link history import, on-demand older-history fetch, export, or durable drafts. [documented bounds](../README.md#L27) · [history pruning](../src/history.rs#L119) · [timeline bounds](../src/timeline.rs#L148)
4. **Media:** one local file at a time, fixed 64 MiB max in both directions, limited extension-to-MIME classification; no multi-attachment review, inline rendering/player, photo editing/view-once, album handling, voice recording/playback, sticker/GIF UX, or configurable download/storage management.
5. **Desktop affordances:** no notifications, tray/background resident mode, themes/wallpapers, localization, app updater, keyboard/accessibility system, or settings/privacy UI. Basic Ctrl+Enter and drag-drop are present.
6. **Calls:** no voice/video/group call workflow or call history. `voip` is disabled in the manifest; the current app does not provide call event handling or camera/audio I/O. Native transport feature selection alone does not enable calls.
7. **Still unverified:** live paired-account acceptance for authenticated message/media round trips; proxy support through inherited environment configuration; equivalent Windows ZapFast-vs-WhatsRust performance measurement. The shipped runtime proof expressly records no paired account and makes no performance superiority claim.

### Recommended implementation phase order

This is an implementation sequence for WhatsRust, **not** a claim about ZapFast
Plus or a pre-existing committed roadmap.

| Phase | Scope / matrix IDs | Exit criteria before proceeding |
|---|---|---|
| 1 — Freeze target and secure account/history foundation | ENT-01–ENT-04, CORE-02–CORE-07, PRIV-01–PRIV-03, PRIV-08, all Plus row | Target ZapFast v0.21.3 stable; document Windows x64 scope and mark unsupported OS packages separately; keep Plus ungated/unverified. Design account-scoped state and schema migration; add encrypted archive/key storage before expanding retained chat data; define paired-account acceptance; prove clean restart, single-profile/multi-account isolation, lock/unlock, and recoverable failure semantics. |
| 2 — Conversations and text parity | CORE-01, MSG-01–MSG-08, MSG-12, PRIV-06, UI-02 | Add phone-number pairing where supported; contact/group metadata and useful chat list/search; durable drafts; formatting, replies/edits/reactions/forwards/deletes, mentions and chat/group state; verify server refusals and account/chat scoping. |
| 3 — Media, history, and local data workflows | MSG-09–MSG-11, MED-01–MED-09 | Multi-file review and size policy; media rendering/player; voice/sticker/GIF, polls/interactive actions, locations; on-demand history, export, storage/download configuration; test cancellation, expiry, and privacy/error states. |
| 4 — Calls | CALL-01–CALL-04, UI-05 | Add and validate audio device lifecycle, 1:1 voice/video, then group calls/call history; include platform-specific permissions and alpha/experimental disclosure; gate release on real-device tests. |
| 5 — Platform and release polish | CORE-03–CORE-06, PRIV-04–PRIV-07, UI-01, UI-03–UI-06 | Add notifications/tray/background, themes/locales/accessibility, updater/proxy settings and platform packaging; run matched comparable performance measurements only after workload/platform alignment. |

## Unverified / version-drift notes

- **ZapFast Plus:** unverified and not present in the allowed authoritative
  sources reviewed: official sitemap, zapfast.rocks product/docs, current and
  v0.21.3 repository README/docs trees, or release notes. Pricing, subscription,
  Plus account/login, feature gating, and Plus-only limits are all unknown.
  No third-party/fork references were used.
- **Current `main` versus v0.21.3:** the release page reports 66 commits on
  `main` after v0.21.3. The generated site docs include “Development builds”
  passages and can therefore be ahead of the stable binary. Release notes are
  used as the shipped-feature authority where they conflict with development
  wording.
- **Docs/release conflict:** DEV-01–04 (starred messages, pinned messages,
  enhanced reaction roster, clickable delivery/read info) remain explicitly
  development-labeled in the current guide and are excluded from shipped
  v0.21.3 counts in this inventory. Ordinary reaction add/remove is released.
- **Calls maturity:** one-to-one video remains alpha; group calls are
  experimental, with brief video stalls every few seconds acknowledged in
  v0.21.3 notes. These are available-with-limitations, not mature reliability
  guarantees. Status posts, communities, and channel publishing are unsupported.
- **Pricing language:** “free” is not asserted as a price; the sources show a
  public MIT repository and downloadable desktop artifacts, but no official
  Free/Plus commercial matrix.

### Counts and coverage

- **ZapFast product matrix:** 48 public feature/product rows (ENT-01–02,
  CORE-01–07, MSG-01–12, MED-01–09, CALL-01–04, PRIV-01–08, UI-01–06), 8
  explicitly documented limitation/boundary rows (LIM-01–08), and one release
  baseline row (ENT-04) = **57 verified public-source rows**.
- **Plus:** 1 separate entitlement row (ENT-03) = **unverified; excluded from
  verified product/tier counts**. No Plus-only feature is counted.
- **Development:** 4 separate rows (DEV-01–04), excluded from the 57 verified
  public-source rows and from shipped feature counts. Total inventory rows:
  **62 = 57 public-source + 1 unverified Plus + 4 development-labeled**.
- **WhatsRust implementation map:** 46 scoped product capability IDs across
  CORE/MSG/MED/CALL/PRIV/UI: **2 present, 16 partial, 27 missing, 1
  unverified**. These statuses do not count the ZapFast limitations, public
  product identity/license rows, release-baseline row, or Plus row.
- **Blocked / major-subsystem items:** 4 current app gaps (CALL-01–CALL-04)
  require adding and integrating the SDK's `voip` feature, audio/video device
  I/O, call lifecycle, and native permissions; they are major subsystem work,
  not proven impossible. The ZapFast product itself documents 8 limitation
  rows (LIM-01–08), which are not parity gaps against shipped ZapFast behavior.
  **0** local features are classified as absolutely infeasible by this audit;
  Plus-only requirements remain unverified rather than blocked.
- **Phase plan:** 5 sequential implementation phases (target/secure foundation,
  conversations/text, media/history, calls, platform/release polish).
