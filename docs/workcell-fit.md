# Workcell fit answers

- Status: Answered from source. Questions 1, 3, 4, and 6 confirmed live. Questions 2 and 8 and session resume need the maintainer's login or administrator access.
- Updated: 2026-12-11
- Related: [plan.md Phase 1](plan.md#phase-1-design), [ADR-005](adr/005-sandbox-backend.md), [architecture.md](architecture.md)

Phase 1 asks eight questions about whether Workcell can hold what Grapple needs. This page answers each one from Workcell's source and docs at commit [`d52dc8f8`](https://github.com/omkhar/workcell/tree/d52dc8f8e8785cd869f0bfcb477486bd081f8ed8). Paths below are relative to that tree. Nothing was launched. A question marked "spike needed" still needs a live run before Phase 3 relies on the answer.

## Summary

| # | Question | Answer from source | Spike needed | Effect on Grapple |
| --- | --- | --- | --- | --- |
| 1 | MCP config reaches a host endpoint | No, confirmed live. Claude Code ignores the staged config, and the proxy refuses the host. | Done | Blocks Phase 3b until a two-part Workcell change |
| 2 | Remote Control in prompt mode | Unknown | Yes | Phone prompts are optional, so this doesn't block Phase 3 |
| 3 | Two runs with different allowlists at once | Yes, with a VM per run, confirmed live | Done | Concurrent sandboxes, one profile each, limited by memory and by Workcell's profile per workspace |
| 4 | Exclude web fetch and search tools | Yes, confirmed live | Done | SR-9 can hold, with a check on every run |
| 5 | Sandbox writes a git bundle the host reads | Yes | Minimal | Import works. The bundle is agent-controlled input. |
| 6 | Read planned settings and confirm egress before the first prompt | Yes for Grapple's checks, confirmed live. A failed proxy fails closed. | Done | Use `--dry-run` before launch, the launch audit record after, and watch the proxy container |
| 7 | Broker refuses a different credential | No | No | Phase 4 needs a Workcell change |
| 8 | Workcell under a separate macOS user | Partly | Yes | Unknown without a GUI session |
| - | Session resume in a new sandbox (ADR-017) | No | Short | Handoff resume first. Native resume needs a Workcell change. |

## 1. MCP configuration reaching a host endpoint

- **What Workcell does.** `claude_mcp` is copied verbatim to `~/.mcp.json` (`runtime/container/home-control-plane.sh:680-696`). Workcell denies `--mcp-config` (`internal/providerpolicy/providerpolicy.go:172-177`), and its test only checks that the file exists (`scripts/container-smoke.sh:1792-1793`). Whether Claude Code loads `~/.mcp.json` from `HOME` while it works in `/workspace` is unknown from source.
- **Reachability on the default path.** Strict Colima sends egress through a per-session proxy. The proxy refuses IP-literal endpoints (`internal/egressproxy/allowlist.go:62-65`) and every private, loopback, link-local, and CGNAT address (`internal/egressproxy/proxy.go:65-79`). The Colima host interface is a private address.
- **With `--egress-proxy=off`.** An IP-literal `host:port` becomes an iptables accept rule with no private-range check (`internal/injectionpolicy/endpoint.go:35-73`, `scripts/colima-egress-allowlist.sh:392-394`). Turning the proxy off also drops its per-session filtering.
- **Spike, run on 2026-12-11.** Strict launches on the question 4 throwaway repo, with a stub HTTP endpoint on the Mac and no login staged.
  - Workcell staged the config: `~/.mcp.json` existed with mode 0600 and the exact contents.
  - Claude Code 2.1.325 ignored it. Its `init` event listed no MCP servers, and `claude mcp list` printed "No MCP servers configured."
  - With the host IP in `allow_endpoints`, the launch stopped: "--egress-proxy allowlist has an IP literal endpoint".
  - With `host.lima.internal:47123` in `allow_endpoints`, the launch went ahead. Inside the sandbox the name resolved to the proxy (`172.18.0.1`). A request was reset, and the session's `egress-deny.jsonl` recorded `blocked_address` for that host.
  - A direct connection to the host IP failed at once. The stub received no request in any run.
  - These two checks used Workcell's debug-command path (`--allow-arbitrary-command`), which keeps the same network policy.
- **Effect.** A node can't reach Grapple's MCP endpoint on Workcell as it is, by any route. Workcell needs two changes: make `claude_mcp` take effect for Claude Code, and let a declared host endpoint through the proxy. A stdio relay through files needs only the first. ADR-007 records the proposal.

## 2. Remote Control in prompt mode

- Workcell's argument policy allows `--remote-control` and the `remote-control` subcommand (`adapters/claude/adapter.toml:64-65`, `internal/providerpolicy/providerpolicy.go:145-152`).
- Prompt mode puts `--permission-mode default` before the person's arguments (`runtime/container/provider-wrapper.sh:430-431,492-494`). Whether Claude Code accepts that order with the subcommand is unknown.
- Workcell lists no Remote Control endpoints. Claude's allowed egress is `api.anthropic.com`, `claude.ai`, and `console.anthropic.com` on 443 (`adapters/claude/adapter.toml:37`).
- **Spike.** Launch with `--agent-autonomy prompt` and `--remote-control`, pair from the phone, then read the session's `egress-deny.jsonl` for refused hosts.

## 3. Two runs with different allowlists

- `--colima-profile` picks the profile per launch (`scripts/workcell:9689-9692`), and a profile is bound to one workspace (`scripts/workcell:10271-10279`).
- Within one profile, the iptables rules are profile-wide, and the last launch replaces them for every container, even with the proxy (`docs/injection-policy.md:362-379,401`).
- Each profile is its own VM, by default with 4 CPUs, 8 GiB of memory, and 60 GiB of disk (`runtime/profiles/strict.env:1-4`), plus its own prepared image.
- **Spike, run on 2026-12-11.** Two strict launches at once, on two throwaway repos and so two profiles. One allowed `example.com:443` and the other `example.org:443`. The second VM had 2 CPUs and 4 GiB of memory.
  - The runs overlapped for 23 seconds. Each got HTTP 200 from its own host and no connection to the other's.
  - The new profile's first launch, which created the VM and prepared its image, took 126 seconds. The two runs together took 64 seconds.
  - With both VMs running lightly loaded, their processes used 3.7 GiB of resident memory in total. This doesn't measure an agent under real load.
  - These runs used Workcell's debug-command path, which keeps the same network policy.
- **Effect.** FR-RN-1's condition holds, so Grapple can run sandboxes at once, each in its own profile. Two costs set the limit. Each VM takes memory, and Workcell binds a profile to one workspace path, so a fresh clone path per run means a new VM and a fresh image build on every run. ADR-007 records this as an open question.

## 4. Excluding web fetch and search

- Workcell allows `--tools` and `--disallowed-tools` (`adapters/claude/adapter.toml:56-57,68`), checks Claude arguments only against a denylist (`internal/providerpolicy/providerpolicy.go:129-177`), and passes them to Claude unchanged (`runtime/container/provider-wrapper.sh:491-494`).
- **Spike, run on 2026-12-11.** Two foreground launches in strict mode with a read-only container, on a throwaway repo, with Workcell at `d52dc8f8` running Claude Code 2.1.325. No login was staged, so the model was never called. Claude Code's first stream-json event, `system` `init`, lists the tools it offers the model, and it arrives before any API call.
  - Without the flag, `init` listed 23 tools, including `WebFetch` and `WebSearch`.
  - With `--disallowed-tools WebFetch,WebSearch`, `init` listed 21 tools, with neither.
  - `--disallowed-tools` takes a variable number of values, so it swallows a prompt placed after it. The prompt has to come right after `-p`.
  - Other results:
    - Stream-json went to stdout and Workcell's messages to stderr.
    - Workcell stopped the VM after each session.
    - A later launch took 25 to 34 seconds, including 10 to 18 seconds to start the VM. The first launch also prepared the image, in 1 minute 36 seconds.

## 5. Writing a git bundle the host reads

- `/workspace` is the only durable writable host mount (`scripts/workcell:10378`, `docs/invariants.md:34-35`).
- Workcell masks `.git/hooks`, `.git/config`, `.git/config.worktree`, `.git/worktrees`, and `.git/workcell-sessions` as read-only (`scripts/workcell:9254-9266`). Objects and refs stay writable.
- **Effect.** The bundle is written where the agent can write, so the host treats it as untrusted input and fetches it with object checks (FR-EX-8).

## 6. Planned settings and the first prompt

- `--inspect` prints `key=value` lines but exits before endpoints are computed, so it omits `network_policy`, `endpoints`, `egress_enforcement`, and `credential_mode` (`scripts/workcell:6806-6856,10133-10137`).
- `--dry-run` prints the launch summary, with those fields, on stderr and exits before Colima starts (`scripts/workcell:10499-10545`).
- The summary's `egress_enforcement` is derived from settings, not measured after the rules apply. A failed proxy start stops the launch (`scripts/workcell:10727-10728`).
- The session record from `workcell session show` also carries `egress_enforcement` (`internal/host/sessions/sessions.go:65`).
- Workcell has no flag to hold the first prompt. A detached `workcell session start` with no prompt, then `session show`, then `session send` (`scripts/workcell:4397-4470`) lets Grapple check before the agent gets its task.
- **Spike results, from the question 4 launches.**
  - Foreground launches write a session record. It holds `egress_enforcement`, `credential_mode`, the profile, the mode, and the assurance labels, but not the endpoints or the autonomy.
  - The `launch` event in the profile's audit log holds every field the dry run shows, including `network_policy`, `endpoints`, and `agent_autonomy`, and it is hash-chained.
  - Workcell signs the audit chain only when a session ends (`scripts/workcell:3641`), so `workcell session verify` works only after a run stops. It passed on a finished spike session.
- **Fault injection, run on 2026-12-11.** A sandbox requested `api.anthropic.com` every few seconds, and the host stopped its proxy container, `wc-egress-<session id>`, partway through.
  - Every request after the stop failed. The agent's container kept running on the session's internal network, which has no other way out.
  - Workcell didn't notice. The session exited 0, its record still showed `egress_enforcement=proxy`, and the audit log had no event for the proxy's exit.
  - The proxy's exit was visible on the profile's Docker socket.
- **Effect.** FR-RN-5 uses `--dry-run` before launch, the `launch` audit record while the run is live, and `workcell session verify` after it stops. Grapple also watches the run's proxy container and stops the run if it exits, because Workcell won't.

## 7. The broker and a different credential

- The proxy swaps only a header that is exactly the placeholder, and forwards any other value unchanged (`internal/egressproxy/terminate.go:324-342`). A unit test asserts this (`internal/egressproxy/terminate_test.go:135`).
- **Effect.** A node holding its own key could reach a brokered host with it. Phase 4 needs a Workcell change that refuses a brokered header whose value isn't the placeholder.

## 8. A separate macOS user

- Workcell derives home and state from the invoking user ID, not from `$HOME` (`scripts/lib/trusted-docker-client.sh:22-79`), and needs no host `sudo` or LaunchAgent.
- The Workcell tree must be owned by the running user or root, and not writable by group or others (`scripts/workcell:100-113`). An install owned by the person fails for the daemon's user.
- The credential broker reads the invoking user's login Keychain (`internal/credbroker/cli.go:216-251`).
- Anyone who can reach a profile's Docker socket can enter its containers (`scripts/workcell:4440-4446`). That socket sits under the invoking user's home.
- **Spike.** Install Workcell root-owned, launch as the daemon's user, confirm the person's account can't reach the Docker socket, and repeat from launchd with no GUI session to test the VM start and Keychain access.

## Session state and resume (ADR-017)

- `HOME` and `CODEX_HOME` sit on a 1 GiB tmpfs at `/state` (`scripts/workcell:10351,10368-10369`). Workcell rebuilds the provider home at every launch and writes nothing back (`docs/adapter-control-planes.md:9-18`).
- Claude Code transcripts and Codex sessions live in that home, so they vanish when the sandbox stops.
- The staged login is copied into the same writable tree as the session state (`runtime/container/home-control-plane.sh:1607,1617-1620`).
- `copies` can't write under `~/.claude`, `~/.codex`, `~/.claude.json`, or `~/.mcp.json` (`runtime/container/home-control-plane.sh:1339-1380`), so Grapple can't stage a saved session back in.
- **Effect.** Resuming a session in a new sandbox (FR-EX-9, FR-GR-10) doesn't work on Workcell as it is, and FR-EX-10, which keeps session state apart from the login, can't hold. Resume works only while a detached session's container stays alive. ADR-017 starts with handoff resume and proposes a Workcell change that exports transcripts apart from the login, for native resume later.
