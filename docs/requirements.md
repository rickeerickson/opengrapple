# Grapple requirements

- Status: Draft
- Updated: 2026-12-09
- Related: [vision.md](vision.md), [plan.md](plan.md)

## Conventions

- **IDs.** `FR-<area>-<n>` for functional requirements, `NFR-<n>` for non-functional, `SR-<n>` for security. IDs never get reused.
- **Priority.**
  - P0 is needed for the proof of concept (plan Phases 1 to 3), which runs on local hardware with the `claude` and `codex` CLIs on personal subscriptions.
  - P1 is needed for the single-tenant server and mobile app (Phases 4 and 5).
  - P2 is needed for multi-tenant and hosted use (Phase 6) or later.
- **Acceptance.** Each requirement names the automated test or scripted demo that shows it holds.
- **Scope.** Requirements describe behavior, not implementation. Terms follow the core concepts table in [vision.md](vision.md).
- **Numbers.** Performance and scale targets are left as TBD until a phase measures them. The plan names the phase that sets each one.

## Graph and scope (GR)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GR-1 | A goal creates a root task node whose scope comes from the person, a scope file, or workspace policy. | P0 | CLI test: `grapple run` with a scope file creates a root node with that scope. |
| FR-GR-2 | A running node can spawn child nodes. Each child records a `spawned` edge to its parent. | P0 | Fake-adapter test: a scripted agent spawns two children; the graph has both edges. |
| FR-GR-3 | Grapple rejects a spawn whose requested capabilities aren't a subset of the parent's current capabilities. | P0 | Property test over random capability sets and spawn chains. |
| FR-GR-4 | A child's budget is reserved from the parent's remaining budget for each counted dimension, which are turns, tokens, and tool calls, plus cost when the adapter reports a price. At every turn boundary, reserved plus spent across all children is within the parent's budget. | P0 | Property test over random spawn trees and per-turn usage streams. |
| FR-GR-5 | A child's deadline is no later than its parent's. A node expires when its deadline passes. When a node ends, Grapple stops its running descendants unless policy reparents them. | P0 | Tests with a fake clock: a passed deadline expires the node, and killing a parent stops every running descendant. |
| FR-GR-6 | A node can declare `depends-on` edges and waits until its dependencies complete. Grapple rejects edges that would create a cycle. | P0 | Unit tests for ordering and cycle rejection. |
| FR-GR-7 | Policy can cap children per node and depth per graph. | P1 | Test: a spawn past either cap is rejected with a reason. |
| FR-GR-8 | When a child ends, its unspent budget returns to the parent. | P1 | Property test as in FR-GR-4, including returns. |
| FR-GR-9 | Grapple checks a node's budget at each turn boundary and starts no new turn once the budget is spent. A node can overshoot by at most the turn in progress, and Grapple records the overshoot. | P0 | Fake-adapter test with a turn that crosses the budget. |
| FR-GR-10 | A node waits on its children or a gate by ending its turn. Grapple resumes its session, with the children's results or the gate decision, when the wait is over. | P0 | Fake-adapter test, then a Phase 2 demo with Claude Code resuming by session ID. |

## Lifecycle (LC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-LC-1 | Node states are `pending`, `running`, `waiting`, `suspended`, `completed`, `failed`, `expired`, and `killed`. Every transition is an event. Illegal transitions are rejected. | P0 | Table test over the transition matrix. |
| FR-LC-2 | A person can stop a node or a subtree. | P0 for CLI, P1 for mobile | CLI test: `grapple kill` on a subtree. Mobile demo script. |
| FR-LC-3 | A goal resumes after a runner or control-plane restart. Completed nodes don't rerun. | P1 | Test: kill the runner mid-goal, restart it, and check the final graph and that no completed node reran. |
| FR-LC-4 | A person can suspend and resume a node where the adapter supports it. Tier 3 adapters support stop and restart only. | P1 | Conformance suite case per adapter tier. |
| FR-LC-5 | A person can retry a failed node with the same scope or a narrower one. | P1 | CLI test. |

