# ADR-015: Phone gate channel

- Status: Accepted. The maintainer made this decision before the ADR was written, and this file records it.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-GC-1, FR-GC-3 to FR-GC-5, FR-GT-7, FR-CLI-3, SR-8, NFR-3, withdrawn FR-GC-2

## Context

Local mode needs a way to reach the person away from the desk: run notices, stop commands, and low-risk approvals. It has no server and no public address (FR-DP-1). A phone channel is also an attack surface. A forged or replayed reply could approve a grant or stop the wrong run, and an agent with host access could try to answer for the person.

## Decision

- **The channel.** Signal through signal-cli, on its own phone number with a registration lock, running under the daemon's macOS user (ADR-004). It carries notices and stop commands, and low-risk approvals once gates exist.
- **What counts as a reply.** Grapple accepts a decision or command only as a quote-reply to its own message, carrying that message's single-use code. The reply must come from the approver's primary device, under the identity key pinned at setup.
- **Re-pinning.** After the key changes, the channel accepts nothing until the person reruns setup on the host with administrator authentication.
- **High-risk grants.** In local mode only the host CLI approves them, with a signature from a Secure Enclave key that needs Touch ID for each use (FR-CLI-3). Signal shows a high-risk gate but can't approve it.

## Alternatives considered

- **Telegram bot.** This was the first plan (FR-GC-2, now withdrawn). It lost to Signal, because Telegram bot chats aren't end-to-end encrypted and Telegram's servers see every message.
- **One-way push services such as ntfy or Pushover.** They lost because they can't carry replies without a custom app.
- **A passkey web page over Tailscale.** It lost because it needs a web server and an always-on address. The server-mode client in Phase 5 provides it (FR-MB-5).
- **Vendor phone control only.** Remote Control covers Claude Code alone, and Codex's needs the ChatGPT desktop app as host. Neither covers both harnesses, and Grapple can't record either.

## Consequences

- **signal-cli is an unofficial client.** Signal's terms bar automated messaging and creating accounts by automated means. The plan keeps to one bot messaging one person, with the number registered by hand, and pins signal-cli.
- **Linked devices can't decide.** Signal Desktop and other linked devices can read messages but can't approve or stop anything. Grapple checks the sending device that signal-cli reports for each message.
- **Single-use codes.** Grapple records each code before sending the message, so a late or repeated reply is rejected (FR-GC-3).
- **Agent text.** Text an agent wrote is shown apart from Grapple's own, with control and bidirectional characters removed (FR-GC-5).
- **Fallback.** The host CLI keeps working when Signal doesn't.
- **Latency.** Phase 3 sets NFR-3's latency target from measurement.

## Open questions

None.
