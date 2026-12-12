# Business account history ingestion

The 2026-11-30 paired account received history. Its flushed support log records:

```
1796057234 INFO Successfully processed HistorySync (message A5C0A29272C7333144F3677BFA43EB1C); 43 conversations
1796057241 INFO Successfully processed HistorySync (message A5F29516B74653A8CA2470A1DF420D50); 34 conversations
1796057243 INFO Successfully processed HistorySync (message A5EB36C5B311999994B39FAB07403B06); 60 conversations
```

These are counts per chunk, with overlapping chats possible; they do not prove
137 distinct chats. The application subscribed only to live-message ingestion.
It neither registered the separate history capture hook nor consumed
`Event::HistorySync`. The only conversation inventory was `messages GROUP BY
chat`, making metadata-only chats invisible. Self-sent protocol carriers were
rendered with a generic fallback preview.

The pinned SDK (`719f29498124acaede51c555c8f1c7a1c423fb3d`) advertises initial
inline history, group history, and business-hosted history in
`wacore/src/store/device.rs::default_history_sync_config`. Its browser-style
default has `require_full_sync=false`; this is not a request to skip initial
history. `src/history_sync.rs::process_history_sync_task_inner` processes the
delivered chunks. `src/types/durability_hook.rs` explicitly says live-message
durability does not install history capture.

Implementation stays within the existing history, durability, protocol, and
presentation modules. Retain notification/chunk bytes before acknowledgment,
stream conversations off the async/UI thread, checkpoint bounded projections,
and keep the complete chunk until its import commits. Repeated imports use the
existing full message identity and PN/LID canonicalization. Conversation metadata
drives the inventory independently of message retention. Sync status represents
only received/committed history, never assumed success from a connection event.

The old build acknowledged the initial chunks without retaining their contents.
Its copied protocol database contains zero pending inbound records. The pinned
public SDK provides per-chat history fetch with a known anchor, but no public
full conversation-list resend. Waiting cannot recover discarded chunks.

Recovery instruction: **Unlink WhatsRust in WhatsApp → Linked devices, then pair
again on this build to import your history.** A live recovery is not proven by
the synthetic fixture or by the old build's log.

Validation must include repeat pairing/import over existing self-chat data,
duplicate and mixed history chunks, crash/close resume, metadata-only chats,
archived/unread/group/LID identity, business templates, complete Rust checks, a
packaged GUI screenshot and graceful shutdown, plus real process-tree memory
measurement during a large synthetic import and after idle.
