# Grapple local-mode threat model

- Status: Draft, for review at the end of Phase 1 (SR-5)
- Updated: 2026-12-11
- Scope: local mode in Phase 3, with everything on one Mac
- Related: [architecture.md](architecture.md), [vision safety model](vision.md#safety-model), [requirements](requirements.md), [workcell-fit.md](workcell-fit.md), ADR-002, ADR-004, ADR-007, ADR-009, ADR-015, ADR-016, ADR-017, ADR-019

This model covers local mode before Phase 3 runs any agent. It is reviewed again when a trust boundary changes, and at the start of Phases 4 and 5 (SR-5).

## What it protects

- **The person's code and repos.** These include the host-owned repos that runs clone, and the branches that work comes back to.
- **Harness logins.** These are portable until Phase 4 (SR-9).
- **The gate channels.** That means signal-cli's account and keys, the pinned Signal identity key, and the enrolled Touch ID key.
- **The event log.** It is the record of who did what, and the source of every view (ADR-003).
- **Policy and the default scope.** These decide what runs can reach (ADR-002, ADR-009).
- **The host.** Nothing in a sandbox should change the Mac outside its clone.

## Who attacks

- **A steered node.** An agent that follows instructions planted in the repo, in a child's output, or in a provider's response. It acts with its node's scope and login. This is the main attacker.
- **The person's other processes.** Malware, a compromised tool, or an agent the person runs directly on the host, all running as the person.
- **A Signal attacker.** Someone who takes over the approver's Signal account or number, or the bot's number.
- **Someone holding the phone.** A thief, or anyone the phone is unlocked for.
- **The supply chain.** A tampered harness, Workcell, signal-cli, or Go dependency.

Out of scope:

- Code running as root or as the daemon's user.
- Anthropic and OpenAI as providers. They receive the code a run sends, which is the product working as designed.
- Physical attacks on the Mac.

## How severity is rated

Each finding rates the risk that remains after its mitigations, as Critical, High, Medium, or Low. Status is one of these:

- **Mitigated.** A requirement or ADR covers it, and Phase 3 tests check it.
- **Accepted.** A recorded decision takes the risk.
- **Open.** It needs a spike or a decision first. Phase 1 exits only when no Critical or High finding is open.

## Sandbox to host

| ID | STRIDE | Threat | Mitigation | Residual | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| TM-1 | Elevation | A node escapes the container or the VM. | Workcell strict mode, with a read-only container, a non-root user (SR-4), and a VM per profile (ADR-005). | Grapple depends on Workcell, Colima, and the macOS virtualization framework. | Medium | Accepted (ADR-005) |
| TM-2 | Tampering | A node plants code in its branch, e.g. a CI workflow, a build script, a git hook, or agent instructions, that runs or steers agents once the person merges it. | Work leaves only as a bundle, fetched into a ref namespace for that run, with a list of files that run code or steer agents (FR-EX-8). Grapple never merges, and push is a high-risk grant (SR-1). | The person can still merge a change they didn't read. | Medium | Mitigated |
| TM-3 | Elevation | A node replaces the bundle path in its clone with a link to a host file, so the daemon reads or writes outside the clone. | The daemon opens the bundle relative to a directory handle, without following links, and accepts only a regular file. It never runs git in a repo a node wrote (FR-EX-8). | None beyond implementation bugs. | Low | Mitigated |
| TM-4 | Tampering | A node writes to the harness's stdout from its own shell, e.g. through `/proc`, to fake a turn end or under-report usage. | Events from the harness are marked as harness-reported (ADR-003). A fake turn end only ends the node's own run early. Budgets are a cost control, and the provider's own usage limits still apply. | A node can overrun a budget it lies about. | Medium | Accepted |
| TM-5 | Elevation | A node uses another node's MCP endpoint or token. | Per-node tokens (FR-MCP-2, SR-2), with scope checked on every call by the control plane (ADR-002). | None known. | Low | Mitigated |
| TM-6 | Elevation | A node asks for a child with more scope than it holds, or picks another harness's access for itself. | `Covers` checks the delegated scope with property tests. The harness base comes from policy, not from the parent (ADR-002, FR-GR-3). | None known. | Low | Mitigated |
| TM-7 | Elevation | Malformed input to the MCP endpoint compromises the daemon. | A memory-safe language, a token check before parsing the payload, size limits, and a schema check. The endpoint listens only on the declared host service (ADR-007). | Parser bugs. | Medium | Mitigated |
| TM-8 | Tampering | A node edits its harness settings, hooks, or MCP configuration to steer its resumed session. | Settings never carry into the next sandbox. Only a checked transcript can (ADR-017). A checkpoint keeps its node's trust label. | None known. | Low | Mitigated |
| TM-32 | Information disclosure | A transcript export carries the login, settings, or other home files out of the sandbox. | The proposed Workcell change exports only the session's transcript, and Grapple refuses an export that holds anything else (ADR-017). | It depends on how Workcell builds the change. | Low | Mitigated by design. Check when the change lands. |
| TM-33 | Tampering | A node rewrites its own transcript to plant fake user messages or tool results that steer its resumed session. | Before restaging, Grapple matches the transcript against the stream it recorded. It restages only for nodes with no untrusted label, and falls back to a handoff on any mismatch (ADR-017). | A node can forge stream lines too (TM-4), so it can steer itself. It gains no scope, because Grapple enforces scope outside the model. | Low | Mitigated |
| TM-34 | Elevation | The host reads an exported transcript that is a link, oversized, or misnamed. | The host handles exports like the git bundle: regular files only, no links, a size limit, and fixed names (TM-3). | None beyond implementation bugs. | Low | Mitigated by design |

## Sandbox to the network

| ID | STRIDE | Threat | Mitigation | Residual | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| TM-9 | Information disclosure | A node copies its portable harness login out through the provider API. | One login per sandbox (FR-RN-2), each run records the login it used, and logins get rotated when Phase 4 brokers them (SR-9). | A copied login works until it's rotated. | High | Accepted (vision, accepted risks until Phase 4) |
| TM-10 | Information disclosure | Workspace data leaves through the provider API. | Runs use only the person's own repos (SR-9). | Any repo a run sees can reach the provider and anyone holding the copied login. | Medium | Accepted (vision, accepted risks until Phase 4) |
| TM-11 | Information disclosure | A node reaches other origins behind an allowed CDN host through domain fronting. | Workcell's proxy checks the TLS server name. The allowlist holds only provider endpoints. | Workcell documents this as a residual risk. | Medium | Accepted (vision, accepted risks until Phase 4) |
| TM-12 | Tampering | Web content reaches a node through the provider's server-side web search, which egress rules can't block. | The run excludes `WebFetch` and `WebSearch` (ADR-007, SR-9). A live run confirmed Claude Code drops both ([workcell-fit.md](workcell-fit.md#4-excluding-web-fetch-and-search)). Grapple reads the tool list in each run's first event and stops the run if a tool outside its list appears. | A later harness version could add a web tool under another name. The per-run check catches one Grapple doesn't know. | Low | Mitigated |
| TM-13 | Tampering | Workcell reports egress as enforced when it isn't. | Grapple checks `--dry-run` before launch and the `launch` audit record after, then verifies the signed audit chain once the run stops (FR-RN-5, ADR-007). A live run confirmed that record holds every field the dry run shows. Workcell stops a launch whose rules or proxy fail. A fault-injection run showed that stopping the proxy cuts all egress, because the agent's network has no other way out ([workcell-fit.md](workcell-fit.md#6-planned-settings-and-the-first-prompt)). | Workcell doesn't record a proxy that dies mid-run, so Grapple watches the proxy container. | Low | Mitigated |
| TM-14 | Tampering | Repo text other people wrote, e.g. merged pull requests or vendored code, steers a node. | The person declares which repos are their own (ADR-009). The node's reach is limited to its scope, and TM-2 covers what comes back. | Repos trusted by declaration can still hold hostile text. | Medium | Accepted (ADR-009) |

## Person's user to the daemon's user

| ID | STRIDE | Threat | Mitigation | Residual | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| TM-15 | Spoofing | A process running as the person uses the local API to start runs, stop them, or decide gates. | The socket admits only the daemon's user and the person's user (ADR-019). Decisions and scope beyond the default need a Touch ID signature (FR-CLI-3, ADR-004). | The process can start default-scope runs and stop runs. | Low | Mitigated |
| TM-16 | Spoofing | A process running as the person shows a fake Touch ID or administrator prompt, or asks for a signature over a grant other than the one on screen. | The CLI shows the grant in Grapple's own text before it asks for Touch ID (FR-GC-5). | Grapple can't stop code that already runs as the person. That code already reaches the person's own repos and files. | Medium | Accepted (SR-8) |
| TM-17 | Tampering | The person's processes read or change signal-cli's data, the default scope, policy, or the event log. | All of these belong to the daemon's user (SR-8, ADR-004). | None known. | Low | Mitigated |
| TM-18 | Tampering | The person's processes enter a run's container, change its firewall, or block a stop, through the Colima profile's Docker socket. | Workcell and Grapple's Colima profiles run under the daemon's user, with Workcell installed as root-owned ([workcell-fit.md](workcell-fit.md#8-a-separate-macos-user)). | If fit question 8 is "no", the profiles run under the person's user, and the person's processes reach every run's container. | Medium | Open (fit question 8 spike) |
| TM-19 | Repudiation | Someone denies having approved a grant or sent a command. | Every decision is an event with its actor. A CLI decision carries a Touch ID signature, and a Signal decision carries the message's code and the sender's pinned key (ADR-003, FR-GC-4). | None known. | Low | Mitigated |

## Phone to Grapple

| ID | STRIDE | Threat | Mitigation | Residual | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| TM-20 | Spoofing | Another Signal account sends a decision. | Grapple accepts only a quote-reply that carries its message's single-use code, under the pinned identity key (FR-GC-4). | None known. | Low | Mitigated |
| TM-21 | Spoofing | An attacker takes over the approver's Signal account, e.g. through a SIM swap. | The approver's account has a registration lock. A key change stops the channel until the person re-pins on the host with administrator authentication (FR-GC-4, SR-8). | None known. | Low | Mitigated |
| TM-22 | Spoofing | A linked device, e.g. Signal Desktop on another computer, sends a decision. | Grapple accepts only the primary device (FR-GC-4). | Signal's service vouches for device IDs. | Low | Mitigated |
| TM-23 | Spoofing | Someone holding the unlocked phone approves gates or stops runs. | Signal approves only low-risk grants (FR-GT-7). The setup checklist turns on a screen lock. | Low-risk approvals and stops, until the person turns off the channel from the host (FR-GC-6). | Low | Mitigated |
| TM-24 | Spoofing | An attacker who gets the bot's number sends fake gate messages to the approver. | The bot's number has a registration lock. The approver's Signal shows a safety-number change, and replies go to the attacker, not to Grapple. | The approver could act on a fake notice outside Grapple. | Low | Mitigated |
| TM-25 | Tampering | Agent text in a notice misleads the approver, e.g. with bidirectional characters or a fake grant line. | Grapple separates its own text from agent text, never truncates its own, and cleans and cuts agent text (FR-GC-5). | None known. | Low | Mitigated |
| TM-26 | Tampering | A reply is replayed or arrives late. | Codes are single-use and bind to one pending gate or live run (FR-GC-3). Decisions bind to the request digest and scope version (ADR-017). | None known. | Low | Mitigated |
| TM-27 | Denial of service | A node floods the approver with gate requests until they approve without reading. | A cap on gate requests per node per hour (FR-GT-1). High-risk grants need the host. | Approval fatigue at the cap rate. | Medium | Mitigated |

## Supply chain and availability

| ID | STRIDE | Threat | Mitigation | Residual | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| TM-28 | Tampering | A tampered harness binary runs in the sandbox. | Harnesses pinned by version and checksum (SR-7), through Workcell's pinned images. | The boundary still holds. A tampered harness is a steered node. | Low | Mitigated |
| TM-29 | Tampering | A tampered Workcell or signal-cli runs on the host. | Pin both by commit or version and checksum. Install Workcell as root-owned. Review updates before installing them. | They run with the daemon's user's rights. | Medium | Mitigated |
| TM-30 | Denial of service | Fan-out or a runaway loop spends the account's usage limits. | Budget caps per goal and node (FR-GR-9). One sandbox at a time unless fit question 3 allows more (FR-RN-1). | Overshoot by turns already in progress, and TM-4. | Low | Mitigated |
| TM-31 | Denial of service | Signal is down or the phone is away. | Gates expire as denied (FR-GT-6). The host CLI still decides. | Gates wait until they expire. | Low | Accepted |

## Open findings before Phase 3

- No Critical or High finding is open. TM-12 closed on 2026-12-11 after the fit question 4 spike.
- **TM-18 (Medium).** Run the fit question 8 spike. A "no" lowers SR-8 for the sandbox runtime, not for the gate service.

## Signal setup checklist

Phase 3 builds Grapple's Signal setup. It follows these steps (FR-GC-4).

1. Get a phone number used only by the bot, one that can receive the registration SMS or call. Keep it active, because carriers reassign lapsed numbers.
2. Run Grapple's Signal setup on the host. It asks for administrator authentication, registers signal-cli under the daemon's user, and sets a registration lock on the bot's account with a random PIN, which it stores under the daemon's user.
3. On the approver's phone, set a device passcode, and in Signal turn on the registration lock and the screen lock.
4. Message the bot from the approver's phone. Compare the safety number setup shows on the host with the phone's, e.g. by scanning its QR code, and mark it verified on the phone.
5. Setup pins the approver's identity key and primary device.
6. Setup sends a test message with a code. A quote-reply from the phone must be accepted. Each of these must be rejected: a reply from a linked device, a reply without the quote, and the same code sent twice.
7. On the phone, review linked devices and remove any you don't recognize.
8. After a new phone or a Signal reinstall, the key changes, and the channel accepts nothing until setup reruns on the host with administrator authentication.
9. If the phone is lost, turn off the Signal channel from the host CLI (FR-GC-6), stop live runs, and re-pin after recovering the account.
