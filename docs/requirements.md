# Grapple requirements

- Status: Draft
- Updated: 2026-12-09
- Related: [vision.md](vision.md), [plan.md](plan.md)

## Conventions

- **IDs.** `BL-<n>` for baseline measurement, `FR-<area>-<n>` for functional requirements, `NFR-<n>` for non-functional, and `SR-<n>` for security. IDs never get reused. Withdrawn IDs are listed at the end.
- **Priority.**
  - P0 is needed for plan Phase 1, the baseline and thin wrapper, which runs on the maintainer's Mac with the `claude` and `codex` CLIs on personal subscriptions.
  - P1 is needed for Phases 2 and 3, which start only if the Phase 1 decision record says "continue".
  - P2 is needed for Phase 4 or later, which start only if the proof-of-concept decision record says "continue".
- **Acceptance.** Each requirement names the automated test, scripted demo, or log check that shows it holds.
- **Scope.** Requirements describe behavior, not implementation. ADRs in [plan.md](plan.md#decisions-to-record) hold the mechanisms. Terms follow the core concepts table in [vision.md](vision.md#core-concepts).
- **Numbers.** Performance and scale targets are left as TBD until a phase measures them. The plan names the phase that sets each one.

## Baseline (BL)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| BL-1 | The Phase 1 and proof-of-concept decision criteria in plan.md stay fixed from the first 1a entry until the decision record that applies them. A change to either set restarts the 1a window. | P0 | Git history shows no change to the criteria between the first 1a entry and each decision record. |
| BL-2 | 1a logs every agent task in its window against the template in `docs/baseline/`. Each entry records the task, the harnesses and vendor features used, hands-on minutes, whether the person accepted the result, usage-limit hits, Workcell's egress denies from its audit records, and whether SR-9 would allow the task under Grapple. Each qualifying unmet need records its category, the vendor feature tried, why it fell short, the minutes it cost, whether a vendor feature that works only on the host would have covered it, and for approvals whether the person was at the desk and whether FR-GT-7 makes the grant high-risk. A task left out, or one Workcell can't run, gets a skipped entry with a reason. | P0 | A script checks that every entry and every need has every field. |
| BL-3 | 1a runs every task in Workcell with the vendor setup listed in plan Phase 1a. Each entry records which parts of the setup were in use. | P0 | The BL-2 script checks the setup field. |
| BL-4 | 1b reruns the five most recent 1a tasks that had a need in category B or C and that SR-9 allows under Grapple, or all of them if there are fewer than five, and logs the reruns with the BL-2 fields. | P0 | A script checks the rerun selection against the 1a log, then runs the BL-2 checks on the 1b entries. |
| BL-5 | Each decision record applies its criteria from plan.md to the logs, shows the count and minutes behind each rule, reports how many counted needs a host-only vendor feature would have covered, answers the Workcell fit questions where the record is the Phase 1 one, and names one outcome. | P0 | A script reproduces the record's counts and minutes from the logs, applies the ordered rules to them and the fit answers, and gets the record's outcome, or Stop where the record shows an override. |
| BL-6 | Phase 3 logs every task over the two weeks after its reruns with the BL-2 fields. Each entry also records whether the task needed work to go on while the Mac was off or on another host, and whether a vendor product the person uses, e.g. Claude Code on the web, Codex cloud, or GitHub Agent HQ, served that need. | P1 | The BL-2 script, extended to check the two extra fields. |

## Run (RN)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-RN-1 | `grapple run --agent claude\|codex` starts one harness session in its own Workcell sandbox, on its own clone (FR-EX-7). In Phase 1, Grapple runs one sandbox at a time and refuses a launch while another run is live. | P0 | Test with a fake Workcell launcher: a second launch while a run is live fails. Phase 1 demo. |
| FR-RN-2 | Each sandbox holds at most one harness login. | P0 | Test: a run's launch configuration stages exactly one harness credential. |
| FR-RN-3 | A run's scope (mounts, egress hosts, and staged inputs) is fixed at launch and doesn't change while the run is live. In Phase 1, every run uses the default scope, and Grapple refuses any other scope. | P0 | Tests: a Phase 1 launch with an extra egress host, mount, or staged input fails, and a scope change for a live run fails. |
| FR-RN-4 | Each run writes an event log with its launch scope, the commands it received from gate channels, Workcell's audit records for the session, its exit status, and the usage the harness reported, marked as harness-reported. | P0 | Event-log test. |
| FR-RN-5 | Grapple checks Workcell's planned launch settings before a run starts and the launch summary as it starts. It refuses or stops the run if either shows strict mode off, the egress proxy off, the firewall not applied, a writable container, a Colima profile other than Grapple's, or a launch scope other than the run's. Where Workcell allows, Grapple holds back the task prompt until the launch-summary check passes. Otherwise the event log records the time between launch and the check. The event log records each check. | P0 | Fault-injection tests with a fake Workcell that reports each mismatch in turn, before launch and in the launch summary. |
| FR-RN-6 | Signal tells the person when a run starts, ends, fails, or hits a usage limit. A person stops a run with a quote-reply to its start message (FR-GC-4). | P0 | Integration test against a fake signal-cli. Phase 1 demo from a phone. |

## Graph and scope (GR)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GR-1 | A goal creates a root node whose scope comes from the person, a scope file, or workspace policy. | P1 | CLI test: `grapple run` with a scope file creates a root node with that scope. |
| FR-GR-2 | A running node can spawn child nodes. Each child records a `spawned` edge to its parent. | P1 | Fake-adapter test: a scripted agent spawns two children, and the graph has both edges. |
| FR-GR-3 | Grapple rejects a spawn whose requested capabilities aren't a subset of the parent's current capabilities. | P1 | Property test over random capability sets and spawn chains. |
| FR-GR-4 | A child's budget is reserved from the parent's remaining budget, so fan-out can't spend more than the root was given. | P2 | Property test over random spawn trees and per-turn usage streams. |
| FR-GR-5 | A child's deadline is no later than its parent's. A node expires when its deadline passes. When a node ends in any state, Grapple stops every descendant that hasn't ended, including pending and waiting ones, and admits no new spawn or resume under it. | P1 | Tests with a fake clock and concurrent spawns: after a parent ends, no descendant runs or starts. |
| FR-GR-6 | A node can declare `depends-on` edges and waits until its dependencies complete. Grapple rejects edges that would create a cycle. A dependency that ends in any state other than `completed` fails its dependents with a reason. | P2 | Unit tests for ordering, cycle rejection, and failure propagation. |
| FR-GR-7 | Policy can cap children per node and depth per graph. | P2 | Test: a spawn past either cap is rejected with a reason. |
| FR-GR-8 | When a child ends, its unspent reserved budget returns to the parent. | P2 | Property test as in FR-GR-4, including returns. |
| FR-GR-9 | Budgets count turns, tokens, and tool calls per goal, with a cap per node. Grapple starts a turn only while the goal and the node are under their caps. Concurrent turns can overshoot a cap by at most the turns in progress, and Grapple records the overshoot. Built only if the Phase 1 decision record calls for budgets. | P1 | Fake-adapter test with concurrent turns that cross a cap. |
| FR-GR-10 | A node waits on its children or a gate by ending its turn. If the agent keeps working after `wait`, Grapple ends the turn itself (ADR-017). | P1 | Fake-adapter test with an agent that ignores `wait`. Phase 2 demo with Claude Code. |
| FR-GR-11 | A waiting node can have several blockers at once. Grapple resumes it only after its harness process has exited and every blocker has resolved. | P1 | Fake-adapter test with a child and a gate pending together, resolved in both orders. |
| FR-GR-12 | At most one invocation of a node's session runs at a time, including across Grapple restarts. | P1 | Crash test: restart Grapple while a node runs, and no second invocation starts. |

## Lifecycle (LC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-LC-1 | Node states are `pending`, `running`, `waiting`, `interrupted`, `completed`, `failed`, `expired`, and `killed`. Every transition is an event. Illegal transitions are rejected. | P1 | Table test over the transition matrix. |
| FR-LC-2 | A person can stop a node and its subtree with `grapple kill`. | P1 | CLI test: `grapple kill` on a subtree. |
| FR-LC-3 | A goal resumes after Grapple restarts. Completed nodes don't rerun. | P1 | Crash test: kill Grapple mid-goal, restart it, and check the final graph and that no completed node reran. |
| FR-LC-4 | A person can suspend and resume a node where the adapter supports it. | P2 | Adapter test. |
| FR-LC-5 | A person can retry a failed or interrupted node with the same scope or a narrower one. A retry starts a new session from the node's recorded inputs and tells the agent that the earlier attempt may have changed the clone. Children the earlier attempt spawned stay in the graph. | P1 | CLI test. |
| FR-LC-6 | When a harness process ends without a recorded turn end, or Grapple restarts while it runs, the node moves to `interrupted`. A node that had recorded a wait stays `waiting` instead. Grapple never resumes an interrupted node on its own, and its descendants keep their states. | P1 | Crash test with a fake adapter. |

## Harness adapters (HA)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-HA-1 | Adapters implement one Go runtime interface. Every adapter can start a node with a scope and an account, stream events, and stop. The optional capabilities are per-turn usage, session resume, and a per-tool-call decision hook, and each adapter declares which ones it supports. Only adapters with session resume can spawn or wait. CLI and direct-API adapters implement the same interface. | P1 | Interface tests against the fake adapter. Test: a spawn from an adapter without session resume is rejected. |
| FR-HA-2 | A fake adapter runs scripted agent behavior for tests, including spawns, tool use, capability requests, waits, ignored waits, failures, and crashes. | P1 | Used by Phase 2 tests. |
| FR-HA-3 | A Claude Code adapter declares per-turn usage and session resume. It declares the per-tool-call decision hook only where the sandbox lets Grapple install a hook, which Workcell doesn't offer today. | P1 | Adapter tests with recorded `claude` stream-json output. If the adapter declares the hook, a Phase 2 demo shows Grapple denying an out-of-scope tool call while Claude Code's own permissions allow everything. |
| FR-HA-4 | A direct-API adapter runs models through provider APIs with the caller's API key, behind the same runtime interface, with every optional capability. ADR-014 picks between a vendor agent SDK in a sidecar process and a minimal Go loop. | P2 | Adapter tests. |
| FR-HA-5 | A Codex adapter runs `codex exec --json` with per-turn usage and session resume, without a decision hook. Built only if the Phase 1 decision record includes cross-vendor nodes. | P1 | Adapter tests with recorded `codex exec --json` output. Phase 2 demo. |
| FR-HA-6 | A generic adapter runs any CLI agent that takes a prompt and writes a result to stdout or a file. It declares no optional capabilities, so it can't spawn or wait. | P2 | Adapter test with a stub CLI. |
| FR-HA-7 | An adapter conformance suite checks every adapter for lifecycle, usage reporting, and its declared capabilities, once a third adapter exists. | P2 | The suite runs in CI with fakes. Live runs are manual. |

## Accounts (AC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-AC-1 | Every adapter runs under a named account, a CLI login or an API key. Each account has a concurrency cap, and Grapple queues nodes beyond it. A waiting node holds no slot. | P1 | Scheduler test: parents that wait on queued children don't deadlock a goal. |
| FR-AC-2 | When a CLI reports a usage or rate limit, Grapple holds every new turn on that account until the reset time the CLI reports, or until a backoff ends when it reports none. The node that hit the limit moves to `waiting`. | P1 | Scheduler test with a scripted limit error and other nodes queued on the same account. |
| FR-AC-3 | Each run and node records the account it ran under and how that account's credential reached the sandbox, e.g. a staged file. | P0 | Event-log test. |

## Grapple MCP server (MCP)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MCP-1 | Each node gets an MCP endpoint exposing `spawn`, `wait`, `request_capability`, and `report_result`, filtered by the node's scope. The endpoint reaches the harness through Workcell's reviewed inputs. | P1 | Integration test per tool, including out-of-scope calls. |
| FR-MCP-2 | MCP calls authenticate with a per-node token. A node can't act as another node. | P1 | Test: a token from node A is rejected on node B's endpoint. |
| FR-MCP-3 | Third-party MCP servers are reached through Grapple, which checks each call against scope and records it. | P2 | Test: an out-of-scope third-party tool call is denied and logged. |
| FR-MCP-4 | The MCP endpoint adds `add_fact`, `link`, and `query_knowledge`, if the knowledge graph gets built. | P2 | Integration test per tool. |

## Knowledge graph (KG)

The knowledge graph gets built only if a phase shows the need.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-KG-1 | Nodes add facts and artifacts with a type, content or a content reference, and a source. | P2 | MCP integration test. |
| FR-KG-2 | Every knowledge item links to the node that produced it. Reads are recorded as edges. | P2 | Test: query provenance for an item and get the producing node and every reader. |
| FR-KG-3 | Knowledge from untrusted sources is tainted. Items produced by a node that read tainted knowledge are also tainted. | P2 | Property test for taint propagation. |
| FR-KG-4 | Knowledge lives in namespaces with separate read and write capabilities. | P2 | Test: a write without the namespace capability is denied. |
| FR-KG-5 | A workspace's knowledge graph persists across goals. | P2 | Test: a second goal reads a fact the first goal wrote. |
| FR-KG-6 | A person can pin, edit, or delete knowledge items. Each change is an event. | P2 | CLI test. |
| FR-KG-7 | Stale knowledge can be expired or summarized by policy. | P2 | TBD. |
| FR-KG-8 | Knowledge supports search beyond exact lookup. | P2 | TBD. |

## Gates and approvals (GT)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GT-1 | `request_capability` records a gate on the requesting node. The node waits (FR-GR-10), and Grapple resumes it with the decision. Each node has a cap on gate requests per hour, and requests past it are denied. | P1 | Fake-adapter tests, including the rate cap. |
| FR-GT-2 | A person resolves a low-risk gate with approve or deny from any gate channel, or with approve with narrower scope from the host CLI. | P1 | CLI test. Signal channel test. |
| FR-GT-3 | An approved grant attaches only to the requesting node and its future children. It never exceeds the scope of the person or policy that approved it. | P1 | Property test. |
| FR-GT-4 | Policy can resolve gates automatically by rule. | P2 | Policy test cases. |
| FR-GT-5 | A node can ask a person a question through a gate. | P2 | Fake-adapter test. |
| FR-GT-6 | An unresolved gate expires after a policy-set time and resolves as denied. | P1 | Test with a fake clock. |
| FR-GT-7 | High-risk grants are secrets, new egress hosts, push or publish rights, and any grant SR-1 marks. Only the host CLI with its Touch ID signature (FR-CLI-3), the passkey page if Phase 3 builds it (FR-MB-9), or the Phase 5 phone client with passkey step-up (FR-MB-5) approves one. Signal shows high-risk gates but can't approve them. | P1 | Tests: a Signal approval of a high-risk gate is rejected, and a host approval without the presence proof is rejected. |

## Gate channels (GC)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-GC-1 | Gates and run notices reach people through a gate-channel interface. A channel shows the details and returns decisions and commands. The proof of concept has two channels, the host CLI and Signal (FR-GC-4). | P0 | Interface test with a fake channel. |
| FR-GC-3 | A decision or command applies only to the gate or run it names, only while that gate is pending or that run is live, and only once, whichever channel it arrives through. | P0 | Test: a repeated or late decision or command is rejected. |
| FR-GC-4 | A Signal channel runs signal-cli on the host under the gate service's macOS user, with its own phone number and a registration lock. Each message that accepts a reply carries a single-use code, which Grapple records before it sends the message. Grapple accepts a decision or command only as a quote-reply to that message, carrying its code, from the approver's primary device, under the identity key pinned at setup. After that key changes, the channel accepts nothing until the person reruns Signal setup on the host with administrator authentication (SR-8). Setup requires a registration lock on the approver's account and a safety-number check between the phone and the bot. | P0 | Integration test against a fake signal-cli JSON-RPC server: replies from a linked device, with a reused code, quoting another message, or after a key change are rejected. Setup checklist in the 1b threat model. |
| FR-GC-5 | Messages show text Grapple generated apart from text the agent wrote. Grapple never truncates its own text, such as a grant or a command. It removes control and bidirectional characters from agent text, collapses its newlines, and cuts it to a fixed length with a marker. | P0 | Unit tests for the sanitizing. |

## Execution and sandbox (EX)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-EX-1 | Each run or node runs in its own sandbox with only the mounts its scope allows. | P0 | Test: a read outside the mounts fails inside the sandbox. |
| FR-EX-2 | Network enforcement, not a proxy setting, limits egress to hosts in scope. DNS goes through the proxy, and link-local addresses are unreachable. | P0 | Test from inside the sandbox with proxy variables unset: direct connections to an out-of-scope host and to `169.254.169.254` both fail. |
| FR-EX-3 | The sandbox backend sits behind an interface. Phase 1 calls Workcell directly. | P1 | Interface tests against a fake backend and Workcell. |
| FR-EX-4 | Runners connect out to the control plane. Self-hosted runners open no inbound ports. | P2 | Deployment test. |
| FR-EX-5 | Grapple offers hosted runners. | P2 | TBD. |
| FR-EX-6 | Runners carry labels (GPU, installed harnesses, repo access), and node placement uses them. | P2 | Scheduler test. |
| FR-EX-7 | Each run or node works on its own clone of a repo the host owns, on a new branch, never on the person's working checkout. Sandboxes hold no push credentials. If the daemon's user runs Workcell (fit question 8), it owns the host-owned repos and takes the person's work in as a git bundle, never running git in a repo the person's account owns. | P0 | Test: the sandbox mounts only the clone and its staged inputs, and a push from inside it fails for lack of credentials. |
| FR-EX-8 | Work leaves the sandbox only as a git bundle made inside it. `grapple import` fetches the bundle into the host-owned repo with object checks on, into a ref namespace for that run. It lists changed files that run code or steer agents, such as CI workflows, build and package scripts, git hooks and config, `.gitmodules`, `.gitattributes`, `.envrc`, and agent instruction and settings files. Grapple runs no git command on the host against a repo a node wrote. | P0 | Test: a run whose clone has a planted hook and `core.fsmonitor` setting imports without running either, and the import lists the flagged files. |
| FR-EX-9 | When a node waits, Grapple stops its sandbox and every process in it and releases its account slot. Resume starts a new sandbox from the node's current scope, with a new node token. | P1 | Tests: a waiting node has no live processes, and a scope narrowed during the wait applies on resume. |
| FR-EX-10 | Grapple treats harness session state as untrusted. Each node's session state lives apart from its login and the harness settings, and the settings are read-only to the node. | P1 | Test: a write to the harness settings from inside the sandbox fails. |

## Credentials (CR)

During the proof of concept, each sandbox gets one harness login, staged by Workcell, which keeps OAuth logins inside the sandbox. SR-9 states the accepted risk and its limits. The requirements below apply from Phase 4.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CR-1 | Credentials reach a node only through the credential broker. Each credential is scoped to one node and expires when the node ends. | P2 | Test: a credential stops working after its node ends. |
| FR-CR-2 | Where a provider accepts header-based auth, the egress proxy adds the credential, so it never enters the sandbox. This covers OAuth logins as well as API keys; Workcell does it for API keys today. Where a provider allows neither, the broker issues the shortest-lived credential available and records the exposure. | P2 | Tests: no credential for a header-auth provider appears in the sandbox environment or filesystem, and an exposed fallback credential is recorded on the node. |
| FR-CR-3 | Each tenant has a vault. Tenants can bring their own provider keys. | P2 | Isolation tests. |

## Observability (OB)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-OB-1 | Every state change, spawn, grant, denial, and reported tool call is an event carrying the node, time, and actor. Events that come from a harness are marked as harness-reported. | P1 | Event-log test per event type. |
| FR-OB-2 | Usage is tracked per node and per turn and rolled up per subtree and per goal, marked as harness-reported. Cost appears only where an adapter reports one. | P1 | Test with scripted usage. |
| FR-OB-3 | Clients get a live event stream. | P2 | Integration test. |
| FR-OB-4 | Events export as OpenTelemetry using the GenAI semantic conventions. | P2 | Export test against a local collector. |
| FR-OB-5 | A person can replay a goal's event history and diff two runs. | P2 | TBD. |
| FR-OB-6 | The event log is the record. The task graph and `grapple status` views are built from it. | P1 | Test: a graph rebuilt from the log matches the live graph, and `grapple status` shows the tree. |

## CLI

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-CLI-1 | `grapple run "<task>"` starts a run, with flags for the harness, the repo, the branch, and a scope file. | P0 | CLI test. |
| FR-CLI-2 | `grapple status` lists runs with each one's state and reported usage. | P0 | Golden-output test. |
| FR-CLI-3 | `grapple gates`, `grapple approve`, and `grapple deny` list and resolve gates. A decision from the CLI counts only with a signature from a Secure Enclave key that needs Touch ID for each use. The daemon enrolls the key's public half with administrator authentication (SR-8), and replacing it needs the enrolled key's signature or administrator authentication. | P1 | CLI tests: first enrollment and replacement succeed with administrator authentication, a replacement signed by the enrolled key succeeds, an enrollment with neither is rejected, and a decision without a valid signature is rejected. |
| FR-CLI-4 | `grapple kill <run>` stops a run and every process in its sandbox. | P0 | CLI test. |
| FR-CLI-5 | `grapple logs <id> [-f]` shows a run's or node's events. | P0 | CLI test. |
| FR-CLI-6 | `grapple knowledge` queries the knowledge graph. | P2 | CLI test. |
| FR-CLI-7 | Every read command supports `--json`. Exit codes are 0 for success, 1 for runtime failure, and 2 for usage errors. | P0 | Table test over commands. |
| FR-CLI-8 | `grapple import <run>` imports a run's work per FR-EX-8. | P0 | CLI test. |

## Mobile (MB)

After the proof of concept, ADR-010 chooses between a PWA over Tailscale and an extended chat channel. FR-MB-1 to FR-MB-8 describe the PWA option. FR-MB-9 is a single page that Phase 3 builds only if Phase 1 shows the need.

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-MB-1 | The PWA opens to an inbox of gates, questions, failures, and completed goals. | P2 | Demo script. |
| FR-MB-2 | The PWA receives Web Push notifications for gates and failures. | P2 | Demo script. |
| FR-MB-3 | A focused node view shows the node, its parent, its children, a live log, and usage. | P2 | Demo script. |
| FR-MB-4 | A person can start a goal from free text or a saved template. | P2 | Demo script. |
| FR-MB-5 | A person can approve, narrow, or deny a gate, with passkey step-up authentication for high-risk grants, and stop a node or subtree. | P2 | Demo script. |
| FR-MB-6 | A full graph view is available on tablet and web. | P2 | TBD. |
| FR-MB-7 | Offline, the PWA shows the last known state and allows no approvals or other changes. | P2 | Demo script with the network disabled. |
| FR-MB-8 | The PWA and its API are reachable from the person's phone over Tailscale with HTTPS, with no public IP or open port. | P2 | Demo script from a phone on a cellular network. |
| FR-MB-9 | A passkey-protected approval page, served over Tailscale with HTTPS, lets a person approve high-risk grants from a phone. Built only if the Phase 1 decision record calls for it. | P1 | Demo from a phone on a cellular network. API test: an approval without a passkey assertion is rejected. |

## Control plane and tenancy (TN)

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| FR-TN-1 | Every stored record carries a tenant ID and a workspace ID from Phase 2, even with one tenant. | P1 | Schema test. |
| FR-TN-2 | People authenticate through OIDC. Runners authenticate with a per-runner credential issued at enrollment. | P2 | Integration tests. |
| FR-TN-3 | No API call, query, or event stream returns another tenant's data. | P2 | Tenant isolation test suite. |
| FR-TN-4 | Tenants have the roles owner, member, approver, and viewer. | P2 | Authorization tests. |
| FR-TN-5 | Policy is set per tenant and per workspace, covering capability limits, budgets, auto-approval rules, and allowed harnesses and models. | P2 | Policy tests. |
| FR-TN-6 | Audit logs can be exported. | P2 | Export test. |

## Non-functional requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| NFR-1 | Grapple fails closed. If Workcell can't confirm the boundary, the run doesn't start. If the gate service, the proxy, or the policy engine is unavailable, affected runs and nodes block or stop, and pending approvals are denied. | P0 | Fault-injection tests per component. |
| NFR-2 | No acknowledged event is lost when Grapple crashes. | P1 | Crash test with a fake clock and a forced kill. |
| NFR-3 | Signal message latency meets a target set from Phase 1b measurements. | P0 | Measurement script; target TBD. |
| NFR-4 | Nodes per goal and concurrent nodes per runner meet targets set in Phase 4. | P2 | Load script; targets TBD. |
| NFR-5 | The CLI ships as a single binary for Apple Silicon macOS. | P0 | Release build check. |
| NFR-6 | `go test ./...` makes no network calls and no real model calls. Adapters, the sandbox, the gate channels, and the clock all have fakes. | P0 | CI runs with the network disabled. |
| NFR-7 | The event log and storage schema are versioned and migrate forward only. | P1 | Migration tests. |
| NFR-8 | Knowledge content from self-hosted runners stays on the runner by default. The control plane stores metadata and references. | P2 | Test: with default policy, no content bytes reach the control plane. |
| NFR-9 | The CLI and runner ship for Linux, and Windows runners run under WSL2. | P2 | Release build check. |

## Security requirements

| ID | Requirement | Pri | Acceptance |
| --- | --- | --- | --- |
| SR-1 | Grapple treats any grant that adds an untrusted source, a secret beyond the harness login, or egress beyond the default scope as high-risk (FR-GT-7). In Phase 1, Grapple refuses launch scope beyond the default scope (FR-RN-3). ADR-009 defines which sources count as untrusted. | P0 | Property test over scope changes. Phase 1 test: a launch with an extra egress host fails. |
| SR-2 | Grapple's per-run and per-node tokens are bound to one run or node and expire when it ends. | P1 | Tests: a token stops working after its run ends, and a token from one run is rejected for another. |
| SR-3 | A node can't read events outside its scope. | P1 | MCP integration tests. |
| SR-4 | Harnesses run as a non-root user inside the sandbox. | P0 | Sandbox test. |
| SR-5 | A STRIDE threat model covers the Phase 1b setup before 1b runs, and gets updated whenever a trust boundary changes. | P0 | Document review before 1b and at the start of each later phase. |
| SR-6 | An external security review finds no open critical issues before hosted multi-tenant launch. | P2 | Review report. |
| SR-7 | Grapple pins harness binaries by version and checksum. | P1 | Configuration test. |
| SR-8 | Sandboxed runs and nodes can't reach the gate channels' credentials or send decisions or commands. The gate service, signal-cli, and the default scope belong to a separate macOS user, so the person's other processes, including agents the person runs directly on the host, can't use or change them either. If fit question 8 allows, Workcell and Grapple's Colima profile run under that user too. A change to the pinned Signal key needs administrator authentication on the host, e.g. a macOS authorization dialog, not a cached sudo session. From Phase 2, host CLI decisions also need a Touch ID signature (FR-CLI-3). The 1b threat model records the residual risk that the person's processes can show a misleading authentication prompt. | P0 | Tests: a command from inside a sandbox fails, the signal-cli data directory and the default scope are unreadable and unwritable from the person's account, and a key re-pin without administrator authentication is rejected. |
| SR-9 | During the proof of concept, a node can use and copy its harness login, and workspace data can leave through the provider API. Grapple limits that exposure. Each sandbox holds one login (FR-RN-2). Runs use only the person's own repos, with no web fetch or search tools and no package registries, and a task that needs any of them doesn't run under Grapple. Every login used is rotated at the decision record that ends the proof of concept, and if Grapple stays in use after that, its runs move to brokered credentials (FR-CR-2). | P0 | Tests on the default scope: Claude Code's own web search and web fetch tools fail inside the sandbox, and so does a package install. The decision record that ends the proof of concept confirms the rotation, and for an outcome that keeps Grapple in use, shows a run whose sandbox holds no portable login. |

## Withdrawn

These IDs stay reserved.

- **FR-HA-8**, an adapter's declaration of what its harness enforces natively. Withdrawn on 2026-12-09 because nothing used it. FR-HA-1 now carries the optional capabilities.
- **FR-GC-2**, a Telegram bot channel. Withdrawn on 2026-12-09 when Signal became the first phone channel (FR-GC-4).

## Out of scope

The non-goals in [vision.md](vision.md#non-goals) are out of scope. They cover agent reasoning frameworks, model hosting, code editing on the phone, and general non-agent workflows.
