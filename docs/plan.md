# Grapple project plan

- Status: Draft
- Updated: 2026-12-09
- Related: [vision.md](vision.md), [requirements.md](requirements.md)

## Approach

The proof of concept tests its premise before it builds the graph engine. Each vendor already ships phone control and spend caps for its own harness (see [vision.md](vision.md#what-vendors-ship-today)), so the first question is whether the gap across vendors costs the first user enough work to justify more. Phase 1 measures that with the vendor tools and a thin wrapper, then records a decision against criteria fixed in this plan.

The plan has no dates. One maintainer builds Grapple, so phases are ordered by dependency and each one ends with something usable. Phases 1 to 3 are the proof of concept described in [vision.md](vision.md#proof-of-concept). Phases exit on automated tests or scripted demos checked into `docs/demos/`. Phases 1 and 3 also exit on a decision record in `docs/decisions/` that applies the criteria in this plan, which stay fixed from the first Phase 1 log entry (BL-1).

## Phase summary

| Phase | Outcome | Starts when | Requirement priority |
| --- | --- | --- | --- |
| 0. Foundation | Repo, gate, CI, and an ADR template | Now | None |
| 1. Baseline and boundary (POC) | A log of current practice, a thin `grapple run` in Workcell with Signal notices and stops, and a recorded decision | Phase 0 ends | P0 |
| 2. Graph core (POC) | The multi-run flows Phase 1 found, run as a graph with spawn, wait, gates, and kill | The Phase 1 decision is "continue" | P1 |
| 3. Hardening and exit (POC) | Crash recovery, retry, and the proof-of-concept decision | Phase 2 ends | P1 |
| 4. Server and runner | Remote runners with their own sandbox, brokered logins, and a durable service | The proof-of-concept decision is "continue" | P2 |
| 5. Phone client | A PWA or an extended chat channel | Phase 4 ends | P2 |
| 6. Multi-tenant and hosted | Tenancy, hosted runners, and direct-API adapters | Phase 5 ends | P2 |

## Proof-of-concept environment

| Piece | Choice | Cost |
| --- | --- | --- |
| Host | The maintainer's Apple Silicon Mac, the only host Workcell launches on | Already owned |
| Sandbox | Workcell strict mode, read-only container, in a Colima profile only Grapple uses | Free, Apache-2.0 |
| Models | `claude` and `codex` CLIs on personal subscriptions, one login per sandbox | Existing subscriptions |
| Phone | Signal through signal-cli with its own phone number, plus Remote Control where it works inside Workcell | One phone number |
| Phone to backend | None. signal-cli connects out. Tailscale only if Phase 3 builds the passkey page. | Free Personal plan |

## Phase 0: Foundation

- **Done.**
  - Repo, `build_and_test.sh` gate, and the `grapple` CLI skeleton, pushed to `main`.
  - Vision, requirements, and this plan, in draft.
- **Remaining.**
  - Fix the two gate bugs from the first Codex review, both false passes, for discovery outside a git checkout and for non-ASCII filenames.
  - Add a GitHub Actions workflow that runs the gate.
  - Add an ADR template under `docs/adr/`.
- **Exit.** CI runs the gate green on `main`.

## Phase 1: Baseline and boundary

- **Goal.** Find out whether the vendor tools plus Workcell already meet the first user's needs, and whether a thin wrapper closes the gaps, before building the graph engine.

### 1a. Baseline with vendor tools

- **Window.** Every agent task the person starts over at least three weeks, and at least 20 tasks. No task is dropped. A task left out gets a skipped entry with a reason.
- **Before 1a starts.** ADR-009 is accepted, since 1a entries classify approvals by FR-GT-7, which depends on it.
- **Where tasks run.** Every task runs in Workcell strict mode with a read-only container, because the boundary is part of what Grapple offers. The proof of concept takes the boundary as a requirement of the first user, not a hypothesis it tests, and the decision record reports how many needs a host-only feature would have covered so the person can revisit that. A task Workcell can't run at all gets a skipped entry with the reason. Vendor features that work only on the host, such as the Codex plugin for Claude Code and Codex phone access through the ChatGPT desktop app, aren't used.
- **Setup.** The best vendor setup that works inside Workcell, so current habits don't stand in for vendor limits. Each entry records which parts were in use.
  - Claude Code with Remote Control in server mode, `--spawn worktree`, and push for permission prompts, under `--agent-autonomy prompt` so prompts exist to push. Auto mode isn't available, because Workcell's prompt mode maps to Claude Code's default permission mode.
  - Codex through `codex exec` and `codex review`.
- **Log.** One entry per task in `docs/baseline/`, per BL-2. Only qualifying unmet needs count. A qualifying need names the vendor feature the person tried, why it fell short, the hands-on minutes the gap cost, and whether a vendor feature that works only on the host would have covered it. Workcell's egress-deny audit records show what the boundary blocked.

| Category | Qualifying unmet need |
| --- | --- |
| A. Phone approval | An approval needed away from the desk that the vendor tools didn't deliver. The entry records whether it was high-risk under FR-GT-7. If fit question 2 shows Remote Control doesn't work inside Workcell, the record counts the need as category E, or puts it on the documented-policy list when Workcell's documented policy is the cause. |
| B. Phone control | A start, stop, or status check needed away from the desk that the vendor tools didn't deliver. |
| C. One record | A question about what runs did across vendors that no tool could answer. |
| D. Limits | A usage-limit hit that cost work. |
| E. Workcell gap | A vendor feature that failed inside Workcell for a reason other than documented Workcell policy, or an egress deny that blocked work the task needed. Failures that Workcell documents as policy, e.g. its block on plugins, go in a separate list. |
| F. Orchestration | A cross-vendor handoff, parallel runs with separate scopes, one run waiting on another, or a stop for a group of runs, that the person wanted automated after trying the vendor feature that covers it. |

### 1b. Thin wrapper

- **Before 1b runs.** ADR-003 and ADR-007 are accepted, ADR-004, ADR-005, ADR-015, and ADR-016 record the decisions already made, and the 1b threat model is written (SR-5).
- **Deliverables.**
  - `grapple run --agent claude|codex`, one harness session in its own Workcell sandbox, on a clone of a host-owned repo, with one login and the default scope. Grapple runs one sandbox at a time, because a launch replaces the allowlist for every container in the profile. It checks Workcell's planned settings before launch and the launch summary as the run starts, and stops the run on any mismatch. When the person wants phone prompts, the run uses Remote Control on its one session, not server mode, so no other session starts in the sandbox.
  - The gate service and signal-cli under a separate macOS user, with Workcell and Grapple's Colima profile under the same user if fit question 8 allows. Signal sends run notices and accepts stop commands. If the daemon's user runs Workcell, it also owns the host-owned repos and takes the person's work in as a git bundle, never running git in a repo the person's account owns.
  - A per-run event log.
  - `grapple import`, from a git bundle into a host-owned repo, with flagged files listed.
  - `grapple status`, `logs`, and `kill`.
  - A stub MCP endpoint on the host, to answer fit question 1. It isn't a product feature. The test runs outside `grapple run`, on a throwaway repo, with the stub listening only on the Colima interface.
  - Reruns of 1a tasks per BL-4.
- **Workcell fit questions.** The decision record answers each one.
  1. Can an MCP configuration staged through Workcell's `claude_mcp` input reach a stub Grapple endpoint on the host through an allowlisted `host:port`? Phase 2 needs this.
  2. Does Remote Control work inside Workcell with `--agent-autonomy prompt`, and what egress does it need?
  3. Can two runs with different allowlists run at once, e.g. with a Colima profile per run? Workcell applies the allowlist to a whole Colima profile, and the last launch replaces the rules for every container in it. Phase 2 needs this.
  4. Can a run exclude Claude Code's web fetch and search tools, e.g. with `--tools` or `--disallowed-tools`, which Workcell allows?
  5. Can the sandbox write a git bundle to a mount the host reads?
  6. Can Grapple read Workcell's planned launch settings through `workcell --inspect`, and does the launch summary report egress enforcement before the agent gets its first prompt?
  7. Does Workcell's credential broker refuse requests to a brokered host that carry a different credential? This matters only if a run uses API-key mode.
  8. Can Workcell and Grapple's Colima profile run under the gate service's macOS user, so the person's own processes can't enter a run's container or replace its firewall?
- **Fit questions first.** Questions 4 and 6 get answered before any rerun. If either is "no", 1b stops, because SR-9 or FR-RN-5 can't hold, and the record applies the rules without reruns. If question 8 is "no", the daemon stops runs through a helper running as the person, and the 1b threat model records that the person's own processes can change a live run or block a stop.
- **Exit.**
  - Signal channel tests pass against a fake signal-cli, covering a reply from a linked device, a reused code, a reply that quotes another message, and a changed identity key.
  - Fault-injection tests: a run doesn't start, or stops at once, when Workcell reports the proxy off, the firewall not applied, a writable container, another Colima profile, or a launch scope other than the run's. A second launch fails while a run is live.
  - Demo: a Claude run sends Signal notices, a quote-reply stops a second run, `grapple import` lists flagged files, and a Codex run reviews the imported branch.
  - The Phase 1 decision record names one outcome per the criteria below.
- **Requirements.** BL-1 to BL-5, FR-RN-1 to FR-RN-6, FR-AC-3, FR-GC-1, FR-GC-3 to FR-GC-5, FR-EX-1, FR-EX-2, FR-EX-7, FR-EX-8, FR-CLI-1, FR-CLI-2, FR-CLI-4, FR-CLI-5, FR-CLI-7, FR-CLI-8, NFR-1, NFR-3, NFR-5, NFR-6, SR-1, SR-4, SR-5, SR-8, SR-9.

### Phase 1 decision criteria

- T is the larger of 3 and 15 percent of the 1a tasks, rounded up.
- W is the number of weeks in the 1a window.
- A task counts toward a category when it has at least one qualifying unmet need in that category. Continue and Wrapper count only tasks that SR-9 allows under Grapple, since Grapple has to run them again.
- Minutes are the hands-on minutes BL-2 records for qualifying needs, not for whole tasks.

The decision record applies these rules in order and takes the first that matches.

1. **Pivot to Workcell.** At least T tasks have a category E need and they outnumber the tasks with an A, B, C, D, or F need, or the 1b threat model has an open Critical or High finding that only a Workcell change can close. The gaps belong in Workcell, so the work goes there.
2. **Continue.** At least T tasks have a category F need, and those needs cost at least 60 minutes per week of the window, i.e. 60 times W. Phase 2 builds only the flows those tasks need. If fit question 1, 3, 4, 5, or 6 was answered "no", the outcome is Pivot to Workcell instead, because Phase 2 can't run without them.
3. **Wrapper is enough.** At least T tasks have a category B or C need, and those needs cost at least 30 minutes per week of the window. If fit question 4, 5, or 6 was answered "no", the outcome is Pivot to Workcell instead. Otherwise the outcome is Wrapper only if, in most of the 1b reruns, the wrapper met the B and C needs the task had in 1a, and the person accepted at most one fewer rerun result than 1a result for the same tasks. The person then documents `grapple run` and stops before Phase 2. If the reruns fall short, the outcome is Stop.
4. **Stop.** Otherwise. The record lists the needs no outcome took up, as feedback for the vendors and Workcell.

The person can override any outcome to Stop, with the reason in the record, e.g. when the build effort or the credential cost outweighs the minutes saved. No other override is allowed.

The record also reports these:

- For each rule, how many of the counted needs a host-only vendor feature would have covered. This shows how much of the outcome depends on keeping the boundary.
- The category A and D needs, which no Phase 1 outcome selects on its own, and the documented-policy list, as feedback for the vendors and Workcell.
- An estimate of the build effort for the outcome it names, next to the minutes per week that outcome saves.

When the outcome ends the proof of concept, which is every outcome but Continue, the person rotates every login used (SR-9). If the outcome keeps `grapple run` in use, its runs move to brokered credentials first. API keys through Workcell's broker bill per token and don't support Remote Control. Subscription logins need OAuth brokering in Workcell or Warden. The record names the option and its cost.

The same record decides three scoped items:

- **Budgets.** Phase 2 builds goal budgets (FR-GR-9) only if at least T tasks have a category D need.
- **Cross-vendor nodes.** Phase 2 builds the Codex adapter (FR-HA-5) only if the category F needs include work across vendors, as a handoff or as parallel runs.
- **Passkey page.** Phase 3 builds the passkey approval page (FR-MB-9) only if at least T tasks had a category A need for a high-risk approval.

## Phase 2: Graph core

Starts only if the Phase 1 decision is "continue".

- **Goal.** Grapple runs the multi-run flows from the Phase 1 category F entries as a graph of nodes, with scopes, gates, waits, and kill enforced outside the harness.
- **Before Phase 2 starts.** ADR-001, ADR-002, ADR-008, ADR-013, and ADR-017 are accepted. ADR-017 answers each question below.
- **Deliverables.**
  - Domain types for goal, node, scope, capability, and edge, with tenant and workspace IDs on stored records.
  - The event store and job queue per ADR-017, with the task graph built from the event log.
  - The runtime interface per ADR-013, a fake adapter, and the Claude Code adapter.
  - The Codex adapter, if the Phase 1 record includes cross-vendor nodes.
  - A Grapple MCP server per node with `spawn`, `wait`, `request_capability`, and `report_result`, authenticated by per-node tokens and staged through Workcell.
  - Waits and resume per ADR-017, with the sandbox stopped during a wait.
  - Accounts with concurrency caps and account-wide backoff.
  - Gates recorded on nodes, with low-risk grants resolved through Signal or the host CLI and high-risk grants through the host CLI only.
  - A Secure Enclave key, enrolled at setup, that signs every host CLI decision with Touch ID (FR-CLI-3).
  - `grapple gates`, `approve`, `deny`, and `kill` on a subtree.
  - Goal budgets, if the Phase 1 record calls for them.
- **ADR-017 questions.** These come from the Codex review of this plan's revision.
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
  - Property tests pass for capability narrowing and lifetime bounds, and for kill, so no spawn or resume is admitted under a killed subtree.
  - Fake-adapter tests pass for waits with several blockers, one invocation per session, and slot release during waits.
  - Demo: one Phase 1 category F flow runs as a graph, with a Signal gate and a subtree kill.
- **Requirements.** FR-GR-1 to FR-GR-3, FR-GR-5, FR-GR-9 to FR-GR-12, FR-LC-1, FR-LC-2, FR-HA-1 to FR-HA-3, FR-HA-5, FR-AC-1, FR-AC-2, FR-MCP-1, FR-MCP-2, FR-GT-1 to FR-GT-3, FR-GT-6, FR-GT-7, FR-EX-3, FR-EX-9, FR-EX-10, FR-OB-1, FR-OB-2, FR-OB-6, FR-CLI-3, FR-TN-1, NFR-7, SR-2, SR-3, SR-7.

## Phase 3: Hardening and exit

- **Goal.** The proof of concept survives crashes and ends with the proof-of-concept decision.
- **Deliverables.**
  - Restart recovery. Completed nodes don't rerun, and interrupted nodes wait for a person.
  - Retry of failed and interrupted nodes.
  - The passkey approval page over Tailscale, if the Phase 1 record calls for it.
  - A log of every task over the two weeks after the reruns, per BL-6.
- **Exit.**
  - Crash test: kill Grapple mid-goal and restart it. No completed node reruns, and no acknowledged event is lost.
  - Demo: the Phase 1 category F tasks run again under Grapple and get logged per BL-2.
  - The BL-6 log covers its two weeks.
  - The proof-of-concept decision record names one outcome per the criteria below.
- **Requirements.** BL-6, FR-LC-3, FR-LC-5, FR-LC-6, FR-MB-9, NFR-2.

### Proof-of-concept decision criteria

The record applies these rules in order and takes the first that matches. T is the Phase 1 value, and minutes are the hands-on minutes BL-2 records for qualifying needs.

1. **Stop.** Any of these holds.
   - The Phase 3 reruns of the category F tasks recorded more than half of the category F minutes those tasks recorded in 1a.
   - The person accepted at least two fewer rerun results than 1a results for the same tasks.
   - The threat model has an open Critical or High finding.
2. **Continue to Phase 4.** In the BL-6 log, at least T tasks needed work to go on while the Mac was off or on another host, and no vendor product the person uses, e.g. Claude Code on the web, Codex cloud, or GitHub Agent HQ, served that need.
3. **Keep local.** Otherwise. Grapple stays a local tool on brokered credentials, named with their cost as in the Phase 1 record, and work stops before Phase 4.

The person can override any outcome to Stop, with the reason in the record. Every outcome ends the proof of concept, so the person rotates every login used (SR-9).

## Phase 4: Server and runner

Starts only if the proof-of-concept decision is "continue".

- **Goal.** Goals run on hosts other than the Mac, and no sandbox holds a portable login.
- **Deliverables.**
  - Control plane and runner, with runners connecting out.
  - A sandbox for Linux runners per ADR-018. The Azure VM deferred from the proof of concept becomes the first remote runner.
  - Brokered OAuth logins per ADR-006, through Workcell or Warden, before any remote runner holds a login.
  - OIDC for people and enrollment credentials for runners.
  - OpenTelemetry export, policy caps, policy auto-resolution, question gates, the generic CLI adapter, and brokered third-party MCP.
- **Exit.**
  - Test: no provider credential appears inside a sandbox for any provider with header-based auth.
  - Test: kill the runner mid-goal, and the goal resumes without rerunning completed nodes.
  - The threat model is updated for the new trust boundaries (SR-5).
  - Load measurements set the NFR-4 targets.
- **Requirements.** FR-GR-7, FR-CR-1, FR-CR-2, FR-HA-6, FR-MCP-3, FR-GT-4, FR-GT-5, FR-EX-4, FR-EX-6, FR-OB-3, FR-OB-4, FR-TN-2, NFR-4.

## Phase 5: Phone client

- **Goal.** A person steers goals from a phone beyond what the chat channel offers.
- **Deliverables.** The client ADR-010 picks from proof-of-concept usage, a PWA over Tailscale or an extended chat channel. It covers an inbox, a focused node view, goal start, push notifications, passkey step-up approvals, and an offline read-only mode.
- **Exit.** Demo: start a goal from the phone, approve a high-risk gate with passkey step-up, and stop a subtree.
- **Requirements.** FR-MB-1 to FR-MB-5, FR-MB-7, FR-MB-8.

## Phase 6: Multi-tenant and hosted

- **Goal.** Other people and teams use Grapple safely.
- **Deliverables.**
  - Tenant isolation, roles, and per-tenant and per-workspace policy.
  - Per-tenant vaults with bring-your-own provider keys.
  - Hosted runners.
  - Direct-API adapters per ADR-014, so hosted use runs on API keys under commercial terms and budgets can count dollars.
  - Audit export.
  - A move to an `opengrapple` GitHub org, per ADR-012.
- **Exit.**
  - The tenant isolation suite passes.
  - An external security review has no open critical findings.
  - A second tenant is onboarded.
- **Requirements.** FR-TN-3 to FR-TN-6, FR-HA-4, FR-EX-5, FR-CR-3, NFR-8, SR-6.

## Later

These P2 items have no phase yet. Each one needs a phase that shows the need.

- Knowledge graph, with provenance, taint, namespaces, persistence, expiry, and search (FR-KG-1 to FR-KG-8, FR-MCP-4, FR-CLI-6).
- Budget reservation and returns (FR-GR-4, FR-GR-8).
- `depends-on` edges (FR-GR-6).
- Suspend and resume (FR-LC-4).
- An adapter conformance suite, once a third adapter exists (FR-HA-7).
- Replay and run diff (FR-OB-5).
- A full graph view on tablet and web (FR-MB-6).
- Linux CLI and runner builds, and Windows runners under WSL2 (NFR-9).
- Local models through Codex `--oss` and Ollama, with an endpoint per node instead of one shared API.
- Telegram and other chat channels.
- A2A protocol interop.

## Decisions to record

| ADR | Decision | Default | Needed by |
| --- | --- | --- | --- |
| 001 | First user and when tenancy ships | Decided: solo developer first, with tenant fields from Phase 2 | Phase 2 |
| 002 | How to represent capabilities and scope | Proposed: own Go types first, then evaluate Biscuit, UCAN, and macaroons before Phase 4 | Phase 2 |
| 003 | Event model | Proposed: an append-only event log as the record, with views built from it, and a JSONL file per run in Phase 1 | Phase 1b |
| 004 | Local process model | Decided: a local daemon (`grapple serve`) under a separate macOS user holds the gate service, signal-cli, and the default scope, and runs Workcell and Grapple's Colima profile if fit question 8 allows. The CLI talks to it. | Phase 1b |
| 005 | Sandbox backend | Decided: Workcell strict mode for the proof of concept, with a backend interface from Phase 2 | Phase 1b |
| 006 | Credential broker | Proposed: brokered OAuth logins and API keys, through Workcell's broker or Warden, with changes made in their repos | Phase 4 |
| 007 | Claude Code integration | Proposed: Phase 1b runs Claude Code through Workcell's launcher, in prompt mode with Remote Control when the person wants phone prompts. Phase 2 stages Grapple's MCP server through `claude_mcp` and resumes with `--resume`. | Phase 1b |
| 008 | Who picks a child's harness and model | Proposed: the parent proposes, and policy approves or overrides | Phase 2 |
| 009 | Trust labels and the trifecta rule | Proposed: the default scope, which sources count as untrusted, and which grants SR-1 marks high-risk. Web content, issue and PR text from other people, package registries, and output from a node that read any of them count as untrusted. | Phase 1a |
| 010 | Phone client | Proposed: a PWA over Tailscale or an extended chat channel, chosen from proof-of-concept usage | Phase 5 |
| 011 | Where knowledge content lives for self-hosted runners | Proposed: on the runner, with metadata and references in the control plane | Later |
| 012 | Module path and org move | Proposed: change the module path before the first tagged release | First tag |
| 013 | Runtime interface | Proposed: one Go interface for CLI and direct-API adapters, with required operations and declared optional capabilities | Phase 2 |
| 014 | Direct-API adapter | Proposed: a vendor agent SDK in a sidecar process, or a minimal Go loop | Phase 6 |
| 015 | Phone gate channel | Decided: Signal through signal-cli on its own number, under the daemon's macOS user, for notices and stops from Phase 1 and low-risk approvals from Phase 2. A decision or command is a quote-reply with a single-use code from the pinned primary device, and re-pinning needs administrator authentication on the host. High-risk grants go only to the host CLI, which from Phase 2 signs with a Secure Enclave key that needs Touch ID for each use. | Phase 1b |
| 016 | Run workspace and work import | Decided: a clone of a host-owned repo per run, on a new branch. Work leaves as a git bundle made inside the sandbox and is fetched into the host-owned repo. | Phase 1b |
| 017 | Wait, resume, and durable execution | Proposed: answers the Phase 2 questions above | Phase 2 |
| 018 | Remote runner sandbox | Proposed: a Linux sandbox design for remote runners, starting with the deferred Azure VM | Phase 4 |

## Risks

| Risk | Effect | Mitigation |
| --- | --- | --- |
| Vendors close the gap across harnesses. The Codex plugin for Claude Code and GitHub Agent HQ already cover parts of it. | The premise shrinks or disappears. | Each decision record checks vendor features again. Stopping or pivoting is a planned outcome. |
| A node copies its subscription login, or sends workspace data out through the provider API. | Someone uses the account from elsewhere, or private code leaks. | Accepted for the proof of concept with the limits in SR-9. Brokered credentials before Grapple stays in use after the proof of concept. |
| Workcell blocks plugins, hooks, settings files, and permission-prompt tools, and admits MCP configuration only through a reviewed input. | Grapple can't reach a harness inside the sandbox. | Phase 1 fit questions test the reviewed inputs. A "no" on a question Phase 2 needs turns Continue into Pivot to Workcell. |
| Provider terms limit subscription logins to the subscriber's own ordinary use. | The proof-of-concept setup can't be shared or hosted for others. | Keep the proof of concept to the maintainer's own subscriptions. Hosted and shared use runs on API keys through direct-API adapters (FR-HA-4). Review each provider's terms before Phase 6. |
| Anthropic resumes its paused change to how `claude -p` and Agent SDK use count against plans ([support article](https://support.claude.com/en/articles/15036540-use-the-claude-agent-sdk-with-your-claude-plan)). | Headless runs cost money or draw from separate credits. | Phase 1 runs Claude Code through Workcell's launcher, not the Agent SDK. Check the article at each decision record. |
| signal-cli is an unofficial client, and Signal's [terms](https://signal.org/legal/) bar auto-messaging and creating accounts by automated means. | Signal bans the bot number, or a server change breaks signal-cli. | One bot messaging one person, with the number registered by hand. The host CLI keeps working when Signal doesn't. Pin signal-cli and update it on a schedule. |
| Workcell launches only on Apple Silicon macOS. | The proof of concept can't run elsewhere, and remote runners need their own sandbox. | Keep the proof of concept on the Mac. ADR-018 designs a Linux sandbox in Phase 4. |
| Harness CLIs change event formats and hook behavior between releases. | Adapters break. | Pin harness versions (SR-7). Rerun adapter tests on each upgrade. |
| Subscription usage limits throttle parallel runs. | Goals stall. | Phase 1 measures limit hits (category D). Per-account concurrency caps (FR-AC-1) and account-wide backoff (FR-AC-2). |
| Approval requests come faster than the person can read them. | The person starts approving everything. | Per-node rate caps (FR-GT-1). Policy auto-resolution after the proof of concept (FR-GT-4). |
| Sandbox escape or proxy bypass. | Enforcement fails. | Fail closed (NFR-1). Keep harness permissions as defense in depth. External review before hosted launch (SR-6). |
| Warden is unfinished. | Brokered logins stall Phase 4. | ADR-006 weighs extending Workcell's broker instead. Phase 4 brokers logins before any remote runner holds one. |
| The scope is large for one maintainer. | Nothing ships. | Phase 1 is small, and each decision record can stop the project early. |

## How we work

- Run `./build_and_test.sh` before every commit, and in CI.
- Write commits in Risk-Aware Commit Notation. Get a Codex review before every push.
- Start each phase by listing its requirement IDs in an issue. End each phase with a demo script in `docs/demos/`, and end Phases 1 and 3 with a decision record in `docs/decisions/`.
- Vision covers why and what, requirements cover testable behavior, and this plan covers order. ADRs in `docs/adr/` record decisions. When a decision changes a requirement, update both in the same change.