## Harness adapters (HA)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-HA-1 | Adapters implement one Go runtime interface. It starts a node with a scope and an account, streams events, stops, reports usage per turn, and resumes a session by ID. Tier 1 adapters also expose a per-tool-call decision hook. CLI and direct-API adapters implement the same interface. | P0 | The fake adapter and the Claude Code and Codex CLI adapters pass the conformance suite (FR-HA-7). |
| FR-HA-2 | A fake adapter runs scripted agent behavior for tests: spawn, use tools, write knowledge, request capabilities, fail. | P0 | Used by Phase 1 tests. |
| FR-HA-3 | A Claude Code adapter runs at Tier 1. | P0 | Phase 2 demo: Grapple blocks an out-of-scope tool call while the harness's own permissions are set to allow everything. |
| FR-HA-4 | A direct-API adapter runs models through provider APIs with the caller's API key, behind the same runtime interface, at Tier 1. ADR-014 picks between a vendor agent SDK in a sidecar process and a minimal Go loop. | P2 | Conformance suite. |
| FR-HA-5 | A Codex adapter runs at Tier 2 using `codex exec --json`, including `--oss` mode for local open-weight models through Ollama. | P0 | Conformance suite, plus one run in `--oss` mode against a local model. |
| FR-HA-6 | A generic Tier 3 adapter runs any CLI agent that takes a prompt and writes a result to stdout or a file. | P1 | Conformance suite with a stub CLI. |
| FR-HA-7 | An adapter conformance suite checks every adapter for lifecycle, usage reporting, and tier-specific behavior. | P0 | Suite runs in CI with fakes; live runs are manual. |
| FR-HA-8 | Each adapter declares its tier, the harness versions it supports, and which capabilities the harness can enforce natively. | P0 | Adapter registry test. |

## Accounts (AC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-AC-1 | Every adapter runs under a named account, a CLI login or an API key. Each account has a concurrency cap, and Grapple queues nodes beyond it. | P0 | Scheduler test with a fake adapter. |
| FR-AC-2 | When a CLI reports a usage or rate limit, Grapple moves the node to `waiting` and retries after the reset time the CLI reports, or after a backoff when it reports none. | P0 | Fake-adapter test with a scripted limit error. |
| FR-AC-3 | Each node records the account it ran under and how that account's credential reached the sandbox, e.g. an environment variable or a mounted file. | P0 | Event-log test. |

## Grapple MCP server (MCP)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MCP-1 | Each node gets an MCP endpoint exposing `spawn`, `wait`, `add_fact`, `link`, `query_knowledge`, `request_capability`, and `report_result`, filtered by the node's scope. `wait` and `request_capability` return immediately and tell the agent to end its turn (FR-GR-10). | P0 | Integration test per tool, including out-of-scope calls. |
| FR-MCP-2 | MCP calls authenticate with a per-node token. A node can't act as another node. | P0 | Test: a token from node A is rejected on node B's endpoint. |
| FR-MCP-3 | Third-party MCP servers are reached through Grapple, which checks each call against scope and records it. | P1 | Test: an out-of-scope third-party tool call is denied and logged. |

## Knowledge graph (KG)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-KG-1 | Nodes add facts and artifacts with a type, content or a content reference, and a source. | P0 | MCP integration test. |
| FR-KG-2 | Every knowledge item links to the node that produced it. Reads are recorded as edges. | P0 | Test: query provenance for an item and get the producing node and every reader. |
| FR-KG-3 | Knowledge from untrusted sources is tainted. Items produced by a node that read tainted knowledge are also tainted. | P0 | Property test for taint propagation. |
| FR-KG-4 | Knowledge lives in namespaces with separate read and write capabilities. | P1 | Test: a write without the namespace capability is denied. |
| FR-KG-5 | A workspace's knowledge graph persists across goals. | P1 | Test: a second goal reads a fact the first goal wrote. |
| FR-KG-6 | A person can pin, edit, or delete knowledge items. Each change is an event. | P1 | CLI test. |
| FR-KG-7 | Stale knowledge can be expired or summarized by policy. | P2 | TBD. |
| FR-KG-8 | Knowledge supports search beyond exact lookup. | P2 | TBD. |

## Gates and approvals (GT)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GT-1 | `request_capability` creates a gate node. The requesting node ends its turn and waits, and Grapple resumes it with the decision (FR-GR-10). | P0 | Fake-adapter test. |
| FR-GT-2 | A person resolves a gate with approve, approve with narrower scope, or deny. | P0 for CLI, P1 for mobile | CLI test. Mobile demo script. |
| FR-GT-3 | An approved grant attaches only to the requesting node and its future children. It never exceeds the scope of the person or policy that approved it. | P0 | Property test. |
| FR-GT-4 | Policy can resolve gates automatically by rule. | P1 | Policy test cases. |
| FR-GT-5 | A node can ask a person a question through a gate. The answer becomes a knowledge item with provenance. | P1 | Fake-adapter test. |
| FR-GT-6 | An unresolved gate expires after a policy-set time and resolves as denied. | P1 | Test with a fake clock. |
| FR-GT-7 | Policy marks some grants high-risk. Approving one requires step-up authentication, e.g. a passkey with Face ID in the PWA. | P1 | Mobile demo script. API test: approval without step-up is rejected. |

