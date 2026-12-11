# ADR-003: Event model

- Status: Accepted by the maintainer on 2026-12-11
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-OB-1, FR-OB-2, FR-OB-6, FR-RN-4, FR-AC-3, FR-LC-1, NFR-2, NFR-7, FR-DP-2, ADR-017, ADR-019

## Context

[Vision principle 4](../vision.md#principles) makes the event log the record. Status views, the task graph, the mobile/web client, and audit all read it. Events come from four kinds of source: the person, Grapple itself, Workcell's audit records, and harnesses, whose reports Grapple can't verify. Both modes use the same model (FR-DP-2), and a log has to move from local mode to a server (ADR-019).

## Decision

- **One append-only log per control plane.** Events are never changed or deleted, so a correction is a new event.
- **Envelope.** Every event carries:
  - `seq`, a sequence number the control plane assigns at append, giving one total order.
  - `id`, a random ID.
  - `time`, from the control plane's clock, plus `observed_at` when a runner or harness saw it first.
  - `tenant`, `workspace`, `goal`, `node`, and `run` IDs, where they apply (FR-TN-1).
  - `actor`: a person (with the user ID from peer credentials or OIDC), a node, a runner, or Grapple.
  - `source`: `grapple`, `workcell-audit`, or `harness-reported` (FR-OB-1).
  - `type`, e.g. `node.spawned` or `gate.decided`, and `schema`, the version of that type's payload.
  - `data`, the payload.
- **Durability.** The control plane acknowledges a command only after the events it produced are on disk (NFR-2).
- **Views are projections.** The task graph, `grapple status`, usage rollups, and the client's views are built from the log and can be rebuilt from it at any time. A test rebuilds each view and compares it with the live one (FR-OB-6).
- **No secrets in the log.** Credentials, node tokens, and Signal reply codes are stored only as hashes. Agent text is stored as the harness wrote it and marked untrusted. Gate channels sanitize it for display (FR-GC-5).
- **Large payloads.** A harness's raw output stream goes to a per-run file beside the log. Events carry the parsed form plus the file's digest.
- **Schema changes.** Each event type has a payload version. Readers handle every version ever written, and nothing rewrites old events (NFR-7). A projection that changes rebuilds from the log.
- **Storage.** The log lives in the control plane's store, which ADR-017 picks. The export format is JSON Lines in `seq` order (ADR-019).

## Alternatives considered

- **State tables as the record, with an audit log beside them.** This lost because two sources of truth drift apart, and principle 4 asks for one.
- **A separate log per node, with no total order.** This lost because kill, expiry, spawn admission, and resume have to be ordered against each other (ADR-017 question 6).
- **OpenTelemetry as the record.** This lost because tracing pipelines sample and drop data and don't acknowledge writes durably. OpenTelemetry is an export (FR-OB-4).
- **A workflow engine's history as the record.** If ADR-017 picks Temporal, its history records workflow steps, but not Grapple's audit events in Grapple's own schema. Grapple keeps its own log either way.

## Consequences

- Every feature that changes state writes events first and reads state from projections.
- Rebuilding views has to stay fast as logs grow. Phase 3 measures this, and snapshots of projections can come later without changing the model.
- Moving a log between modes needs no conversion.
- Harness-reported usage and tool calls are always marked as such, so no view shows them as verified.

## Open questions

- How long logs and raw output files are kept, decided before Phase 5.
- Partitioning the log by tenant, decided with multi-tenancy (Later).
