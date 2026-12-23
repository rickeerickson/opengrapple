# Grapple project plan

- Status: Draft
- Updated: 2026-12-23
- Related: [vision.md](vision.md), [requirements.md](requirements.md), [architecture.md](architecture.md)

## Approach

Grapple gets designed, and its experience tested with mockups, before any engine code. Phase 1 settles the design for both deployment modes. Phase 2 tests how the person uses Grapple, with CLI transcripts, Signal message mockups, and a clickable mobile/web prototype. Phase 3 builds local mode, which runs entirely on the Mac and is the proof of concept. Phase 4 splits Grapple into a control plane and runners and packages them as containers, so work can run off the Mac. Phase 5 adds an always-on server and a mobile/web client.

The finished product supports both modes (see [vision.md](vision.md#how-it-works)). Local mode stays complete on its own, and every release keeps it working (FR-DP-1). Both modes share one API and one event model (FR-DP-2), so Phase 1 designs that API for both and Phase 3 builds it.

The plan doesn't measure whether the gap across vendors costs the person enough work before building. The [risks](#risks) table records that choice.

The plan has no dates. One maintainer builds Grapple, so phases are ordered by dependency and each one ends with something usable. Each phase starts when the one before it exits, with one exception. Phase 2 started on 2026-12-20 while the last Phase 1 items wait on the maintainer, because the mockups depend on none of them. Phase 1 still exits before Phase 3 starts. Phases 1 and 2 exit on reviewed documents and mockup test notes. Later phases exit on automated tests and scripted demos checked into `docs/demos/`.

## Phase summary

| Phase | Outcome | Requirement priority | Status |
| --- | --- | --- | --- |
| 1. Design | An architecture doc with diagrams, accepted ADRs, the threat model, answers to the Workcell fit questions, CI, and an ADR template | None | Open. Fit question 8 and the threat model review remain. |
| 2. UX mockup and testing | CLI transcripts, Signal message mockups, and a clickable mobile/web prototype, tested on the person's own tasks | None | In progress. The mockups are drafted, and the person's tests remain. |
| 3. Local Grapple (POC) | Grapple on the Mac, with runs in Workcell, the graph engine, Signal, and Touch ID approvals | P0 | Not started |
| 4. Containerized | A control plane and runners in containers, a Linux runner sandbox, and brokered logins | P1 | Not started |
| 5. Mobile/web with a server | An always-on server and a mobile/web client, with local mode still complete | P2 | Not started |
| Later | Multi-tenancy, hosted runners, direct-API adapters, and the knowledge graph | P3 | Not started |

## Proof-of-concept environment

| Piece | Choice | Cost |
| --- | --- | --- |
| Host | The maintainer's Apple Silicon Mac | Already owned |
| Sandbox | Workcell v2 at `v2.0.0`, built from source, with a microVM per run (ADR-020). Phase 3a moves the pin to a commit that has Codex (ADR-024). | Free, Apache-2.0 |
| Models | The `claude` CLI on an API key, or on the maintainer's subscription if the real-token check passes, with one credential per sandbox as a Workcell placeholder (ADR-021). Codex runs on an API key (ADR-024). | API usage billed per token, or the existing Claude subscription for Claude Code |
| Phone | Signal through signal-cli with its own phone number. Remote Control waits until Workcell supports a subscription sign-in (ADR-021). | One phone number |
| Phone to backend | None. signal-cli connects out. | None |

## Phase 1: Design

- **Goal.** Settle how Grapple works in local mode and server mode before writing engine code.
- **Done.**
  - Repo, `build_and_test.sh` gate, and the `grapple` CLI skeleton, pushed to `main`.
  - Vision, requirements, and this plan, in draft.
  - Gate fixes for false passes outside a work tree and on unusual file names, with gate tests (PR #3).
  - A GitHub Actions workflow that runs the gate with pinned tool versions.
  - An ADR template and index under `docs/adr/`.
  - [architecture.md](architecture.md), with Mermaid diagrams for the parts and trust boundaries in local mode and in server mode, the node lifecycle, wait and resume, and the order of these phases.
  - Every ADR needed by Phase 3 was accepted on Workcell v1. That's 001 to 005, 007 to 009, 013, 015 to 017, and 019. Workcell's maintainer replaced v1 with v2 on 2026-12-12, and ADR-020 to ADR-022, accepted on 2026-12-14, move Grapple to it. ADR-023, on declared hosts, and ADR-024, on Codex, were accepted on 2026-12-22 and 2026-12-23.
  - [workcell-fit.md](workcell-fit.md), answering each fit question against Workcell v2, with live runs on the Mac.
  - [threat-model.md](threat-model.md), the local-mode STRIDE model with the Signal setup checklist, in draft, with no open Critical or High finding.
  - A Codex review on 2026-12-20 of the Workcell v2 changes, i.e. ADR-020 to ADR-022 and their edits to the other docs, which found no defects. The review ran after those changes merged.
- **Remaining.**
  - The fit question 8 spike, which needs the maintainer's administrator authentication. It decides whether Workcell runs under the daemon's macOS user, and closes TM-18.
  - The threat model review with the maintainer, after the question 8 spike (SR-5).
  - Not an exit item: the maintainer's check of a real `setup-token` binding, which decides whether Claude runs on the subscription or an API key (ADR-021, TM-9).
- **Deliverables.**
  - Every ADR the [decisions table](#decisions-to-record) needs by Phase 3, written up and accepted. That includes ADR-017, which answers the questions below, ADR-019, which defines the API both modes serve, and ADR-020 to ADR-022, which move the design to Workcell v2.
  - Answers to the Workcell fit questions below. [workcell-fit.md](workcell-fit.md) answers each one against Workcell v2. Live runs on 2026-12-12 confirmed questions 1, 3, 4, 5, and 6 and session resume. Question 2 is deferred until Workcell supports a subscription sign-in. Phase 3 doesn't depend on it, so the deferral is its recorded answer for the exit. Question 8 remains and needs administrator access.
  - The local-mode STRIDE threat model (SR-5), with the Signal setup checklist (FR-GC-4), reviewed with no open Critical or High finding.
- **Workcell fit questions.**
  1. Can a node's harness, with the MCP configuration Grapple gives it, reach a stub Grapple endpoint on the host? Phase 3 graphs need this.
  2. Does Remote Control work inside Workcell, and what egress does it need?
  3. Can two runs with different allowlists run at once?
  4. Can a run exclude Claude Code's web fetch and search tools, e.g. with `--tools` or `--disallowed-tools`, which Workcell allows?
  5. Can the sandbox write a git bundle that the host reads?
  6. Can Grapple read Workcell's planned launch settings before launch, and confirm the boundary before the agent gets its first prompt?
  7. Does Workcell's credential broker refuse requests to a brokered host that carry a different credential? This matters once runs use brokered credentials in Phase 4.
  8. Can Workcell run under the gate service's macOS user, so the person's own processes can't change a live run or block a stop?
- **When an answer is "no".**
  - Questions 1, 4, 5, and 6 block Phase 3, because graphs, SR-9, work import, and FR-RN-5 depend on them. Each "no" needs a Workcell change, made in the Workcell repo, or a design change recorded in an ADR, before Phase 3 starts.
  - Question 1 is "no" for reach, confirmed live. Claude Code loads the MCP config Grapple passes, but Workcell's proxy refuses every host address (I4). ADR-021 relays MCP over the run's stdin and stdout, a design change that needs no Workcell change. A declared host service in Workcell is the preferred later path.
  - Question 4 is "yes", confirmed live.
  - Question 5 is "yes" once a read-only tools cache supplies git, a design change in ADR-020.
  - Question 6 is "yes", except that Workcell records no launch summary, so Grapple sees the scope as planned, not as started. ADR-021 records that gap.
  - Session resume in a new sandbox is "yes" with no Workcell change. ADR-022 pulls the transcript and restages it.
  - Question 2 waits until Workcell supports a subscription sign-in. Phase 3 doesn't depend on it.
  - Question 3 is "yes", with a VM per run, so FR-RN-1 allows runs at once. Memory sets the limit (ADR-020).
  - Question 7 is "no", so Phase 4 needs a Workcell change before it brokers credentials.
  - On a "no" to question 8, the daemon stops runs through a helper running as the person, and the threat model records that the person's own processes can change a live run or block a stop.
- **ADR-017 questions.** These come from the Codex review of an earlier revision of this plan. [ADR-017](adr/017-wait-resume-durable-execution.md), now superseded, answered each one for Workcell v1. [ADR-022](adr/022-wait-resume-durable-execution-workcell-v2.md), accepted, gives the Workcell v2 answers to questions 3, 4, 5, 9, and 11.
  1. Whether to build durable execution on SQLite with a job queue or on Temporal.
  2. How Grapple ends a turn when the agent keeps working after `wait`. A hook can block a tool call, but the harness can keep going.
  3. The order of wait registration, process exit, and session-state flush, and recovery when Grapple has recorded a wait but the CLI's session state is incomplete.
  4. The crash window between process launch and the launch record, and how Grapple stops a process that survived a restart.
  5. When a node counts as stopped, given native subagents, nested CLIs, and background tools.
  6. How kill and expiry are ordered against spawn admission and queued resumes.
  7. How a gate decision binds to the grant version, the node's state, and its remaining blockers.
  8. The `interrupted` transitions, and which state takes precedence when a wait was already recorded.
  9. What resume needs besides the transcript, e.g. working-directory identity, other session state, and unfinished tool calls.
  10. What happens to a node's native subagents when a gate pauses it.
  11. Whether Workcell can keep session state apart from the staged login, and what Grapple checks in session state before resume, given that a node can edit that state during its own turn.
- **Exit.**
  - CI runs the gate green on `main`.
  - The architecture doc and every ADR needed by Phase 3 are merged after a Codex review.
  - Every fit question has a recorded answer, and each "no" that blocks Phase 3 has its Workcell change or ADR.
  - The threat model has no open Critical or High finding.

## Phase 2: UX mockup and testing

- **Goal.** Test how the person starts, watches, steers, and stops work in both modes before building either, so the API in ADR-019 serves what each interface needs.
- **Status.** Started on 2026-12-20, while Phase 1's last items wait on the maintainer. The mockups are drafted, and the person's tests haven't run.
- **Done.**
  - [docs/ux/README.md](ux/README.md), with the conventions, the canned data every mockup shares, the flows F1 to F11, and 16 design questions that came up while drafting.
  - CLI transcripts for F1 to F10 in [docs/ux/cli/](ux/cli/README.md).
  - Signal message mockups in [docs/ux/signal/](ux/signal/README.md), covering setup, run notices, both gate kinds, a stop, and every rejected reply.
  - The clickable prototype in [docs/ux/web/](ux/web/README.md), covering every screen in the deliverables below.
  - The test protocol and note template in [docs/ux/tests/](ux/tests/README.md).
  - [api-coverage.md](ux/api-coverage.md), which maps every mocked command and screen to a resource in ADR-019's form and names four gaps. The largest is G1, how the daemon checks administrator authentication.
  - [ADR-010](adr/010-mobile-web-client.md), proposed, for the tests to confirm or change.
  - [ADR-023](adr/023-trust-labels-and-declared-hosts.md), accepted on 2026-12-22, which answers design question D2 for the high-risk gate in F6.
- **Remaining.**
  - The maintainer walks every flow and writes its note.
  - Each finding is fixed in the mockups and docs or deferred with a reason, and ADR-010 gets the results.
  - A Phase 2 issue lists the deliverables and requirement IDs, per [How we work](#how-we-work).
- **Deliverables.**
  - CLI transcripts in `docs/ux/cli/`. Each is a scripted session with exact output, covering `run`, `status`, `logs`, `gates`, `approve` with Touch ID, `deny`, `kill`, `import`, and a goal that waits and resumes, with error cases.
  - Signal message mockups in `docs/ux/signal/`, for run notices, a low-risk gate, a high-risk gate that Signal shows but can't approve, a stop, a rejected reply, and setup.
  - A clickable mobile/web prototype in `docs/ux/web/`, as static pages with canned data. It covers the inbox, the focused node view, the graph view, goal start, a gate approval with passkey step-up, a subtree stop, and the offline read-only mode.
  - Test notes in `docs/ux/tests/`. The person walks through every flow in both modes, with tasks taken from their own recent agent work. Each note records the flow, the task, what was confusing or missing, and the change it led to.
  - ADR-010 updated with what the tests showed about the client's form.
- **Exit.**
  - Every CLI command and Signal message in a P0 requirement, and every FR-MB requirement, has a mockup.
  - Every flow has test notes, and each finding is fixed in the mockups and the docs or deferred with a reason.
  - The API in ADR-019 serves every mocked command and screen.

## Phase 3: Local Grapple

- **Goal.** Grapple runs cross-vendor work on the Mac as a graph of nodes, each in its own Workcell sandbox, with one record across harnesses. Signal carries notices, stops, and low-risk approvals, and only the host CLI with Touch ID approves high-risk grants. This is the proof of concept.
- **Before Phase 3 starts.** Phases 1 and 2 have exited.
- **Order.** Three steps, each with its own exit, so single runs work before the graph does.

### 3a. Runs

- **Deliverables.**
  - `grapple run --agent claude|codex`, one harness session in its own Workcell microVM, on a clone of a host-owned repo, with one credential and the default scope. Runs at once each get their own VM and allowlist (ADR-020). Grapple checks Workcell's planned scope with `workcell explain` before launch, refuses the run on any mismatch, and holds the task prompt until the live session's audit log verifies (FR-RN-5). Phone prompts through Remote Control wait until Workcell supports a subscription sign-in (ADR-021). Once they work, a run uses Remote Control on its one session, not server mode, so no other session starts in the sandbox.
  - The daemon, `grapple serve`, under a separate macOS user, with the gate service and signal-cli, and with Workcell if fit question 8 allows. If the daemon's user runs Workcell, it also owns the host-owned repos and takes the person's work in as a git bundle, never running git in a repo the person's account owns.
  - The local API between the CLI and the daemon, per ADR-019.
  - The Workcell pin moved to a commit that has Codex, with the live fit checks repeated on it (ADR-024).
  - Setup that builds the pinned Workcell, fetches its kernel and root image by digest, installs the Claude Code and Codex layers, and fills the read-only tools cache (ADR-020).
  - A per-run event log, per ADR-003.
  - `grapple import`, from a git bundle into a host-owned repo, with flagged files listed.
  - `grapple status`, `logs`, and `kill`.
  - Signal notices and stop commands.
- **Exit.**
  - Signal channel tests pass against a fake signal-cli, covering a reply from a linked device, a reused code, a reply that quotes another message, and a changed identity key.
  - Fault-injection tests: a run doesn't start when `workcell explain` shows a live workspace instead of a copy, a cache, host, port, or secret binding outside the run's scope, or a policy file other than the run's. The prompt isn't sent when `workcell verify` fails on the live session, and a run whose log fails `verify` after it stops isn't offered for import.
  - Sandbox tests on the Mac against the pinned Workcell: a read outside the workspace copy fails, a connection outside the allowlist fails, the guest holds no credential bytes, and an edited audit log fails `verify` (ADR-020).
  - Signal latency is measured, and NFR-3's target is set from it.
  - Demo: a Claude run sends Signal notices, a quote-reply stops a later run, `grapple import` lists flagged files, and a Codex run reviews the imported branch.
- **Requirements.** FR-RN-1 to FR-RN-6, FR-DP-1, FR-DP-2, FR-AC-3, FR-GC-1, FR-GC-3 to FR-GC-6, FR-EX-1, FR-EX-2, FR-EX-7, FR-EX-8, FR-CLI-1, FR-CLI-2, FR-CLI-4, FR-CLI-5, FR-CLI-7, FR-CLI-8, NFR-1, NFR-3, NFR-5, NFR-6, SR-1, SR-4, SR-5, SR-8, SR-9.

### 3b. Graph

- **Goal.** The multi-run flows the person chains by hand in 3a run as a graph, with scopes, gates, waits, and kill enforced outside the harness.
- **Deliverables.**
  - Domain types for goal, node, scope, capability, and edge, with tenant and workspace IDs on stored records.
  - The event store and job queue per ADR-017, with the task graph built from the event log.
  - The runtime interface per ADR-013, a fake adapter, the Claude Code adapter, and the Codex adapter.
  - A Grapple MCP server per node with `spawn`, `wait`, `request_capability`, and `report_result`, reached over each run's stdio relay and authenticated by per-node tokens (ADR-021).
  - Waits and resume per ADR-017, as ADR-022 updates it for Workcell v2, with the sandbox stopped during a wait.
  - Accounts with concurrency caps and account-wide backoff.
  - Goal budgets with a cap per node.
  - Gates recorded on nodes, with low-risk grants resolved through Signal or the host CLI and high-risk grants through the host CLI only.
  - A Secure Enclave key, enrolled at setup, that signs every host CLI decision with Touch ID (FR-CLI-3).
  - `grapple gates`, `approve`, `deny`, and `kill` on a subtree.
- **Exit.**
  - Property tests pass for capability narrowing and lifetime bounds, and for kill, so no spawn or resume is admitted under a killed subtree.
  - Fake-adapter tests pass for waits with several blockers, one invocation per session, and slot release during waits.
  - Demo: a goal runs a Claude node and a Codex node it spawned, with a wait, a gate resolved over Signal, and a subtree kill.
- **Requirements.** FR-GR-1 to FR-GR-3, FR-GR-5, FR-GR-9 to FR-GR-13, FR-LC-1, FR-LC-2, FR-HA-1 to FR-HA-3, FR-HA-5, FR-AC-1, FR-AC-2, FR-MCP-1, FR-MCP-2, FR-GT-1 to FR-GT-3, FR-GT-6, FR-GT-7, FR-EX-3, FR-EX-9, FR-EX-10, FR-OB-1, FR-OB-2, FR-OB-6, FR-CLI-3, FR-TN-1, NFR-7, SR-2, SR-3, SR-7.

### 3c. Hardening

- **Deliverables.**
  - Restart recovery. Completed nodes don't rerun, and interrupted nodes wait for a person.
  - Retry of failed and interrupted nodes.
- **Exit.**
  - Crash test: kill Grapple mid-goal and restart it. No completed node reruns, and no acknowledged event is lost.
  - Demo: a goal survives a Grapple restart and completes, and `grapple logs` shows the restart.
- **Requirements.** FR-LC-3, FR-LC-5, FR-LC-6, NFR-2.

When 3c exits, the proof of concept is done and local mode is complete. Sandboxes hold only Workcell placeholders for their credentials, and SR-9's limits apply until Phase 4.

## Phase 4: Containerized

- **Goal.** Grapple runs work off the Mac. The control plane and a Linux runner run as containers, and no sandbox holds a portable login.
- **Before Phase 4 starts.** ADR-006 and ADR-018 are accepted, and ADR-002's evaluation of Biscuit, UCAN, and macaroons is recorded.
- **Deliverables.**
  - Grapple split into a control plane and runners, per ADR-019. In local mode, one native daemon still runs both on the Mac (FR-DP-1).
  - Container images for the control plane and the Linux runner, built in CI for arm64 and amd64.
  - Server mode, with the control plane in a container on a host the person picks and runners connecting out to it over Tailscale.
  - A sandbox for Linux runners per ADR-018. The Azure VM deferred from the proof of concept becomes the first remote runner.
  - Brokered OAuth logins per ADR-006, through Workcell or Warden, on every runner, the Mac included, before any remote runner holds a login. The person then rotates every login used (SR-9).
  - OIDC for people and enrollment credentials for runners.
  - Runner labels for node placement, and OpenTelemetry export.
- **Exit.**
  - Test: no provider credential appears inside a sandbox for any provider with header-based auth.
  - Test: kill a runner mid-goal, and the goal resumes without rerunning completed nodes.
  - Demo: one goal runs nodes on the Mac runner and on the Linux runner, with the control plane in a container, and the same goal runs again in local mode with no server.
  - The threat model is updated for the new trust boundaries (SR-5).
  - Load measurements set the NFR-4 targets.
- **Requirements.** FR-DP-3, FR-DP-4, FR-CR-1, FR-CR-2, FR-EX-4, FR-EX-6, FR-OB-4, FR-TN-2, NFR-4, NFR-9.

## Phase 5: Mobile/web with a server

- **Goal.** The person starts, watches, and steers goals from a phone or a browser through an always-on server. Local mode keeps working without it.
- **Before Phase 5 starts.** ADR-010 is accepted, from the Phase 2 tests.
- **Deliverables.**
  - The server-mode control plane deployed on an always-on host, with a live event stream for clients.
  - The mobile/web client ADR-010 picks, built from the Phase 2 mockups and reachable over Tailscale with HTTPS. It covers an inbox, a focused node view, a graph view, goal start, push notifications, passkey step-up approvals, subtree stops, and an offline read-only mode.
  - Question gates, so a node can ask the person something.
  - Policy that resolves gates by rule and caps children per node and depth per graph.
- **Exit.**
  - Demo: start a goal from the phone, approve a high-risk gate with passkey step-up, stop a subtree, and see the same goal in `grapple status`.
  - The local-mode suite passes with no server (FR-DP-1).
  - The threat model is updated for the client and the server (SR-5).
- **Requirements.** FR-GR-7, FR-GT-4, FR-GT-5, FR-OB-3, FR-MB-1 to FR-MB-8.

## Later

These P3 items have no phase yet. Each one needs a phase that shows the need.

- Multi-tenancy and hosting, for other people and teams.
  - Tenant isolation, roles, per-tenant and per-workspace policy, and audit export (FR-TN-3 to FR-TN-6).
  - Per-tenant vaults with bring-your-own provider keys (FR-CR-3).
  - Hosted runners (FR-EX-5), with knowledge content kept on self-hosted runners (NFR-8).
  - Direct-API adapters per ADR-014, so hosted use runs on API keys under commercial terms and budgets can count dollars (FR-HA-4).
  - An external security review before hosted launch (SR-6).
- Knowledge graph, with provenance, taint, namespaces, persistence, expiry, and search (FR-KG-1 to FR-KG-8, FR-MCP-4, FR-CLI-6).
- Budget reservation and returns (FR-GR-4, FR-GR-8).
- `depends-on` edges (FR-GR-6).
- Suspend and resume (FR-LC-4).
- A generic CLI adapter (FR-HA-6), and brokered third-party MCP servers (FR-MCP-3).
- An adapter conformance suite, once a third adapter exists (FR-HA-7).
- Replay and run diff (FR-OB-5).
- Windows runners under WSL2 (NFR-10).
- Local models through Codex `--oss` and Ollama, with an endpoint per node instead of one shared API.
- Telegram and other chat channels.
- A2A protocol interop.

## Decisions to record

| ADR | Decision | Default | Needed by |
| --- | --- | --- | --- |
| 001 | First user and when tenancy ships | Decided: solo developer first, with tenant fields from Phase 3 | Phase 3 |
| 002 | How to represent capabilities and scope | Decided: own Go types, with the harness base from policy and the delegated part checked by `Covers`. Biscuit, UCAN, and macaroons get evaluated before Phase 4. | Phase 3 |
| 003 | Event model | Decided: an append-only event log as the record, with views built from it, the same in both modes | Phase 3 |
| 004 | Local process model | Decided: a local daemon (`grapple serve`) under a separate macOS user holds the gate service, signal-cli, and the default scope, and runs Workcell and its microVMs if fit question 8 allows. The CLI talks to it. | Phase 3 |
| 005 | Sandbox backend | Decided: Workcell strict mode on the Mac, behind a backend interface, with a Linux sandbox added in Phase 4 (ADR-018). Superseded by ADR-020 for Workcell v2. | Phase 3 |
| 006 | Credential broker | Proposed: brokered OAuth logins and API keys, through Workcell's broker or Warden, with changes made in their repos | Phase 4 |
| 007 | Claude Code integration | Decided: each run is a headless foreground Workcell launch with stream-json output and web tools excluded. Grapple checks `--dry-run` before launch, the `launch` audit record and the proxy container during the run, and the signed audit chain after. Nodes reach Grapple's MCP server through a two-part Workcell change, with a file relay as the fallback. Superseded by ADR-021 for Workcell v2. | Phase 3 |
| 008 | Who picks a child's harness and model | Decided: the parent proposes, and policy approves or rejects with a reason. Grapple never substitutes a model quietly. | Phase 3 |
| 009 | Trust labels and the trifecta rule | Decided: the default scope, which sources count as untrusted, and which grants SR-1 marks high-risk. Web content, issue and PR text from other people, package registries, and output from a node that read any of them count as untrusted. Superseded by ADR-023. | Phase 3 |
| 010 | Mobile/web client | Proposed: a PWA over Tailscale, confirmed or changed by the Phase 2 tests | Phase 5 |
| 011 | Where knowledge content lives for self-hosted runners | Proposed: on the runner, with metadata and references in the control plane | Later |
| 012 | Module path and org move | Proposed: change the module path before the first tagged release | First tag |
| 013 | Runtime interface | Decided: one Go interface for CLI and direct-API adapters. The runner owns the sandbox, and adapters declare turn ends, per-turn usage, session resume, and a tool-call hook. | Phase 3 |
| 014 | Direct-API adapter | Proposed: a vendor agent SDK in a sidecar process, or a minimal Go loop | Later |
| 015 | Phone gate channel | Decided: Signal through signal-cli on its own number, under the daemon's macOS user, for notices, stops, and low-risk approvals. A decision or command is a quote-reply with a single-use code from the pinned primary device, and re-pinning needs administrator authentication on the host. In local mode, high-risk grants go only to the host CLI, which signs with a Secure Enclave key that needs Touch ID for each use. | Phase 3 |
| 016 | Run workspace and work import | Decided: a clone of a host-owned repo per run, on a new branch. Work leaves as a git bundle made inside the sandbox and is fetched into the host-owned repo. | Phase 3 |
| 017 | Wait, resume, and durable execution | Decided: SQLite in the daemon for the event log and jobs. A resumed node starts from a handoff Grapple records, and resumes its own session once a proposed Workcell change exports transcripts apart from the login. Superseded by ADR-022 for Workcell v2. | Phase 3 |
| 018 | Linux runner sandbox | Proposed: a Linux sandbox for runners, starting with the Azure VM deferred from the proof of concept | Phase 4 |
| 019 | Deployment modes and API | Decided: one `grapple` binary with a control plane and a runner, picked by subcommand. In local mode, one native daemon on the Mac runs both and serves a versioned API on a local socket. In server mode, the control plane runs as a container and serves the same API over Tailscale with HTTPS, and runners connect out to it. A local event log moves to a server by export and import. | Phase 3 |
| 020 | Sandbox backend on Workcell v2 | Decided: Workcell v2 at `v2.0.0`, built from source, with a microVM per run behind the backend interface. The guest gets a copy of the clone, a read-only tools cache, and placeholder credentials, and work comes back through `workcell pull`. Supersedes ADR-005. | Phase 3 |
| 021 | Claude Code integration on Workcell v2 | Decided: each run is one `workcell run` with Claude Code headless, the prompt on stdin, and web tools excluded. Grapple checks `workcell explain` before launch and `workcell verify` during and after. Nodes reach Grapple's MCP server over a stdio relay on the run's stdin and stdout. Supersedes ADR-007. | Phase 3 |
| 022 | Wait, resume, and durable execution on Workcell v2 | Decided: ADR-017's design on Workcell v2. Native resume pulls the transcript and restages only it, a node's work carries to its next session as its bundle, a node is stopped when its `workcell run` process exits, and crash fencing uses `workcell ls` and `workcell rm`. Supersedes ADR-017. | Phase 3 |
| 023 | Trust labels, the trifecta rule, and declared hosts | Decided: ADR-009's rules, plus one for egress hosts. A response from a host is untrusted unless the person declares that host as trusted. Egress to a declared host is still a high-risk grant. Supersedes ADR-009. | Phase 3 |
| 024 | Codex on Workcell v2 | Decided: Codex runs on an OpenAI API key from Workcell's signed Codex layer, which needs a pin newer than `v2.0.0`. A ChatGPT sign-in waits until Workcell supports one. | Phase 3 |

## Risks

| Risk | Effect | Mitigation |
| --- | --- | --- |
| The plan doesn't measure whether the gap across vendors costs the person enough work, and vendors keep closing it. The Codex plugin for Claude Code and GitHub Agent HQ already cover parts of it. | Grapple gets built for a gap that costs little or disappears. | The person chose on 2026-12-11 to build without measuring first. Phase 2 tests the flows on the person's own tasks before engine code, the vendor table in vision.md gets checked at the start of each phase, and the person can stop at any phase exit. |
| A node uses its account's credential through Workcell's proxy, or sends workspace data out through the provider API. | Usage the person didn't intend, or private code leaks. | Accepted until Phase 4, with the limits in SR-9. The guest holds only a placeholder (ADR-020), so a node can't take the credential elsewhere. Phase 3a tests that on the Mac, where Workcell's own secret test doesn't pass yet. |
| Workcell v2 is new. Its macOS gate has no passing test for I1, I5, I9, I10, I13, or I14, and its product code is at its line budget ([workcell-fit.md](workcell-fit.md#other-findings)). | A boundary Grapple relies on fails on the Mac, or a fix Grapple needs can't go upstream. | Pin `v2.0.0` and build from source (ADR-020). Phase 3a tests on the Mac the invariants Grapple relies on. Design around v2 as it is, and propose upstream changes with the lines they delete. |
| Provider terms limit subscription logins to the subscriber's own ordinary use. | Grapple on subscription logins can't be shared or hosted for others. | Keep both modes to the maintainer's own subscriptions, including a `setup-token` bound in Workcell (ADR-021). Hosted and shared use runs on API keys through direct-API adapters (FR-HA-4). Review each provider's terms before any hosted use. |
| Anthropic resumes its paused change to how `claude -p` and Agent SDK use count against plans ([support article](https://support.claude.com/en/articles/15036540-use-the-claude-agent-sdk-with-your-claude-plan)). | Headless runs cost money or draw from separate credits. | Grapple runs Claude Code's CLI inside Workcell, not the Agent SDK. Check the article at the start of each phase. |
| signal-cli is an unofficial client, and Signal's [terms](https://signal.org/legal/) bar auto-messaging and creating accounts by automated means. | Signal bans the bot number, or a server change breaks signal-cli. | One bot messaging one person, with the number registered by hand. The host CLI keeps working when Signal doesn't. Pin signal-cli and update it on a schedule. |
| Workcell's proxy refuses every host address (I4), so a node can't reach an MCP endpoint on the host over the network ([workcell-fit.md](workcell-fit.md#1-mcp-configuration-reaching-a-host-endpoint)). | Per-node MCP can't work over the network. | ADR-021 relays MCP over the run's stdin and stdout, which needs no Workcell change. A declared host service in Workcell is the preferred later path, and Grapple proposes it upstream later. |
| Workcell v2 runs sessions only on Apple Silicon macOS and on Linux amd64 with KVM. | Local mode needs a Mac, and other runners need KVM or another sandbox. | Keep local mode on the Mac. ADR-018 designs the Linux runner sandbox in Phase 4 and can weigh Workcell v2. |
| Two modes double what has to keep working. | Server-mode work breaks local mode. | One API and one event model for both (FR-DP-2), and the local-mode suite runs on every release (FR-DP-1). |
| Mockups test what the person expects, not live runs. | Phase 2 misses problems that show only with real agents. | Phase 3 demos run the same flows with real agents, and the person updates the mockups and docs when a demo disagrees with them. |
| Harness CLIs change event formats and hook behavior between releases. | Adapters break. | Pin harness versions (SR-7). Rerun adapter tests on each upgrade. |
| Subscription usage limits throttle parallel runs. | Goals stall. | Goal budgets (FR-GR-9), per-account concurrency caps (FR-AC-1), and account-wide backoff (FR-AC-2). |
| Approval requests come faster than the person can read them. | The person starts approving everything. | Per-node rate caps (FR-GT-1). Policy auto-resolution in Phase 5 (FR-GT-4). |
| Sandbox escape or proxy bypass. | Enforcement fails. | Fail closed (NFR-1). Keep harness permissions as defense in depth. External review before hosted launch (SR-6). |
| Warden is unfinished. | Brokered logins stall Phase 4. | ADR-006 weighs extending Workcell's broker instead. Phase 4 brokers logins before any remote runner holds one. |
| The scope is large for one maintainer. | Nothing ships. | Each phase ends with something usable, and local mode after Phase 3 is a complete product. The person can stop at any phase exit. |

## How we work

- Run `./build_and_test.sh` before every commit, and in CI.
- Write commits in Risk-Aware Commit Notation. Get a Codex review before every push.
- Start each phase by listing its deliverables and requirement IDs in an issue. End Phases 3 to 5 with a demo script in `docs/demos/`.
- Check the vendor table in vision.md at the start of each phase.
- Vision covers why and what, requirements cover testable behavior, the architecture doc covers how the parts fit, and this plan covers order. ADRs in `docs/adr/` record decisions. When a decision changes a requirement, update both in the same change.