## Gate channels (GC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GC-1 | Gates reach people through a gate-channel interface. A channel shows a gate's details and returns a decision. The CLI is the first channel. | P0 | Interface test with a fake channel. |
| FR-GC-2 | A Telegram bot channel connects out to Telegram by long polling, so the backend needs no public address. It shows each gate with Approve and Deny buttons and accepts decisions only from allowlisted Telegram user IDs. It can't approve high-risk grants, which need step-up authentication (FR-GT-7). | P0 | Integration test against a fake Telegram API, plus a Phase 3 demo from a phone. |
| FR-GC-3 | A decision applies only to the gate it names, only while that gate is pending, and only once, whichever channel it arrives through. | P0 | Test: a repeated or late decision is rejected. |

## Execution and sandbox (EX)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-EX-1 | Each node runs in its own sandbox with only the filesystem mounts its scope allows. | P0 | Test: a read outside the mounts fails inside the sandbox. |
| FR-EX-2 | All egress from a sandbox goes through a proxy that allows only hosts in scope. | P0 | Test: a request to a host outside scope fails. |
| FR-EX-3 | The sandbox backend sits behind an interface. The first implementation is chosen by ADR (Workcell or a container backend). | P0 | Interface tests run against a fake backend and the first real one. |
| FR-EX-4 | Runners connect out to the control plane. Self-hosted runners open no inbound ports. | P1 | Deployment test. |
| FR-EX-5 | Grapple offers hosted runners. | P2 | TBD. |
| FR-EX-6 | Runners carry labels (GPU, installed harnesses, repo access), and node placement uses them. | P1 | Scheduler test. |

## Credentials (CR)

During the proof of concept, each sandbox gets its CLI's own login, and FR-AC-3 records the exposure. The broker requirements below apply from Phase 4.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CR-1 | Credentials reach a node only through the credential broker. Each credential is scoped to one node and expires when the node ends. | P1 | Test: a credential stops working after its node ends. |
| FR-CR-2 | Where a provider accepts header-based auth, the egress proxy adds the credential, so the key never enters the sandbox. Where it doesn't, the broker issues the shortest-lived credential available and records that the credential was exposed to the sandbox. | P1 | Test: no provider key appears in the sandbox environment or filesystem for proxy-injected providers. |
| FR-CR-3 | Each tenant has a vault. Tenants can bring their own provider keys. | P2 | Isolation tests. |

## Observability (OB)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-OB-1 | Every state change, spawn, grant, denial, knowledge write, and Tier 1 or Tier 2 tool call is an event carrying the node, time, and actor. | P0 | Event-log test per event type. |
| FR-OB-2 | Usage is tracked per node and per turn and rolled up per subtree and per goal. Cost appears only where an adapter reports one. | P0 | Test with scripted usage. |
| FR-OB-3 | Clients get a live event stream. | P1 | Integration test. |
| FR-OB-4 | Events export as OpenTelemetry using the GenAI semantic conventions. | P1 | Export test against a local collector. |
| FR-OB-5 | A person can replay a goal's event history and diff two runs. | P2 | TBD. |

## CLI

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CLI-1 | `grapple run "<goal>"` starts a goal, with flags for a scope file and a budget. | P0 | CLI test. |
| FR-CLI-2 | `grapple status [goal]` shows the task tree with each node's state and cost. | P0 | Golden-output test. |
| FR-CLI-3 | `grapple gates`, `grapple approve`, and `grapple deny` list and resolve gates. | P0 | CLI test. |
| FR-CLI-4 | `grapple kill <node>` stops a node and its subtree. | P0 | CLI test. |
| FR-CLI-5 | `grapple logs <node> [-f]` shows a node's events. | P0 | CLI test. |
| FR-CLI-6 | `grapple knowledge` queries the knowledge graph. | P1 | CLI test. |
| FR-CLI-7 | Every read command supports `--json`. Exit codes are 0 for success, 1 for runtime failure, and 2 for usage errors. | P0 | Table test over commands. |

