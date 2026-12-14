# ADR-004: Local process model

- Status: Accepted. The maintainer made this decision before the ADR was written, and this file records it. Wording updated for Workcell v2 by ADR-020 on 2026-12-14.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: SR-8, FR-EX-7, FR-CLI-3, FR-DP-1, FR-DP-2, ADR-019, fit question 8 in [plan Phase 1](../plan.md#phase-1-design)

## Context

Local mode needs a process that outlives a single command. It listens to Signal, schedules waits and resumes, and stops runs. The person also runs agents directly on the host, outside Grapple. Any process running as the person can read the person's files and talk to anything the person can. If the Signal channel's credentials, the gate service, or the default scope lived under the person's account, such an agent could read the bot's keys, forge a decision, or widen what Grapple's runs may do (SR-8).

## Decision

- A local daemon, `grapple serve`, runs under a separate macOS user. It holds the gate service, signal-cli and its data, and the default scope. From Phase 3 it also holds the control plane and the Mac runner (ADR-019).
- If fit question 8 allows it, Workcell and its microVMs also run under the daemon's user.
- The `grapple` CLI runs as the person and talks to the daemon through the local API (FR-DP-2).

## Alternatives considered

- **No daemon.** Each `grapple` command would manage its own run. It lost because Signal needs a listener that is always running, waits need a scheduler that outlives the command that started them, and nothing would enforce limits on runs at once across commands.
- **A daemon under the person's user.** It lost because any agent the person runs on the host could then read signal-cli's keys and the default scope (SR-8).
- **A root LaunchDaemon.** It lost because Grapple needs separation from the person's account, not root. Root would widen what a daemon bug could reach.

## Consequences

- **Setup.** Setup creates the macOS user, which needs administrator authentication. Re-pinning the Signal key also needs administrator authentication on the host (SR-8, FR-GC-4).
- **Repos.** The daemon's user owns the host-owned repos. The person's work comes in as a git bundle, and the daemon never runs git in a repo the person's account owns (FR-EX-7).
- **The API is open to the person's processes.** Any process running as the person can use the local API as the person, including agents run outside Grapple. The API therefore accepts on the person's word only what the default scope allows. A high-risk grant, or launch scope beyond the default, needs a Touch ID signature (FR-CLI-3, FR-RN-3). Stop commands need no signature, since stopping work fails safe.
- **If fit question 8 is "no".** Workcell and its microVMs run as the person. The daemon then stops runs through a helper running as the person, and the threat model records that the person's processes can change a live run or block a stop.

## Open questions

- How the CLI finds and authenticates to the local socket, settled with the API in ADR-019.
