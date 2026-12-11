# ADR-008: Who picks a child's harness and model

- Status: Accepted by the maintainer on 2026-12-11
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-GR-2, FR-GR-3, FR-HA-1, FR-AC-1, FR-TN-5, ADR-013

## Context

When a node spawns a child, someone picks the child's harness, e.g. Claude Code or Codex, and its model. The choice affects which account's usage limits the child draws on, what the child can do, and its cost under API keys. The parent has the most context about the task. The person sets the limits.

## Decision

- **The parent proposes.** `spawn` takes an optional harness and model. If the parent gives none, Grapple uses the defaults.
- **Policy approves or rejects.** In local mode, policy is a config file that lists the allowed harnesses, the allowed models for each, and the defaults. A proposal outside the list is rejected with a reason the agent can read, so it can propose again. Grapple doesn't quietly swap in another model.
- **Every choice is recorded.** The spawn event records the proposal and the result. The model the harness reports using is recorded as harness-reported.
- **Turn-end reporting decides who can spawn.** A child that will spawn or wait needs an adapter that declares `TurnEnd` (ADR-013), because a resume starts from a recorded turn end (ADR-017). The parent's request says whether the child may spawn, and Grapple rejects a harness that can't.
- **Accounts follow the harness.** Each harness runs under its own account, with one login per sandbox (FR-RN-2) and that account's concurrency cap (FR-AC-1).

## Alternatives considered

- **The person picks every child.** This lost because it turns each spawn into a question, against [vision principle 3](../vision.md#principles).
- **Grapple picks by its own rules,** e.g. by task type. This lost because it hides the logic from both the agent and the person.
- **The parent picks with no policy.** This lost because model choice spends the person's usage limits and, later, money.

## Consequences

- The policy file is a Phase 3 deliverable. Server mode moves the same rules into workspace policy (FR-TN-5).
- A rejection is an event, so the log shows the proposals agents make.

## Open questions

- Whether policy should map a proposed model to an allowed one, rather than reject it. Phase 3 use decides.
