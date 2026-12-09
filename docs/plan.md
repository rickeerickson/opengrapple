# Grapple project plan

- Status: Draft
- Updated: 2026-12-09
- Related: [vision.md](vision.md), [requirements.md](requirements.md)

## Approach

Grapple is mobile-first as a product experience, not in build order. The phone only steers what the engine runs, so the engine and its safety model come first. Phase 3 adds a Telegram bot as the first gate channel, so approvals work from a phone two phases before the PWA.

The plan has no dates. One maintainer builds Grapple, so phases are ordered by dependency and each one ends with something usable. Phases 1 to 3 are the proof of concept described in [vision.md](vision.md#proof-of-concept). They run on local hardware and cost nothing beyond the maintainer's existing `claude` and `codex` subscriptions. Each phase exits on automated tests or a scripted demo checked into `docs/demos/`, never on a judgment call.

## Phase summary

| Phase | Outcome | Requirement priority |
| --- | --- | --- |
| 0. Foundation | Repo, gate, CI, and the first decisions recorded | None |
| 1. Graph core (POC) | Local engine with scopes, budgets, lifecycle, accounts, and a fake adapter shaped like the real CLIs | P0 |
| 2. First harness and sandbox (POC) | Claude Code runs in a sandbox behind Grapple's MCP server and egress allowlist, and waits on children by ending its turn | P0 |
| 3. Multi-harness MVP (POC) | Claude Code and Codex, knowledge graph, gates approved from the CLI or Telegram, and the trifecta rule | P0 |
| 4. Server and runner | Control plane and runner split, durable execution, auth, and the credential broker | P1 |
| 5. Mobile app | PWA over Tailscale with inbox, focused node view, Web Push, and passkey approvals | P1 |
| 6. Multi-tenant and hosted | Tenant isolation, per-tenant policy and vaults, hosted runners, and direct-API adapters | P2 |

## Proof-of-concept environment

| Piece | Choice | Cost |
| --- | --- | --- |
| Host | The maintainer's own hardware | Already owned |
| Models | `claude` and `codex` CLIs on personal subscriptions; Codex `--oss` with Ollama for local models | Existing subscriptions |
| Phone approvals | Telegram bot over long polling | Free |
| Phone to backend | Tailscale | Free Personal plan |
| Mobile client (Phase 5) | PWA with Web Push and passkeys | Free |
| Always-on host (optional) | A small cloud VM on Tailscale with no public IP | Cloud credits, if available |

## Phase 0: Foundation

- **Done.**
  - Repo, `build_and_test.sh` gate, `grapple` CLI skeleton.
  - Vision, requirements, and this plan, in draft.
- **Remaining.**
  - Fix the two gate bugs from the first Codex review, both false passes: discovery outside a git checkout, and non-ASCII filenames.
  - Push `main`.
  - Add a GitHub Actions workflow that runs the gate.
  - Add an ADR template under `docs/adr/` and write ADR-001 through ADR-004 and ADR-013.
- **Exit.** CI runs the gate green on `main`. ADR-001 through ADR-004 and ADR-013 are accepted.

## Phase 1: Graph core

- **Goal.** A local engine that enforces scopes and budgets on a graph of fake agents.
- **Deliverables.**
  - Domain types for tenant, workspace, goal, node, scope, capability, budget, and edge.
  - Capability narrowing, budget reservation, and lifetime bounds.
  - Node state machine and event log, with local storage per ADR-003.
  - Runtime interface per ADR-013, drafted against how the `claude` and `codex` CLIs behave, with turn-based runs, per-turn usage, and session resume.
  - Fake adapter that behaves like those CLIs, with scripted spawns, tool use, usage reports, and limit errors.
  - Accounts with concurrency caps, and budget checks at turn boundaries.
  - `grapple run`, `status`, `kill`, and `logs` with `--json`, running against the fake adapter.
- **Exit.**
  - Property tests pass for capability narrowing, budget conservation, and lifetime bounds.
  - Scheduler tests pass for account concurrency caps and turn-boundary budget checks.
  - Demo: a scripted goal fans out three levels, `grapple status` shows the tree with cost, and `grapple kill` stops a subtree.
- **Requirements.** FR-GR-1 to FR-GR-6, FR-GR-9, FR-LC-1, FR-LC-2 (CLI), FR-HA-1, FR-HA-2, FR-AC-1, FR-OB-1, FR-OB-2, FR-CLI-1, FR-CLI-2, FR-CLI-4, FR-CLI-5, FR-CLI-7, FR-TN-1, NFR-5 (macOS and Linux), NFR-6.

## Phase 2: First harness and sandbox

- **Goal.** A real agent runs inside the boundary, and Grapple enforces scope from outside the harness.
- **Deliverables.**
  - Sandbox interface with a first backend per ADR-005.
  - Egress proxy with a host allowlist. Credential injection waits for the broker in Phase 4.
  - Each sandbox gets its CLI login (a `claude setup-token` token), and the node records that exposure.
  - Grapple MCP server per node, with `spawn`, `wait`, and `report_result`.
  - Claude Code adapter at Tier 1 per ADR-007, with session resume for waits.
  - Usage-limit backoff for the Claude account.
  - Adapter registry.
- **Exit.**
  - Demo: a Claude Code node spawns a child through MCP, ends its turn, and resumes with the child's result. The child's scope is narrower than its parent's.
  - Demo: with Claude Code's own permissions set to allow everything, Grapple still blocks an out-of-scope tool call and egress to a host outside scope.
  - Fault-injection tests show nodes block when the proxy is down.
- **Requirements.** FR-GR-10, FR-HA-3, FR-HA-8, FR-MCP-1 (spawn, wait, and report_result), FR-MCP-2, FR-AC-2, FR-AC-3, FR-EX-1 to FR-EX-3, NFR-1, SR-2, SR-3, SR-4.

## Phase 3: Multi-harness MVP

- **Goal.** The end-to-end example in [vision.md](vision.md) runs locally, with approvals through the CLI.
- **Deliverables.**
  - Codex adapter at Tier 2, including `--oss` mode for local models.
  - Adapter conformance suite.
  - Knowledge graph with provenance and taint, with taint sources per ADR-009.
  - Gates, CLI approval commands, and the gate-channel interface.
  - Telegram bot gate channel per ADR-015.
  - Lethal-trifecta rule.
  - Budget enforcement from real CLI usage reports.
  - The remaining MCP tools.
  - Sandboxes cut off from the approval API.
  - Optional: run Grapple on a small cloud VM on Tailscale so goals continue with the laptop closed.
- **Exit.**
  - The vision's end-to-end example runs as a scripted demo, with the gate approved from Telegram on a phone.
  - The conformance suite passes for the Claude Code and Codex adapters, including one `--oss` run.
  - Trifecta test: a node with private-data read that has read tainted knowledge is denied egress.
  - Load measurements set the NFR-4 targets.
- **Requirements.** FR-HA-5, FR-HA-7, FR-MCP-1 (remaining tools), FR-KG-1 to FR-KG-3, FR-GT-1, FR-GT-2 (CLI), FR-GT-3, FR-GC-1 to FR-GC-3, FR-CLI-3, SR-1, SR-8.

## Phase 4: Server and runner

- **Goal.** Grapple runs as a service, so goals survive a closed laptop.
- **Deliverables.**
  - Control plane server and runner, with the runner connecting out to the control plane. The optional cloud VM from Phase 3 becomes the first remote runner.
  - Warden gap analysis against FR-CR-1, FR-CR-2, and SR-2, with changes filed in the Warden repo. Then the broker per ADR-006, with proxy credential injection.
  - OIDC for people and enrollment credentials for runners.
  - Durable execution and the live event stream.
  - OpenTelemetry export.
  - Policy rules for caps and auto-resolution.
  - Question gates.
  - Knowledge namespaces and persistence, with storage location per ADR-011.
  - Generic Tier 3 adapter.
  - Brokered third-party MCP.
  - STRIDE threat model.
- **Exit.**
  - Test: kill the runner mid-goal and the goal resumes without rerunning completed nodes.
  - Fault-injection and crash tests pass.
  - Threat model reviewed.
- **Requirements.** FR-GR-7, FR-GR-8, FR-LC-3 to FR-LC-5, FR-CR-1, FR-CR-2, FR-HA-6, FR-MCP-3, FR-KG-4 to FR-KG-6, FR-GT-4 to FR-GT-6, FR-EX-4, FR-EX-6, FR-OB-3, FR-OB-4, FR-CLI-6, FR-TN-2, NFR-2, NFR-4, NFR-7, SR-5, SR-7.

## Phase 5: Mobile app

- **Goal.** A person steers goals from a phone.
- **Deliverables.**
  - PWA per ADR-010, served over Tailscale, covering inbox, focused node view, goal start, Web Push notifications, passkey step-up approvals, and offline read-only mode.
- **Exit.**
  - Demo: start a goal from the phone, approve a high-risk gate from a Web Push notification with passkey step-up, and stop a subtree.
  - Gate-to-notification latency is measured and the NFR-3 target is set.
- **Requirements.** FR-LC-2 (mobile), FR-GT-2 (mobile), FR-GT-7, FR-MB-1 to FR-MB-5, FR-MB-7, FR-MB-8, NFR-3.

## Phase 6: Multi-tenant and hosted

- **Goal.** Other people and teams use Grapple safely.
- **Deliverables.**
  - Tenant isolation, roles, and per-tenant and per-workspace policy.
  - Per-tenant vaults with bring-your-own provider keys.
  - Hosted runners.
  - Direct-API adapters per ADR-014, so hosted use runs on API keys under commercial terms and budgets can count dollars.
  - Audit export.
  - Move to an `opengrapple` GitHub org, per ADR-012.
- **Exit.**
  - The tenant isolation suite passes.
  - An external security review has no open critical findings.
  - A second tenant is onboarded.
- **Requirements.** FR-TN-3 to FR-TN-6, FR-HA-4, FR-EX-5, FR-CR-3, NFR-8, SR-6.

## Later

These are P2 items with no phase yet: knowledge expiry and search (FR-KG-7, FR-KG-8), replay and run diff (FR-OB-5), full graph view on tablet and web (FR-MB-6), Windows runners under WSL2 (NFR-5), more adapters, and A2A protocol interop.

## Decisions to record

| ADR | Decision | Proposed default | Needed by |
| --- | --- | --- | --- |
| 001 | First user and when tenancy ships | Solo developer first; tenant fields from Phase 1 | Phase 1 |
| 002 | How to represent capabilities and scope | Own Go types first; evaluate Biscuit, UCAN, and macaroons before Phase 4 | Phase 1 |
| 003 | Storage and event model | Append-only event log; SQLite locally; reconsider for the server | Phase 1 |
| 004 | Local process model | A local daemon (`grapple serve`) that the CLI talks to, so gates can wait while the CLI exits | Phase 1 |
| 005 | Sandbox backend | Evaluate Workcell first; fall back to a container backend | Phase 2 |
| 006 | Credential broker | Warden, extended to meet FR-CR-1, FR-CR-2, and SR-2, with changes made in the Warden repo. A minimal built-in broker behind the same interface until Warden is ready. | Phase 4 |
| 007 | Claude Code integration | Headless CLI (`claude -p`) with streamed JSON events, hooks that call back into Grapple, and `--resume` for waits | Phase 2 |
| 008 | Who picks a child's harness and model | The parent proposes; policy approves or overrides within budget | Phase 3 |
| 009 | Taint sources and propagation rules | Web content, issue and PR bodies, email, and any output of a tainted node | Phase 3 |
| 010 | Mobile stack | PWA over Tailscale with Web Push and passkeys; a native app later if the PWA falls short | Phase 5 |
| 011 | Where knowledge content lives for self-hosted runners | On the runner; the control plane keeps metadata and references | Phase 4 |
| 012 | Module path and org move | Change the module path before the first tagged release | First tag |
| 013 | Runtime interface | One Go interface for CLI and direct-API adapters, shaped by turn-based runs, per-turn usage, and session resume | Phase 1 |
| 014 | Direct-API adapter | A vendor agent SDK in a sidecar process, or a minimal Go loop | Phase 6 |
| 015 | First gate channel | Telegram bot over long polling, behind a gate-channel interface | Phase 3 |

## Risks

| Risk | Effect | Mitigation |
| --- | --- | --- |
| Harness CLIs change event formats and hook behavior between releases. | Adapters break. | Pin harness versions (SR-7). Run the conformance suite on upgrades. Fall back to Tier 3. |
| Provider terms limit subscription logins to the subscriber's own ordinary use. | The POC setup can't be shared or hosted for others. | Keep the POC to the maintainer's own subscriptions. Hosted and shared use runs on API keys through direct-API adapters (FR-HA-4). Review each provider's terms before Phase 6. |
| Subscription usage limits throttle fan-out. | Goals stall or fail partway. | Per-account concurrency caps (FR-AC-1), backoff on limit errors (FR-AC-2), and limit waits shown in `grapple status`. |
| Long-lived CLI logins sit inside sandboxes during the POC. | A compromised node can use the login beyond its own lifetime. | Record each exposure (FR-AC-3). Keep the POC to one person on their own hardware. Replace with broker-issued credentials in Phase 4. |
| Warden is unfinished and needs changes for Grapple. | Phase 4 stalls waiting on the broker. | Code against a broker interface. Ship the minimal built-in broker first, and swap in Warden when it's ready. |
| The scope is large for one maintainer. | Nothing ships. | Phases 1 to 3 stand alone as a local tool. Each phase ends usable. |
| Sandbox escape or proxy bypass. | Enforcement fails. | Fail closed (NFR-1). Keep harness permissions as defense in depth. External review before hosted launch (SR-6). |
| Taint spreads too widely and most nodes end up tainted. | Gates flood the person, and they start approving everything. | Measure gate rate in Phase 3. Add policy auto-resolution (FR-GT-4). Require step-up only for high-risk grants. |
| Agents add low-value facts faster than people read them. | The knowledge graph fills with noise. | Namespaces (FR-KG-4), person curation (FR-KG-6), later expiry (FR-KG-7). |
| Fan-out runs up cost. | Surprise bills. | Budget conservation is P0 (FR-GR-4). Caps by policy (FR-GR-7). |
| Harness vendors add their own multi-agent orchestration. | The single-harness use case shrinks. | Focus on cross-harness orchestration and enforcement outside the harness, which a single vendor has little reason to build. |

## How we work

- Run `./build_and_test.sh` before every commit, and in CI.
- Write commits in Risk-Aware Commit Notation. Get a Codex review before every push.
- Start each phase by listing its requirement IDs in an issue. End each phase with a demo script in `docs/demos/`.
- Vision covers why and what, requirements cover testable behavior, and this plan covers order. ADRs in `docs/adr/` record decisions. When a decision changes a requirement, update both in the same change.
