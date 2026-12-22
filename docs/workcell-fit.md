# Workcell fit answers

- Status: Answered against Workcell v2. Questions 1, 3, 4, 5, and 6 and session resume confirmed live. Question 7 answered from source. Questions 2 and 8 need the maintainer's login, phone, or administrator access.
- Updated: 2026-12-22
- Related: [plan.md Phase 1](plan.md#phase-1-design), [ADR-020](adr/020-sandbox-backend-workcell-v2.md), ADR-021, ADR-022, [architecture.md](architecture.md)

Phase 1 asks eight questions about whether Workcell can hold what Grapple needs. This page answers each one against Workcell v2, at tag `v2.0.0`, commit [`5a0008ef`](https://github.com/omkhar/workcell/tree/5a0008ef93b5f3dcd78ca7bf151a38f06e406115). Paths below are relative to that tree.

Workcell's maintainer replaced v1 with v2 on 2026-12-12 (`omkhar/workcell` PR #1173), and the v1 paths are gone. The answers against v1 at `d52dc8f8` are in [this page's earlier version](https://github.com/rickeerickson/opengrapple/blob/449f6af8127e7dc375e80cf127d396e0d9a8f3ea/docs/workcell-fit.md). ADR-005, ADR-007, and ADR-017 rest on those.

## How the check ran

- It ran on 2026-12-12 on the maintainer's Mac, with macOS 27.2 on arm64 and Go 1.27.5.
- Workcell was built from source at `5a0008ef` for darwin arm64 with cgo, and signed ad hoc with `com.apple.security.virtualization`, as `escape/sandbox/workcell_darwin.go:121-136` does. The guest init and `mkimage` were built too.
- The data directory was filled the way the escape adapter does (`escape/sandbox/workcell_vm.go:128-180`). The kernel came from the adapter's pinned URL and SHA-256 (`escape/sandbox/workcell_darwin.go:20`), and the root image from `pins/debian.json`.
- Workcell installed Claude Code 2.1.318 in the guest through its signed channel at session start.
- Every session used private data and config directories. No login, keychain item, or real credential was used. Two runs sent a dummy key and a dummy OAuth token to `api.anthropic.com` to test the swap, and both got 401.
- Peak disk use was 719 MiB, mostly provider layers. Every session was removed with `workcell rm` afterward.

## Summary

| # | Question | Answer | Live | Effect on Grapple |
| --- | --- | --- | --- | --- |
| 1 | MCP config reaches a host endpoint | Config yes, reach no. Claude Code loads a config passed with `--mcp-config`, and the proxy refuses every host address. | Yes | ADR-021 relays MCP over the run's stdio, with no Workcell change |
| 2 | Remote Control in a run | Blocked. It needs a claude.ai login, and v2 supports no subscription sign-in. | No, needs the maintainer's login and phone | Phone prompts wait. Phase 3 doesn't depend on them. |
| 3 | Two runs with different allowlists at once | Yes. Each run has its own VM and allowlist. | Yes | Runs at once, limited by memory |
| 4 | Exclude web fetch and search tools | Yes | Yes | SR-9 can hold, with a check on every run |
| 5 | Sandbox writes a git bundle the host reads | Yes, with git from a read-only tools cache and `workcell pull` | Yes | ADR-020 adds the tools cache |
| 6 | Read planned settings and confirm the boundary before the first prompt | Yes, except that the audit log has no record of the scope as started | Yes | `explain` before launch, and `verify` during and after the run (ADR-021) |
| 7 | Broker refuses a different credential | No | No, from source and a unit test | Phase 4 needs a Workcell change |
| 8 | Workcell under a separate macOS user | Better than v1 from source, unverified | No, needs administrator access | Unknown without a GUI session |
| - | Session resume in a new sandbox | Yes, with no Workcell change | Yes | ADR-022 pulls the transcript and restages it |

## 1. MCP configuration reaching a host endpoint

- **Config.** v2 has no argument policy and no reviewed inputs. The command and its arguments reach the guest unchanged (`cmd/workcell/run_vm.go:127`), so `claude --mcp-config FILE --strict-mcp-config` loads the file.
- **Reach.** The proxy resolves every name on the host and refuses loopback, private, and host-interface addresses, on forwarded and terminated paths (`internal/proxy/proxy.go:56-61,183-193`, `internal/proxy/terminate.go:264-280`). IP literals are refused when the allowlist is parsed (`internal/proxy/allowlist.go:52-55`). This is invariant I4 (`docs/threat-model.md:72-76`).
- **Live, 2026-12-12.** A stub HTTP endpoint listened on the Mac.
  - Claude Code's `init` event showed `"mcp_servers":[{"name":"grapple","status":"failed","source":"dynamic"}]`. It loaded the config but couldn't connect.
  - `--allow localhost:47123`, and `--allow` with the Mac's local host name, each logged `connect ... allowed`, then `blocked_address`.
  - `--allow` with the Mac's LAN address stopped the session with "IP literal endpoint".
  - The stub logged no request from the guest.
- **The v1 file relay is gone.** The workspace is a copy, and `--mount` isn't available on macOS (`cmd/workcell/mount_darwin.go:10-12`), so host and guest share no live files.
- **The stdio channel.** The session's stdin, stdout, and stderr reach the host, relayed over vsock to the `workcell run` process (`cmd/workcell/run_vm.go:141-185`). Live, three request and response pairs crossed stdin and stderr about a second apart, while stdout carried a separate stream.
- **Options.**
  - **B1, a stdio relay.** It needs no Workcell change. A small static wrapper in a read-only cache runs as Claude Code's parent and as its stdio MCP server, and carries MCP over the run's stdio. The host names the node by the run whose pipes it owns. Only the channel was tested live.
  - **B2, a declared host service over vsock.** It is the smallest upstream change. A `[[service]]` table in the user's `config.toml` only, with `name`, `port`, and `socket`, would let the relay dial a named unix socket on the host instead of an address. It needs an I4 exception like I7's cache exception (`docs/threat-model.md:90-92`), an escape test, and as many product lines deleted elsewhere. The fit check estimated 30 to 50 product lines, unmeasured.
- **Effect.** ADR-021 builds B1 and names B2 as the preferred later path.

## 2. Remote Control

- v2 has no autonomy modes and no argument policy, so `--remote-control` passes through.
- Remote Control needs a claude.ai login. v2 supports no subscription sign-in for any provider (`docs/providers.md:28-29`). A `signin:` source is proven only against the suite's test endpoint, and the broker holds its tokens for one session (`internal/proxy/signin.go:20`). The claude.ai requirement comes from Claude Code's docs and wasn't re-read in this check.
- **Not run.** It needs the maintainer's claude.ai login and phone.
- **Effect.** Remote Control waits until v2 supports a subscription sign-in (ADR-021).

## 3. Two runs with different allowlists

- Each `workcell run` is its own supervisor process, with its own proxy, resolver, broker, and VM (`cmd/workcell/run_vm.go:42-66,263-308`).
- `--allow` applies to one run, and a repository can't add an entry (`docs/policy.md:90-91`). A session is a directory, with no daemon or registry (`cmd/workcell/session.go:22-24`).
- **Live, 2026-12-12.** Two sessions overlapped, both `running` in `workcell ls`.
  - A, with `--allow example.com:80`, got `HTTP/1.1 200 OK` from example.com and no DNS answer for example.org. B, with `--allow example.org:80`, got the reverse.
  - A session started in 0.36 seconds, measured with `time`.
  - An idle session used 50 MB of supervisor RSS and 121 MB of VM process RSS, measured with `ps`, at the 1 GiB default.
- **Effect.** FR-RN-1's condition holds. Memory sets the limit on runs at once. A new session costs less than a second, against 126 seconds for a new v1 profile.

## 4. Excluding web fetch and search

- The command and its arguments reach the guest unchanged (`cmd/workcell/run_vm.go:127`).
- **Live, 2026-12-12, with Claude Code 2.1.318.** `init` listed 23 tools, including `WebFetch` and `WebSearch`. Under `--disallowed-tools WebFetch,WebSearch`, it listed 21, with neither.
- **Effect.** SR-9 can hold, with a check of `init` on every run (ADR-021).

## 5. Writing a git bundle the host reads

- The guest gets an ext4 copy of the directory, `.git` included (`internal/workspace/workspace.go:4-11`).
- `workcell pull DIR` writes the newest session's work tree into any host directory. It leaves out every `.git` component and runs nothing (I8, `cmd/workcell/pull.go:55-79`, `cmd/workcell/pull_vm.go:32-44`, `internal/guest/walk.go:18`). So a bundle at a path outside `.git` reaches an empty staging directory.
- The Debian slim guest has no `git`, `curl`, or `python3`. A read-only cache can supply them (`cmd/workcell/cache.go:17-19`).
- **Live, 2026-12-12.**
  - A setup session with `--cache tools:rw --allow deb.debian.org:80` downloaded 33 packages, 23 MB, in 31 seconds.
  - A run with no network and `--cache tools` installed git 2.47.3, committed, and made `grapple.bundle`.
  - `workcell pull` into an empty directory produced the bundle, and `git bundle verify` reported complete history. The pulled tree had no `.git`, and a hook planted in the guest stayed behind.
- **Effect.** ADR-020 adds the tools cache, and ADR-016's bundle reaches the host by pull.

## 6. Planned settings and the first prompt

- `workcell explain` takes the run's flags. It prints the workspace mode, the caches, every allowed host and port, and each secret binding, and it starts nothing (`cmd/workcell/explain.go:17-51,116-139`). It prints text only.
- The v1 failures FR-RN-5 checked for can't happen. v2 has no modes or profiles, the proxy is always on, and the guest has no network device.
- On macOS the VM, proxy, resolver, and broker share one process (`docs/adr/accepted/001-vmm.md:37-41`). I11, fail closed, is in the macOS gate (`escape/enforced-macos.txt`).
- The audit log holds no launch summary. `session_start` holds only a time and an event name (`internal/audit/audit.go:41-65`, `cmd/workcell/log.go:166-195`). Grapple sees the scope as planned, not as started.
- The first prompt can be held, because stdin is relayed without a terminal. `verify` works on a live session.
- **Live, 2026-12-12.**
  - The log held only `{"event":"session_start"}`.
  - A guest blocked on `read` for 5 seconds until the host wrote the prompt.
  - `verify` printed `intact` while the session ran.
  - After SIGKILL to a supervisor, no VM process remained, and `verify` reported "incomplete: the session's end was not recorded".
- **Effect.** ADR-021 checks `explain` before launch, holds the prompt until `verify` passes on the live session, and verifies again after the run stops. It records the as-started gap.

## 7. The broker and a different credential

- The proxy swaps only a header value in a placeholder form. It passes any other value in the bound header unchanged (`internal/proxy/terminate.go:385-405`), and a unit test asserts this (`internal/proxy/terminate_test.go:123`).
- **Effect.** A node holding its own credential could use it at a bound host. Phase 4 needs a Workcell change that refuses a bound header whose value isn't the placeholder.

## 8. A separate macOS user

- v2 has no daemon and no Docker socket. The VM runs inside the `workcell` process, and `workcell stop` signals the supervisor's pid (`cmd/workcell/session.go:162-192`).
- The attach socket sits in a 0700 temporary directory under the user's `TMPDIR` (`cmd/workcell/run_vm.go:142,244`). Data and config live under the invoking user's home (`cmd/workcell/data.go:19-32`), and a `keychain:` source reads that user's login keychain (`docs/policy.md:124`).
- Unknown: whether Apple's Virtualization framework starts a VM for a user with no GUI session, such as a launchd job.
- **Not run.** Creating the user and a launchd job needs administrator authentication.
- **Spike.** Install Workcell where only the daemon's user or root can write, run a session as the daemon's user from launchd, confirm the person's account can't signal its supervisor or reach its attach socket, and check keychain access.

## Session state and resume (ADR-017)

- The guest holds placeholders, never a login, so session state is apart from the login by construction (`docs/policy.md:134-139`).
- `HOME=/root` sits on a tmpfs overlay and is lost with the VM (`cmd/workcell/run_vm.go:127`, `cmd/workcell-init/root.go:174-177`). `CLAUDE_CONFIG_DIR` can point anywhere.
- **Route 1.** A writable named cache persists across sessions (`cmd/workcell/cache.go:17-19`). The host never mounts or reads a cache, so Grapple can't check what's in it.
- **Route 2.** The config directory sits in the workspace. Grapple pulls the tree into a staging directory and copies only the transcript into the next session's directory (`cmd/workcell/pull_vm.go:32-44`). This meets FR-EX-10.
- **Live, 2026-12-12.**
  - Route 1: a new VM with `--cache node1:rw` resumed with the same `session_id`.
  - Route 2: `workcell pull` brought `.gs/claude/projects/-workspace/<id>.jsonl` to the host. A new copy holding only that file resumed with the same `session_id`.
  - Neither made a model turn, since no credential was staged.
- **Effect.** ADR-022 uses route 2.

## Other findings

- **Claude on a subscription.** v2 documents API keys only (`docs/providers.md:21,28-29`).
  - A long-lived OAuth token from `claude setup-token`, bound as a static `[[secret]]` with `header = "authorization"` and `env = "CLAUDE_CODE_OAUTH_TOKEN"` (`docs/policy.md:24-47`), reached Anthropic with the value swapped in.
  - Unnarrowed, the binding lets the guest use the token on any `api.anthropic.com` path. With `path = "/v1/"`, the proxy refused six Claude Code requests outside `/v1/` (`internal/proxy/terminate.go:385-397`).
  - Live with a dummy token, the unnarrowed binding got "401 OAuth access token is invalid". The narrowed one got six `binding_mismatch` denials, then two `secret granted` records on `/v1/`.
  - A real token wasn't tried. ADR-021 depends on that check.
- **Codex.** `workcell update codex` fails, because the pin has no release (`pins/codex.json:27`). A ChatGPT login needs a sign-in flow v2 hasn't tested against a real provider, and the broker holds sign-in tokens for one session only (`docs/providers.md:69-75`, `internal/proxy/signin.go:20`). Codex on an API key needs its binary in a tools cache.
  - **Rechecked live, 2026-12-22.** Upstream `main` at `b5ba9e60`, 14 commits after `v2.0.0`, pins Codex v0.179.0 with a signature identity (`pins/codex.json`). `workcell update codex` installed it with the pinned digest. `v2.0.0` still refuses.
  - In a session on that build, `codex exec --json` ran from `/opt/codex/bin/codex` with only `api.openai.com` allowed. The guest held a placeholder, the audit log recorded `secret granted`, and OpenAI answered 401 for the dummy key, over WebSocket and then HTTPS. The log verified.
  - OpenAI's 401 text repeats the first and last characters of the key it got, so part of a rejected key reaches the guest.
  - Codex also tried `chatgpt.com` and `api.github.com`. The proxy denied both, and the run went on without them.
  - A subscription sign-in is still unsupported for every provider (`docs/providers.md` at `b5ba9e60`).
- **Root in the guest.** Commands run as uid 0 (`README.md:33-36`). Claude Code refuses `--dangerously-skip-permissions` and `--permission-mode bypassPermissions` as root. `useradd`, `chown -R` on the copy, and `runuser -u agent` work, and so does `IS_SANDBOX=1`. Live, `init` showed `"permissionMode":"bypassPermissions"` under both.
- **macOS assurance.** v2's macOS gate enforces I2, I3, I4, I6, I7, I8, I11, I12, and P1. I1, I5, I9, I10, I13, and I14 have no passing macOS test (`docs/threat-model.md:47-48`, `escape/enforced-macos.txt`). The macOS gate path wasn't run when `CONTRIBUTING.md:28-29` was written. The README says the macOS network path isn't there (`README.md:96-97`), but networking worked in every live run.
- **Upstream budget.** Product code is at 15000 of 15000 lines, and test code at 28495 of 28500, as `scripts/check.sh` printed in a live run (`scripts/check.sh:116-117`). A new option must replace an old one or cite a defect that reached a user (`CLAUDE.md:21-23`). An upstream change has to delete as many lines as it adds.
- **Install.** The `v2.0.0` release ships `workcell-darwin-arm64` and `guest-arm64.img` but no kernel, and `pins/` has no kernel row (`cmd/workcell/data.go:131-138`). Provider CLIs arrive through the signed channel at session start. The second session installed Claude Code 2.1.318 and Copilot CLI 1.0.105. The README's "nothing is released" (`README.md:14`) and `CLAUDE.md`'s `_legacy/` (`CLAUDE.md:10-11`) are stale at this commit.
- **Cleanup.** `workcell stop` and a killed supervisor each left a temporary VMM directory, and `workcell rm` removed both (`cmd/workcell/session.go:22-24`).

## Checks not run

- **A real Claude subscription token through the placeholder binding.** It needs the maintainer's login, and it raises the provider-terms question in the plan's risks.
- **Remote Control.** It needs a claude.ai login and the phone.
- **Workcell under a separate macOS user and from launchd.** It needs administrator authentication.
- **A Codex ChatGPT sign-in.** It needs a login, and Workcell doesn't support one.
- **A full model turn.** It needs a real credential.
- **Workcell's macOS escape suite, `GATE_MACOS=1`.** It needs root-made `lo0` aliases, `pf` rules, and a root-owned bind helper (`escape/sandbox/workcell_darwin.go:35`).
- **Question 7 live.** The source and the unit test's table settle it.
