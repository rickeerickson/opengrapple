# ADR-013: Runtime interface

- Status: Accepted by the maintainer on 2026-12-11. Wording updated for Workcell v2 by ADR-022 on 2026-12-14.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-HA-1 to FR-HA-7, FR-EX-3, FR-AC-2, FR-LC-6, FR-OB-1, ADR-003, ADR-005, ADR-017, [vision adapter capabilities](../vision.md#adapter-capabilities)

## Context

Grapple runs harnesses it didn't write. Phase 3 has two, Claude Code and Codex, both driven through their CLIs inside Workcell. Later, direct-API adapters run models through provider APIs (FR-HA-4), and a generic adapter runs any CLI agent (FR-HA-6). Harnesses differ in what they report: per-turn usage, session resume, and a per-tool-call hook. Grapple must use only what an adapter declares (FR-HA-1). The sandbox checks in FR-RN-5 belong in one place, not in each adapter.

## Decision

The runner owns the sandbox, and adapters work through it. In Go, roughly:

```go
type Adapter interface {
    Name() string
    Capabilities() Capabilities
    Start(ctx context.Context, spec StartSpec, sb sandbox.Sandbox) (Session, error)
}

type Capabilities struct {
    TurnEnd       bool // reports when a turn ends
    TurnUsage     bool // reports usage per turn
    SessionResume bool // can resume its own session in a new sandbox
    ToolCallHook  bool // Grapple can decide each tool call
}

type StartSpec struct {
    Node    NodeRef
    Account AccountRef  // names the login or key; never carries the secret
    Prompt  string      // the task, or the handoff when a node resumes (ADR-017)
    Resume  *SessionRef // set only when SessionResume is declared
}

type Session interface {
    Events() <-chan Event            // parsed harness events, source harness-reported
    Stop(ctx context.Context) error  // stop the harness and every process in its sandbox
    Done() <-chan Result             // exit status, session reference, whether a turn end was seen
}
```

- **The sandbox runs the harness.** A CLI adapter builds the command line, environment, and staged files, asks the sandbox to run them, and parses the output. A direct-API adapter runs its model loop in the runner and uses the sandbox only to run tools.
- **Turn ends are explicit.** An adapter reports a turn end only when the harness reports one. A run that exits without one leaves its node `interrupted`, unless the node had already recorded a wait. That node stays `waiting`, including when Grapple stopped a harness that kept working after `wait` (FR-LC-6, FR-GR-10).
- **Usage limits are typed.** An adapter that sees a usage or rate-limit error reports it as a typed event with the reset time when the harness gives one, so the scheduler can hold the account (FR-AC-2).
- **Capabilities gate features.** Grapple admits a spawn or a wait only from a node whose adapter declares `TurnEnd`, because a resume starts from a recorded turn end and a handoff (ADR-017). It uses native resume only where an adapter declares `SessionResume`. It builds budgets only from adapters that declare `TurnUsage`, and decision hooks only where an adapter declares `ToolCallHook`.
- **Adapters.** Phase 3 builds a fake adapter (FR-HA-2), a Claude Code adapter that parses `stream-json` output (FR-HA-3), and a Codex adapter that parses `codex exec --json` output (FR-HA-5). Under Workcell, neither adapter declares a tool-call hook in Phase 3 (ADR-021). Neither declares session resume until native resume works on Workcell v2 (ADR-022).

## Alternatives considered

- **Adapters own the sandbox.** Each adapter would launch Workcell itself. This lost because the launch checks in FR-RN-5 and the stop guarantees in FR-CLI-4 would then live in every adapter.
- **Separate interfaces for CLI and direct-API adapters.** This lost because FR-HA-1 asks for one interface, and the scheduler shouldn't care how a model runs.
- **Optional capabilities found by Go type assertion.** This lost narrowly. A capabilities struct is explicit, can be logged with each run, and can be checked in tests.

## Consequences

- Adapter tests replay recorded harness output, so `go test` needs no real model calls (NFR-6).
- A new harness needs only an adapter. Launching it and checking the boundary stay in the runner.
- The conformance suite (FR-HA-7) can test any adapter against this interface once a third one exists.
- Every event an adapter emits is marked as harness-reported (ADR-003), because Grapple can't verify it.

## Open questions

- How a tool-call hook would deliver decisions. Workcell v2 lets Grapple pass a hook, and its decisions would need the run's relay channel (ADR-021).
- What a session reference contains. ADR-022 sets it to the harness's session ID, the transcript's digest, and the harness version.
