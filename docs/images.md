# Inline images

## Root cause of the reported defect

The released package rendered an image message as textual attachment metadata
only (`photo.jpg · 277241 bytes · Save attachment`). There was no inline decode
or texture path for `Attachment.kind == "image"`, and no automatic request for a
visible row without a local file.

## SDK media path (whatsapp-rust rev 719f294)

The pinned revision has the authenticated download-and-decrypt path, including
for image messages received through history sync. There is no separate
"history download" API; history sync preserves the complete `wa::Message` and
the normal `ImageMessage` `Downloadable` implementation is used.

| Evidence | Location |
|---|---|
| `Client::download_to_writer(&dyn Downloadable, writer, DownloadLimits)` | `src/download.rs:1266` |
| `Client::download(&dyn Downloadable, DownloadLimits)` (buffered variant) | `src/download.rs:1099` |
| `DownloadParams::encrypted(direct_path, media_key, file_sha256, file_enc_sha256, file_length, media_type)` | `src/download.rs:57` |
| `impl Downloadable for wa::message::ImageMessage` (`MediaType::Image`, static URL support) | `wacore/src/download.rs:292` |
| History message field is decoded with the full nested `wa::Message` | `wacore/src/history_sync.rs:1529` (`tags::web_message_info::MESSAGE`) |
| History stream decodes `wa::Conversation`, including `messages` | `wacore/src/history_sync.rs:689` |
| This app stores the image CDN fields from the message | `src/transfers.rs:167` (`descriptor`) |
| This app calls the SDK decrypt path | `src/transfers.rs:418` (`client.download_to_writer`) |

The download writer is a truncatable file sink and the SDK verifies the
encrypted and plaintext digests before success. The app additionally enforces
its own cumulative byte limit while writing.

## Queue and durability

- Visible-row requests only. `ImageRequests::should_request` is consulted from
  the draw pass after the clip check; the transcript never walks the durable
  history to start downloads.
- One bounded download worker per connection (concurrency 1). The protocol
  loop continues to handle sends, receipts and edits while an image downloads.
- One retry, 750 ms backoff, wrapped in a 120 s deadline.
- The decrypted file is written under the account's existing `downloads`
  folder and the absolute path is committed to the message row. A restart and
  a switch back to the chat reuse that file.
- A connection change aborts in-flight work and releases those reservations;
  permanent failures remain visible until the user retries.
- First-link history import only stores metadata; it starts no media download.

## Rendering and bounds

- Inline decode uses `image` 0.25.10 with JPEG and PNG only, a 16,384 px source
  limit and a 256 MiB decoder allocation limit.
- The long side is bounded to 512 px before upload.
- `ThumbnailCache` is an LRU bounded to 16 MiB of decoded RGBA and 24 entries.
  It is pruned after every frame to the set of rows whose image was visible.
- The full view is a separate 2048 px decode created only on click and dropped
  when its window closes.
- Distinct states: `Loading image…`, the decoded picture, `Image download
  failed` with a short reason, `Image could not be displayed` for a bad local
  file, and `No local copy`. `Save attachment` remains available.
- The caption is painted first in the same bubble, then the image, then the
  attachment name/size and receipt metadata.

## Tests

`cargo test --locked --all-targets --all-features -j 1` covers:

- LRU eviction under pressure and the byte bound.
- Textures dropped when a row scrolls out.
- Decode failure reported without a texture.
- One request per missing file until the user retries.
- A large 200-image conversation requesting fewer than 20 visible rows.
- Group-chat image identity separate from a direct chat with the same ID.
- A local group image decoding inline with no download.
- Caption and image in the same painted message.
- Retry exactly once after backoff; a second failure is returned.
- A lost connection releasing in-flight reservations.

## Verification boundary

No live account was available in this session. The authenticated CDN leg
(`Client::download_to_writer` against WhatsApp's hosts) is therefore implemented
and statically verified but not exercised end to end. A live account must confirm
that a real history-sync image carries a non-empty `media_key`, both 32-byte
hashes and a `direct_path`; if any of those are absent in a real payload, the
download correctly reports the metadata as incomplete instead of showing a
picture.
