# Grapple requirements

- Status: Draft
- Updated: 2026-12-11
- Related: [vision.md](vision.md), [plan.md](plan.md), [architecture.md](architecture.md)

## Conventions

- **IDs.** `FR-<area>-<n>` for functional requirements, `NFR-<n>` for non-functional, and `SR-<n>` for security. IDs never get reused. Withdrawn IDs, including the `BL-<n>` baseline IDs, are listed at the end.
- **Priority.** Each priority maps to one plan phase. Phases 1 and 2 produce design documents and mockups, so their exit criteria live in [plan.md](plan.md), not here.
  - P0 is needed for Phase 3, local Grapple, which runs entirely on the maintainer's Mac with the `claude` and `codex` CLIs on the maintainer's own accounts. Phase 3 is the proof of concept.
  - P1 is needed for Phase 4, which packages Grapple's control plane and a Linux runner as containers.
  - P2 is needed for Phase 5, the server and its mobile/web client.
  - P3 has no phase yet.
- **Acceptance.** Each requirement names the automated test, scripted demo, or log check that shows it holds.
- **Scope.** Requirements describe behavior, not implementation. ADRs in [plan.md](plan.md#decisions-to-record) hold the mechanisms. Terms follow the core concepts table in [vision.md](vision.md#core-concepts).
- **Numbers.** Performance and scale targets are left as TBD until a phase measures them. The plan names the phase that sets each one.

## Run (RN)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-RN-1 | `grapple run --agent claude\|codex` starts one harness session in its own Workcell sandbox, on its own clone (FR-EX-7). Grapple runs a second sandbox at the same time only if Workcell gives each live sandbox its own allowlist (fit question 3 in plan Phase 1). Otherwise it refuses a second `grapple run` while a run is live, and holds other nodes in `pending` until the live sandbox stops. | P0 | Test with a fake Workcell launcher that shares one allowlist: a second run fails and a second node stays `pending`. Phase 3 demo. |
| FR-RN-2 | Each sandbox holds at most one harness credential, bound by one `[[secret]]` row, and the guest holds only its placeholder (ADR-020, ADR-021). | P0 | Test: a run's config holds exactly one `[[secret]]` row, and the guest's environment holds its placeholder and no credential. |
| FR-RN-3 | A run's scope (mounts, egress hosts, and staged inputs) is fixed at launch and doesn't change while the run is live. Launch scope beyond the default scope is a high-risk grant (SR-1). Until host CLI decisions carry a Touch ID signature (FR-CLI-3), Grapple refuses it. | P0 | Tests: a launch with an extra egress host, mount, or staged input fails without a signed host approval, and a scope change for a live run fails. |
| FR-RN-4 | Each run writes an event log with its launch scope, the commands it received from gate channels, Workcell's audit records for the session, its exit status, and the usage the harness reported, marked as harness-reported. | P0 | Event-log test. |
| FR-RN-5 | Grapple checks Workcell's planned settings with `workcell explain` before a run starts, using the run's own flags and config. It refuses the run if they show a live workspace instead of a copy, a cache or cache mode outside the run's scope, a host, port, or secret binding outside the run's scope, or a policy file other than the run's. It holds back the task prompt until the session is running and `workcell verify` reports its audit log intact. Workcell records no launch summary, so the event log records that the scope as started is unconfirmed, and Grapple verifies the log again after the run stops (ADR-020, ADR-021). The event log records each check. | P0 | Fault-injection tests with a fake Workcell whose `explain` reports each mismatch in turn, whose `verify` fails on the live session, and whose `verify` fails after the run stops. |
| FR-RN-6 | Signal tells the person when a goal starts and ends, and when any run in the goal fails or hits a usage limit. A run that ends because its node waits, or starts because its node resumes, sends nothing. A person stops the whole goal with a quote-reply to its start message (FR-GC-4). | P0 | Integration test against a fake signal-cli. Phase 3 demo from a phone. |

## Deployment modes (DP)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-DP-1 | Local mode runs Grapple entirely on the person's Mac, with the daemon, the event log, the Workcell sandboxes, and the Signal channel, and needs no Grapple server. In local mode, Grapple accepts connections only from the Mac and its sandboxes. Every release supports local mode. | P0 | Test: in local mode the daemon listens only on a local socket, and nodes reach their MCP endpoints over their runs' stdio (ADR-020). Release check: the local-mode suite passes with no server. Phase 3 demo. |
| FR-DP-2 | The CLI reaches Grapple through one versioned API, the same in local mode and server mode, and both modes use one event model and one storage schema (NFR-7). ADR-019 defines the API. | P0 | Contract tests run the CLI suite against the local daemon, and from Phase 4 against a server-mode control plane too. |
| FR-DP-3 | The control plane and the Linux runner ship as container images. The Mac runner stays a native binary, because Workcell runs each macOS VM inside its own process through Apple's Virtualization framework (ADR-020). | P1 | CI builds the images. Phase 4 demo. |
| FR-DP-4 | In server mode, the control plane runs as a container on a host the person picks, and runners on the Mac and on Linux hosts connect out to it over Tailscale with HTTPS (FR-EX-4). | P1 | Phase 4 demo: one goal runs nodes on the Mac runner and on a Linux runner. |

## Graph and scope (GR)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GR-1 | A goal creates a root node whose scope comes from the person, a scope file, or workspace policy. | P0 | CLI test: `grapple run` with a scope file creates a root node with that scope. |
| FR-GR-2 | A running node can spawn child nodes. Each child records a `spawned` edge to its parent. | P0 | Fake-adapter test: a scripted agent spawns two children, and the graph has both edges. |
| FR-GR-3 | Grapple rejects a spawn whose requested capabilities aren't a subset of the parent's current capabilities. | P0 | Property test over random capability sets and spawn chains. |
| FR-GR-4 | A child's budget is reserved from the parent's remaining budget, so fan-out can't spend more than the root was given. | P3 | Property test over random spawn trees and per-turn usage streams. |
| FR-GR-5 | A child's deadline is no later than its parent's. A node expires when its deadline passes. When a node ends in any state, Grapple stops every descendant that hasn't ended, including pending and waiting ones, and admits no new spawn or resume under it. | P0 | Tests with a fake clock and concurrent spawns: after a parent ends, no descendant runs or starts. |
| FR-GR-6 | A node can declare `depends-on` edges and waits until its dependencies complete. Grapple rejects edges that would create a cycle. A dependency that ends in any state other than `completed` fails its dependents with a reason. | P3 | Unit tests for ordering, cycle rejection, and failure propagation. |
| FR-GR-7 | Policy can cap children per node and depth per graph. | P2 | Test: a spawn past either cap is rejected with a reason. |
| FR-GR-8 | When a child ends, its unspent reserved budget returns to the parent. | P3 | Property test as in FR-GR-4, including returns. |
| FR-GR-9 | Budgets count model turns, tokens, and tool calls per goal, as the harness reports them, with a cap per node. Grapple starts or resumes a run only while the goal and the node are under their caps, and passes the turns left to a harness that takes a turn limit. A harness takes model turns inside a run without asking Grapple, so Grapple stops a run at the first report past a cap and records the overshoot. | P0 | Fake-adapter tests: concurrent runs that cross a cap stop at their next report, the overshoot is recorded, and no run starts past a cap. |
| FR-GR-10 | A node waits on its children or a gate by ending its turn. If the agent keeps working after `wait`, Grapple ends the turn itself (ADR-017). | P0 | Fake-adapter test with an agent that ignores `wait`. Phase 3 demo with Claude Code. |
| FR-GR-11 | A waiting node can have several blockers at once. Grapple resumes it only after its harness process has exited and every blocker has resolved. | P0 | Fake-adapter test with a child and a gate pending together, resolved in both orders. |
| FR-GR-12 | At most one invocation of a node's session runs at a time, including across Grapple restarts. | P0 | Crash test: restart Grapple while a node runs, and no second invocation starts. |
| FR-GR-13 | A resumed node starts a new session from a handoff: its task, current scope, the checkpoint it wrote at `wait` (or a digest of its stopped session after a usage limit), blocker outcomes, its work as of its latest bundle, and a new token. Where the adapter declares session resume and the node's transcript passes every check, the node resumes its own session instead (ADR-017, ADR-022). | P0 | Fake-adapter tests: a node resumes from a handoff, and a node whose transcript fails a check, carries an untrusted label, or comes from another harness version resumes from a handoff with the reason recorded. |

## Lifecycle (LC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-LC-1 | Node states are `pending`, `running`, `waiting`, `interrupted`, `completed`, `failed`, `expired`, and `killed`. Every transition is an event. Illegal transitions are rejected. | P0 | Table test over the transition matrix. |
| FR-LC-2 | A person can stop a node and its subtree with `grapple kill`. | P0 | CLI test: `grapple kill` on a subtree. |
| FR-LC-3 | A goal resumes after Grapple restarts. Completed nodes don't rerun. | P0 | Crash test: kill Grapple mid-goal, restart it, and check the final graph and that no completed node reran. |
| FR-LC-4 | A person can suspend and resume a node where the adapter supports it. | P3 | Adapter test. |
| FR-LC-5 | A person can retry a failed or interrupted node with the same scope or a narrower one. A retry starts a new session from the node's recorded inputs and tells the agent that the earlier attempt may have changed the clone. Children the earlier attempt spawned stay in the graph. | P0 | CLI test. |
| FR-LC-6 | When a harness process ends without a recorded turn end, or Grapple restarts while it runs, the node moves to `interrupted`. A node that had recorded a wait stays `waiting` instead. Grapple never resumes an interrupted node on its own, and its descendants keep their states. | P0 | Crash test with a fake adapter. |

## Harness adapters (HA)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-HA-1 | Adapters implement one Go runtime interface. Every adapter can start a node with a scope and an account, stream events, and stop. The optional capabilities are turn-end reporting, per-turn usage, session resume, and a per-tool-call decision hook, and each adapter declares which ones it supports. Only adapters that report turn ends can spawn or wait, because a resume starts from a recorded turn end (ADR-013, ADR-017). CLI and direct-API adapters implement the same interface. | P0 | Interface tests against the fake adapter. Tests: a spawn or wait from an adapter that doesn't report turn ends is rejected, and one from an adapter that reports turn ends but lacks session resume is admitted. |
| FR-HA-2 | A fake adapter runs scripted agent behavior for tests, including spawns, tool use, capability requests, waits, ignored waits, failures, and crashes. | P0 | Used by Phase 3 tests. |
| FR-HA-3 | A Claude Code adapter declares per-turn usage. It declares session resume only where Grapple pulls and restages transcripts (ADR-022). It declares the per-tool-call decision hook only once Grapple carries hook decisions over the run's relay (ADR-021). Workcell v2 lets Grapple pass a hook, but its decision needs the same host channel as MCP. | P0 | Adapter tests with recorded `claude` stream-json output. If the adapter declares the hook, a Phase 3 demo shows Grapple denying an out-of-scope tool call while Claude Code's own permissions allow everything. |
| FR-HA-4 | A direct-API adapter runs models through provider APIs with the caller's API key, behind the same runtime interface, with every optional capability. ADR-014 picks between a vendor agent SDK in a sidecar process and a minimal Go loop. | P3 | Adapter tests. |
| FR-HA-5 | A Codex adapter runs `codex exec --json` with per-turn usage and without a decision hook. It declares session resume only where Grapple pulls and restages transcripts (ADR-022). | P0 | Adapter tests with recorded `codex exec --json` output. Phase 3 demo. |
| FR-HA-6 | A generic adapter runs any CLI agent that takes a prompt and writes a result to stdout or a file. It declares no optional capabilities, so it can't spawn or wait. | P3 | Adapter test with a stub CLI. |
| FR-HA-7 | An adapter conformance suite checks every adapter for lifecycle, usage reporting, and its declared capabilities, once a third adapter exists. | P3 | The suite runs in CI with fakes. Live runs are manual. |

## Accounts (AC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-AC-1 | Every adapter runs under a named account, a CLI login or an API key. Each account has a concurrency cap, and Grapple queues nodes beyond it. A waiting node holds no slot. | P0 | Scheduler test: parents that wait on queued children don't deadlock a goal. |
| FR-AC-2 | When a CLI reports a usage or rate limit, Grapple starts and resumes no run on that account until the reset time the CLI reports, or until a backoff ends when it reports none. A node that hits the limit moves to `waiting`. | P0 | Scheduler test with a scripted limit error and other nodes queued on the same account. |
| FR-AC-3 | Each run and node records the account it ran under and how that account's credential reached the sandbox, e.g. a staged file. | P0 | Event-log test. |

## Grapple MCP server (MCP)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MCP-1 | Each node gets an MCP endpoint exposing `spawn`, `wait`, `request_capability`, and `report_result`, filtered by the node's scope. `request_capability` requires a reason. The endpoint reaches the harness over the run's stdin and stdout, through Grapple's relay in the sandbox (ADR-021). | P0 | Integration test per tool, including out-of-scope calls. |
| FR-MCP-2 | MCP calls authenticate with a per-node token. A node can't act as another node. | P0 | Test: a token from node A is rejected on node B's endpoint. |
| FR-MCP-3 | Third-party MCP servers are reached through Grapple, which checks each call against scope and records it. | P3 | Test: an out-of-scope third-party tool call is denied and logged. |
| FR-MCP-4 | The MCP endpoint adds `add_fact`, `link`, and `query_knowledge`, if the knowledge graph gets built. | P3 | Integration test per tool. |

## Knowledge graph (KG)

The knowledge graph gets built only if a phase shows the need.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-KG-1 | Nodes add facts and artifacts with a type, content or a content reference, and a source. | P3 | MCP integration test. |
| FR-KG-2 | Every knowledge item links to the node that produced it. Reads are recorded as edges. | P3 | Test: query provenance for an item and get the producing node and every reader. |
| FR-KG-3 | Knowledge from untrusted sources is tainted. Items produced by a node that read tainted knowledge are also tainted. | P3 | Property test for taint propagation. |
| FR-KG-4 | Knowledge lives in namespaces with separate read and write capabilities. | P3 | Test: a write without the namespace capability is denied. |
| FR-KG-5 | A workspace's knowledge graph persists across goals. | P3 | Test: a second goal reads a fact the first goal wrote. |
| FR-KG-6 | A person can pin, edit, or delete knowledge items. Each change is an event. | P3 | CLI test. |
| FR-KG-7 | Stale knowledge can be expired or summarized by policy. | P3 | TBD. |
| FR-KG-8 | Knowledge supports search beyond exact lookup. | P3 | TBD. |

## Gates and approvals (GT)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GT-1 | `request_capability` records a gate on the requesting node, with the reason the agent gave. Every channel shows the reason as agent text (FR-GC-5). The node waits (FR-GR-10), and Grapple resumes it with the decision. Each node has a cap on gate requests per hour, and requests past it are denied. | P0 | Fake-adapter tests, including the rate cap and a request with no reason, which is rejected. |
| FR-GT-2 | A person resolves a low-risk gate with approve or deny from any gate channel, or with approve with narrower scope from the host CLI. | P0 | CLI test. Signal channel test. |
| FR-GT-3 | An approved grant attaches only to the requesting node and its future children. It never exceeds the scope of the person or policy that approved it. | P0 | Property test. |
| FR-GT-4 | Policy can resolve gates automatically by rule. | P2 | Policy test cases. |
| FR-GT-5 | A node can ask a person a question through a gate. | P2 | Fake-adapter test. |
| FR-GT-6 | An unresolved gate expires after a policy-set time and resolves as denied. | P0 | Test with a fake clock. |
| FR-GT-7 | High-risk grants are secrets, new egress hosts, push or publish rights, and any grant SR-1 marks. In local mode, only the host CLI with its Touch ID signature (FR-CLI-3) approves one. In server mode, the mobile/web client with passkey step-up (FR-MB-5) can approve one too. Signal shows high-risk gates but can't approve them. | P0 | Tests: a Signal approval of a high-risk gate is rejected, and a host approval without the presence proof is rejected. |

## Gate channels (GC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GC-1 | Gates and run notices reach people through a gate-channel interface. A channel shows the details and returns decisions and commands. Local mode has two channels, the host CLI and Signal (FR-GC-4). Server mode adds the mobile/web client (FR-MB-5). | P0 | Interface test with a fake channel. |
| FR-GC-3 | A decision or command applies only to the gate, goal, node, or run it names, and only once, whichever channel it arrives through. A decision applies only while its gate is pending. A stop applies only until its goal or node ends, including while a node waits, or while its run is live. | P0 | Tests: a repeated or late decision or command is rejected, and a stop sent while the goal's root waits, or after it resumes, stops the goal. |
| FR-GC-4 | A Signal channel runs signal-cli on the host under the gate service's macOS user, with its own phone number and a registration lock. Each message that accepts a reply carries a single-use code, which Grapple records before it sends the message. Grapple accepts a decision or command only as a quote-reply to that message, carrying its code, from the approver's primary device, under the identity key pinned at setup. After that key changes, the channel accepts nothing until the person reruns Signal setup on the host with administrator authentication (SR-8). Setup requires the person to confirm a registration lock on the approver's account, which the bot can't see, and to complete a safety-number check between the phone and the bot. | P0 | Integration test against a fake signal-cli JSON-RPC server: replies from a linked device, with a reused code, quoting another message, or after a key change are rejected. Setup checklist in the threat model (SR-5). |
| FR-GC-5 | Messages show text Grapple generated apart from text the agent wrote. Grapple never truncates its own text, such as a grant or a command. It removes control and bidirectional characters from agent text, collapses its newlines, replaces its double quotes with single quotes so it can't close Grapple's own, and cuts it to a fixed length with a marker. | P0 | Unit tests for the sanitizing. |
| FR-GC-6 | The host CLI turns the Signal channel off and on. While it is off, Grapple sends nothing through Signal and accepts no decision or command from it. Turning it off needs only the person's local API access. Turning it back on needs the same administrator authentication as re-pinning (SR-8). | P0 | CLI tests: a decision sent while the channel is off is rejected, and turning it on without administrator authentication fails. |

## Execution and sandbox (EX)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-EX-1 | Each run or node runs in its own sandbox with only the mounts its scope allows. | P0 | Test: a read outside the mounts fails inside the sandbox. |
| FR-EX-2 | Network enforcement, not a proxy setting, limits egress to hosts in scope. DNS goes through the proxy, and link-local addresses are unreachable. | P0 | Test from inside the sandbox with proxy variables unset: direct connections to an out-of-scope host and to `169.254.169.254` both fail. |
| FR-EX-3 | The sandbox backend sits behind an interface. Phase 3 uses Workcell behind it, and Phase 4 adds the Linux sandbox from ADR-018. | P0 | Interface tests against a fake backend and Workcell. |
| FR-EX-4 | Runners connect out to the control plane. Self-hosted runners open no inbound ports. | P1 | Deployment test. |
| FR-EX-5 | Grapple offers hosted runners. | P3 | TBD. |
| FR-EX-6 | Runners carry labels (GPU, installed harnesses, repo access), and node placement uses them. | P1 | Scheduler test. |
| FR-EX-7 | Each run or node works on its own clone of a repo the host owns, on a new branch, never on the person's working checkout. Sandboxes hold no push credentials. If the daemon's user runs Workcell (fit question 8), it owns the host-owned repos and takes the person's work in as a git bundle, never running git in a repo the person's account owns. | P0 | Test: the guest sees only a copy of the run directory and the read-only tools cache (ADR-020), and a push from inside it fails for lack of credentials. |
| FR-EX-8 | Work leaves the sandbox only as a git bundle made inside it, with git from the read-only tools cache, and reaches the host through `workcell pull` into an empty staging directory (ADR-020). `grapple import` fetches the bundle into the host-owned repo with object checks on, into a ref namespace for its goal, with a ref per node or run. It lists changed files that run code or steer agents, such as CI workflows, build and package scripts, git hooks and config, `.gitmodules`, `.gitattributes`, `.envrc`, and agent instruction and settings files. Grapple runs no git command on the host against a repo a node wrote. | P0 | Test: a run whose clone has a planted hook and `core.fsmonitor` setting imports without running either, the pulled tree holds no `.git` entry, and the import lists the flagged files. |
| FR-EX-9 | When a node waits, Grapple stops its sandbox and every process in it and releases its account slot. Resume starts a new sandbox from the node's current scope, with a new node token. | P0 | Tests: a waiting node has no live processes, and a scope narrowed during the wait applies on resume. |
| FR-EX-10 | Grapple treats harness session state as untrusted. Only a node's transcript passes from one sandbox to the next, apart from its login and settings, and only after Grapple checks it against the recorded stream (ADR-017, ADR-022). Otherwise nothing passes. | P0 | Tests: a new sandbox gets no file from the earlier one's harness state other than a checked transcript, and Grapple takes only the transcript's fixed path from a pulled tree, refusing a link or an oversized file. |

## Credentials (CR)

Until Phase 4, each sandbox gets one harness credential, and the guest holds only a Workcell placeholder for it (ADR-020). SR-9 states the accepted risk and its limits. The requirements below apply from Phase 4, on every runner, the Mac included.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CR-1 | Credentials reach a node only through the credential broker. Each credential is scoped to one node and expires when the node ends. | P1 | Test: a credential stops working after its node ends. |
| FR-CR-2 | Where a provider accepts header-based auth, the egress proxy adds the credential, so it never enters the sandbox. This covers OAuth logins as well as API keys. Workcell v2 does it for API keys, and may for a Claude subscription token through a static binding, pending the maintainer's real-token check (ADR-021). Where a provider allows neither, the broker issues the shortest-lived credential available and records the exposure. | P1 | Tests: no credential for a header-auth provider appears in the sandbox environment or filesystem, and an exposed fallback credential is recorded on the node. |
| FR-CR-3 | Each tenant has a vault. Tenants can bring their own provider keys. | P3 | Isolation tests. |

## Observability (OB)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-OB-1 | Every state change, spawn, grant, denial, and reported tool call is an event carrying the node, time, and actor. Events that come from a harness are marked as harness-reported. | P0 | Event-log test per event type. |
| FR-OB-2 | Usage is tracked per node and per turn and rolled up per subtree and per goal, marked as harness-reported. Cost appears only where an adapter reports one. | P0 | Test with scripted usage. |
| FR-OB-3 | Clients get a live event stream. | P2 | Integration test. |
| FR-OB-4 | Events export as OpenTelemetry using the GenAI semantic conventions. | P1 | Export test against a local collector. |
| FR-OB-5 | A person can replay a goal's event history and diff two runs. | P3 | TBD. |
| FR-OB-6 | The event log is the record. The task graph and `grapple status` views are built from it. | P0 | Test: a graph rebuilt from the log matches the live graph, and `grapple status` shows the tree. |

## CLI

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CLI-1 | `grapple run "<task>"` starts a run, with flags for the harness, the repo, the branch, and a scope file. | P0 | CLI test. |
| FR-CLI-2 | `grapple status` lists runs with each one's state and reported usage. | P0 | Golden-output test. |
| FR-CLI-3 | `grapple gates`, `grapple approve`, and `grapple deny` list and resolve gates. A decision from the CLI counts only with a signature from a Secure Enclave key that needs Touch ID for each use. The daemon enrolls the key's public half with administrator authentication (SR-8), and replacing it needs the enrolled key's signature or administrator authentication. | P0 | CLI tests: first enrollment and replacement succeed with administrator authentication, a replacement signed by the enrolled key succeeds, an enrollment with neither is rejected, and a decision without a valid signature is rejected. |
| FR-CLI-4 | `grapple kill <goal\|node\|run>` stops a goal, a node and its descendants, or a run, with every process in each sandbox it stops. | P0 | CLI test for each target. |
| FR-CLI-5 | `grapple logs <id> [-f]` shows a run's or node's events. | P0 | CLI test. |
| FR-CLI-6 | `grapple knowledge` queries the knowledge graph. | P3 | CLI test. |
| FR-CLI-7 | Every read command supports `--json`. Exit codes are 0 for success, 1 for runtime failure, and 2 for usage errors. | P0 | Table test over commands. |
| FR-CLI-8 | `grapple import <goal\|node\|run>` imports the work of a goal's nodes, a node, or a run per FR-EX-8. | P0 | CLI test for each target. |

## Mobile (MB)

The mobile/web client is the server-mode interface. Phase 2 mocks it up and tests it, and ADR-010 picks its form from those tests, a PWA by default. FR-MB-1 to FR-MB-8 describe the PWA.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MB-1 | The PWA opens to an inbox of gates, questions, failures, and completed goals. | P2 | Demo script. |
| FR-MB-2 | The PWA receives Web Push notifications for gates and failures. | P2 | Demo script. |
| FR-MB-3 | A focused node view shows the node, its parent, its children, a live log, and usage. | P2 | Demo script. |
| FR-MB-4 | A person can start a goal from free text or a saved template. | P2 | Demo script. |
| FR-MB-5 | A person can approve, narrow, or deny a gate, with passkey step-up authentication for high-risk grants, and stop a node or subtree. | P2 | Demo script. |
| FR-MB-6 | A full graph view is available on tablet and web. | P2 | Demo script on a tablet and in a desktop browser. |
| FR-MB-7 | Offline, the PWA shows the last known state and allows no approvals or other changes. | P2 | Demo script with the network disabled. |
| FR-MB-8 | The PWA and its API are reachable from the person's phone over Tailscale with HTTPS, with no public IP or open port. | P2 | Demo script from a phone on a cellular network. |

## Control plane and tenancy (TN)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-TN-1 | Every stored record carries a tenant ID and a workspace ID from Phase 3, even with one tenant. | P0 | Schema test. |
| FR-TN-2 | People authenticate through OIDC. Runners authenticate with a per-runner credential issued at enrollment. | P1 | Integration tests. |
| FR-TN-3 | No API call, query, or event stream returns another tenant's data. | P3 | Tenant isolation test suite. |
| FR-TN-4 | Tenants have the roles owner, member, approver, and viewer. | P3 | Authorization tests. |
| FR-TN-5 | Policy is set per tenant and per workspace, covering capability limits, budgets, auto-approval rules, and allowed harnesses and models. | P3 | Policy tests. |
| FR-TN-6 | Audit logs can be exported. | P3 | Export test. |

## Non-functional requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| NFR-1 | Grapple fails closed. If Workcell can't confirm the boundary, the run doesn't start. If the gate service, the proxy, or the policy engine is unavailable, affected runs and nodes block or stop, and pending approvals are denied. | P0 | Fault-injection tests per component. |
| NFR-2 | No acknowledged event is lost when Grapple crashes. | P0 | Crash test with a fake clock and a forced kill. |
| NFR-3 | Signal message latency meets a target set from Phase 3 measurements. | P0 | Measurement script; target TBD. |
| NFR-4 | Nodes per goal and concurrent nodes per runner meet targets set in Phase 4. | P1 | Load script; targets TBD. |
| NFR-5 | The CLI ships as a single binary for Apple Silicon macOS. | P0 | Release build check. |
| NFR-6 | `go test ./...` makes no network calls and no real model calls. Adapters, the sandbox, the gate channels, and the clock all have fakes. | P0 | CI runs with the network disabled. |
| NFR-7 | The event log and storage schema are versioned and migrate forward only. | P0 | Migration tests. |
| NFR-8 | Knowledge content from self-hosted runners stays on the runner by default. The control plane stores metadata and references. | P3 | Test: with default policy, no content bytes reach the control plane. |
| NFR-9 | The CLI, the control plane, and the runner ship for arm64 and amd64 Linux. | P1 | Release build check. |
| NFR-10 | Windows runners run under WSL2. | P3 | Release build check. |

## Security requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| SR-1 | Grapple treats any grant that adds an untrusted source, a secret beyond the harness login, egress beyond the default scope, push or publish rights, or write access outside the node's clone as high-risk (FR-GT-7). Launch scope beyond the default scope counts as such a grant (FR-RN-3). ADR-023 defines which sources count as untrusted, including responses from any egress host the person hasn't declared as trusted. | P0 | Property test over scope changes. Tests: a launch with an extra egress host fails without a signed host approval, and egress to an undeclared host is refused even with one (ADR-023). |
| SR-2 | Grapple's per-run and per-node tokens are bound to one run or node and expire when it ends. | P0 | Tests: a token stops working after its run ends, and a token from one run is rejected for another. |
| SR-3 | A node can't read events outside its scope. | P0 | MCP integration tests. |
| SR-4 | Harnesses run as a non-root user inside the sandbox. Workcell runs the guest command as root, so Grapple's launch wrapper switches to an unprivileged user before it starts the harness (ADR-020). | P0 | Sandbox test: the harness process and its tools run with a nonzero user ID. |
| SR-5 | A STRIDE threat model covers local mode before Phase 3 runs any agent, and gets updated whenever a trust boundary changes. | P0 | Document review at the end of Phase 1 and at the start of Phases 4 and 5. |
| SR-6 | An external security review finds no open critical issues before hosted multi-tenant launch. | P3 | Review report. |
| SR-7 | Grapple pins harness binaries by version and checksum. | P0 | Configuration test. |
| SR-8 | Sandboxed runs and nodes can't reach the gate channels' credentials or send decisions or commands. The gate service, signal-cli, and the default scope belong to a separate macOS user, so the person's other processes, including agents the person runs directly on the host, can't use or change them either. If fit question 8 allows, Workcell and its microVMs run under that user too. A change to the pinned Signal key needs administrator authentication on the host, e.g. a macOS authorization dialog, not a cached sudo session. Host CLI decisions also need a Touch ID signature (FR-CLI-3). The threat model records the residual risk that the person's processes can show a misleading authentication prompt. | P0 | Tests: a command from inside a sandbox fails, the signal-cli data directory and the default scope are unreadable and unwritable from the person's account, and a key re-pin without administrator authentication is rejected. |
| SR-9 | Until Phase 4, a node can use its harness credential through Workcell's proxy while it runs, and workspace data can leave through the provider API. The guest holds only a placeholder, so a node can't copy the credential out (ADR-020). Claude Code runs on a subscription token only if the maintainer's check of a real `setup-token` binding passes, and otherwise on an API key (ADR-021). Codex runs on an API key (ADR-024). Grapple limits the exposure. Each sandbox holds one credential (FR-RN-2). Runs use only the person's own repos, with no web fetch or search tools, no package registries, and no egress host the person hasn't declared as trusted (ADR-023), and a task that needs any of them doesn't run under Grapple. Once Phase 4 brokers logins on every runner, the person rotates every credential Grapple used. | P0 | Tests on the default scope: Claude Code's own web search and web fetch tools fail inside the sandbox, and so does a package install. A search of the guest's environment, arguments, and files finds the placeholder and never the credential. The Phase 4 exit shows a run whose sandbox holds no portable login, and the person records the rotation. |

## Withdrawn

These IDs stay reserved.

- **FR-HA-8**, an adapter's declaration of what its harness enforces natively. Withdrawn on 2026-12-09 because nothing used it. FR-HA-1 now carries the optional capabilities.
- **FR-GC-2**, a Telegram bot channel. Withdrawn on 2026-12-09 when Signal became the first phone channel (FR-GC-4).
- **BL-1 to BL-6**, the baseline task log, the thin-wrapper reruns, and the decision records that applied fixed criteria to them. Withdrawn on 2026-12-11 when the plan dropped measurement before building.
- **FR-MB-9**, a passkey approval page served from the Mac. Withdrawn on 2026-12-11 with the measurement that decided whether to build it. The server-mode client approves high-risk grants with passkey step-up (FR-MB-5).

## Out of scope

The non-goals in [vision.md](vision.md#non-goals) are out of scope. They cover agent reasoning frameworks, model hosting, code editing on the phone, and general non-agent workflows.
