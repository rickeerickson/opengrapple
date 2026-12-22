# Architecture decision records

Each ADR records one decision, the options it beat, and what follows from it. The [decisions table](../plan.md#decisions-to-record) in the plan lists every ADR Grapple expects to need and the phase that needs it.

## Conventions

- **Numbering.** Use the three-digit number from the plan's decisions table. A new decision gets the next free number in that table first, so the table and this folder always agree.
- **Files.** `NNN-short-title.md`, copied from [template.md](template.md).
- **Status.**
  - Proposed: written and reviewed, but not accepted yet.
  - Accepted: the maintainer agreed to it. Only the maintainer accepts an ADR.
  - Superseded: a later ADR replaced it. The status names that ADR.
  - Withdrawn: the decision was dropped. The status gives the reason.
- **Changes.** An accepted ADR changes only through a new ADR that supersedes it, except for typos and broken links. When a decision changes a requirement or the plan, update them in the same PR.
- **Outside tools.** Some accepted ADRs name an outside tool's parts or mechanics, e.g. a Workcell flag. When a later ADR changes only those names or mechanics, and the accepted ADR's decision still holds, the later ADR's PR edits those words in place. It adds a status note to the accepted ADR that names the later ADR and the date. A change to the decision itself still needs a superseding ADR.

## Index

| ADR | Title | Status |
| --- | --- | --- |
| [001](001-first-user-and-tenancy.md) | First user and when tenancy ships | Accepted |
| [002](002-capabilities-and-scope.md) | How to represent capabilities and scope | Accepted |
| [003](003-event-model.md) | Event model | Accepted |
| [004](004-local-process-model.md) | Local process model | Accepted |
| [005](005-sandbox-backend.md) | Sandbox backend | Superseded by ADR-020 |
| [007](007-claude-code-integration.md) | Claude Code integration | Superseded by ADR-021 |
| [008](008-child-harness-and-model.md) | Who picks a child's harness and model | Accepted |
| [009](009-trust-labels-and-trifecta.md) | Trust labels and the trifecta rule | Superseded by ADR-023 |
| [010](010-mobile-web-client.md) | Mobile/web client | Proposed |
| [013](013-runtime-interface.md) | Runtime interface | Accepted |
| [015](015-phone-gate-channel.md) | Phone gate channel | Accepted |
| [016](016-run-workspace-and-work-import.md) | Run workspace and work import | Accepted |
| [017](017-wait-resume-durable-execution.md) | Wait, resume, and durable execution | Superseded by ADR-022 |
| [019](019-deployment-modes-and-api.md) | Deployment modes and API | Accepted |
| [020](020-sandbox-backend-workcell-v2.md) | Sandbox backend on Workcell v2 | Accepted |
| [021](021-claude-code-integration-workcell-v2.md) | Claude Code integration on Workcell v2 | Accepted |
| [022](022-wait-resume-durable-execution-workcell-v2.md) | Wait, resume, and durable execution on Workcell v2 | Accepted |
| [023](023-trust-labels-and-declared-hosts.md) | Trust labels, the trifecta rule, and declared hosts | Accepted |
| [024](024-codex-on-workcell-v2.md) | Codex on Workcell v2 | Proposed |