## Mobile (MB)

The mobile client is a PWA served over Tailscale. A native app comes later if the PWA falls short.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MB-1 | The PWA opens to an inbox of gates, questions, failures, and completed goals. | P1 | Demo script. |
| FR-MB-2 | The PWA receives Web Push notifications for gates and failures. | P1 | Demo script. |
| FR-MB-3 | A focused node view shows the node, its parent, its children, a live log, and cost. | P1 | Demo script. |
| FR-MB-4 | A person can start a goal from free text or a saved template. | P1 | Demo script. |
| FR-MB-5 | A person can approve, narrow, or deny a gate, with passkey step-up authentication for high-risk grants. | P1 | Demo script. |
| FR-MB-6 | A full graph view is available on tablet and web. | P2 | TBD. |
| FR-MB-7 | Offline, the PWA shows the last known state and allows no approvals or other changes. | P1 | Demo script with network disabled. |
| FR-MB-8 | The PWA and its API are reachable from the person's phone over Tailscale with HTTPS, with no public IP or open port. | P1 | Demo script from a phone on a cellular network. |

## Control plane and tenancy (TN)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-TN-1 | Every stored record carries a tenant ID and a workspace ID from Phase 1, even with one tenant. | P0 | Schema test. |
| FR-TN-2 | People authenticate through OIDC. Runners authenticate with a per-runner credential issued at enrollment. | P1 | Integration tests. |
| FR-TN-3 | No API call, query, or event stream returns another tenant's data. | P2 | Tenant isolation test suite. |
| FR-TN-4 | Tenants have roles: owner, member, approver, and viewer. | P2 | Authorization tests. |
| FR-TN-5 | Policy is set per tenant and per workspace, covering capability limits, budgets, auto-approval rules, and allowed harnesses and models. | P2 | Policy tests. |
| FR-TN-6 | Audit logs can be exported. | P2 | Export test. |

## Non-functional requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| NFR-1 | Grapple fails closed. If the proxy, broker, or policy engine is unavailable, affected nodes block or stop and never run unchecked. | P0 | Fault-injection tests per component. |
| NFR-2 | No acknowledged event is lost when one process (control plane or runner) crashes. | P1 | Crash test with a fake clock and a forced kill. |
| NFR-3 | Gate-to-notification latency meets a target set in Phase 5. | P1 | Measurement script; target TBD. |
| NFR-4 | Nodes per goal and concurrent nodes per runner meet targets set in Phase 3 and checked again in Phase 4. | P1 | Load script; targets TBD. |
| NFR-5 | The CLI and runner ship as single static binaries for macOS and Linux. Windows runners run under WSL2. | P0 for macOS and Linux, P2 for WSL2 | Release build check. |
| NFR-6 | `go test ./...` makes no network calls and no real model calls. Adapters, sandbox, broker, and clock all have fakes. | P0 | CI runs with network disabled. |
| NFR-7 | The event log and storage schema are versioned and migrate forward only. | P1 | Migration tests. |
| NFR-8 | Knowledge content from self-hosted runners stays on the runner by default. The control plane stores metadata and references. | P2 | Test: with default policy, no content bytes reach the control plane. |

## Security requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| SR-1 | By default, Grapple refuses any scope that gives one node private-data read, tainted-content read, and external egress together. An override needs step-up authentication and is recorded. | P0 | Property test over scope combinations, plus a Phase 3 demo. |
| SR-2 | Grapple's per-node tokens are bound to one node and expire when it ends. Provider credentials get the same treatment once the broker lands (FR-CR-1). | P0 | Test: a node token stops working after its node ends. |
| SR-3 | A node can't read events or knowledge outside its scope. | P0 | MCP integration tests. |
| SR-4 | Harnesses run as a non-root user inside the sandbox. | P0 | Sandbox test. |
| SR-5 | A STRIDE threat model is written before Phase 4 ends and updated when trust boundaries change. | P1 | Document review. |
| SR-6 | An external security review finds no open critical issues before hosted multi-tenant launch. | P2 | Review report. |
| SR-7 | Runners pin harness binaries by version and checksum. | P1 | Runner config test. |
| SR-8 | Sandboxed nodes can't reach the approval API or any gate channel's credentials. | P0 | Test: an approval call from inside a sandbox fails. |

## Out of scope

The non-goals in [vision.md](vision.md) are out of scope: agent reasoning frameworks, model hosting, code editing on the phone, and general non-agent workflows.
