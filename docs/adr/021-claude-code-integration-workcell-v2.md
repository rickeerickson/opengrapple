# ADR-021: Claude Code integration on Workcell v2

- Status: Accepted by the maintainer on 2026-12-14
- Date: 2026-12-14
- Needed by: Phase 3
- Supersedes: ADR-007, once accepted
- Related: FR-RN-1, FR-RN-2, FR-RN-5, FR-HA-3, FR-MCP-1, FR-MCP-2, FR-AC-2, FR-CR-2, SR-4, SR-9, ADR-003, ADR-007, ADR-009, ADR-013, ADR-020, ADR-022, [workcell-fit.md](../workcell-fit.md)

## Context

ADR-007 runs Claude Code through Workcell v1. It launches `workcell --agent claude` in strict mode, checks `--dry-run` and the `launch` audit record, watches the proxy container, and stages the login as `claude_auth`. For MCP it proposes a two-part Workcell change. v2 has none of those inputs or records (ADR-020).

The v2 fit answers settle most of how Claude Code runs now ([workcell-fit.md](../workcell-fit.md)).

- The command and its arguments reach the guest unchanged, and stdin is relayed without a terminal.
- The proxy refuses every host address (I4), so MCP can't reach the host over the network. The run's stdin, stdout, and stderr do reach the host.
- `workcell explain` prints the planned scope, and `workcell verify` works on a live session. The audit log has no record of the scope as started.
- The guest runs commands as root, and Claude Code refuses its no-prompt modes as root.
- v2 documents API keys only. A static OAuth binding reached Anthropic with a dummy token swapped in.

On 2026-12-14 the maintainer chose to relay MCP over the run's stdin and stdout, option B1 in the fit answers, which needs no Workcell change. The maintainer named an upstream host service, option B2, as the preferred later path. This ADR covers Claude Code. How Codex runs is an open question below. A citation in the form `path:line` is in Workcell's tree at `5a0008ef`.

## Decision

### Launch

- **Each run is one foreground `workcell run`,** started from the run's directory (ADR-020), with:
  - `XDG_CONFIG_HOME` set to the run's config directory, which holds its one `[[secret]]` binding and `[update] channel = "hold"`;
  - `--allow` for each host in the run's scope, which for Claude Code's harness base is `api.anthropic.com` (ADR-009);
  - `--cache grapple-tools`, read-only;
  - Grapple's launch wrapper as the command after `--`.
- **The wrapper starts Claude Code** as the unprivileged user (ADR-020), with `-p --output-format stream-json --verbose --disallowed-tools WebFetch,WebSearch --permission-mode bypassPermissions --mcp-config <relay config> --strict-mcp-config`.
  - **No prompts.** Claude Code's permission prompts don't run, because the sandbox is the boundary ([vision principle 2](../vision.md#principles)). v2 has no autonomy modes, so Grapple passes the mode itself.
  - **The prompt goes on stdin.** v2 relays stdin, so the host's argument limit doesn't bound the prompt, and the prompt can't be swallowed by `--disallowed-tools`, which takes a variable number of values.
  - **The tool check.** Grapple reads the tool list in the run's first event, `system` `init`, and stops the run if any tool outside the run's list appears. A live run with Claude Code 2.1.318 confirmed that the exclusion removes both web tools ([workcell-fit.md](../workcell-fit.md#4-excluding-web-fetch-and-search)). Web search runs on the provider's side, so the egress allowlist can't stop it, and the exclusion is the control (SR-9, ADR-009).
  - **One MCP config.** The relay config sits in the read-only tools cache. With `--strict-mcp-config`, Claude Code loads it and no `.mcp.json` from the clone.

### Checks around launch (FR-RN-5)

1. **Before launch.** Grapple runs `workcell explain` with the run's flags and config directory (`cmd/workcell/explain.go:17-51`).
   - It reads the workspace mode, the caches and their modes, every allowed host and port, each secret binding, and the policy file `explain` names. It refuses the run on any difference from the run's scope.
   - `explain` prints text only. Grapple's parser matches the pinned build's output, and output it can't parse refuses the run (NFR-1).
   - A `workcell.toml` in the clone shows up here too, whether or not I13 holds on macOS (ADR-020).
2. **Launch.** Grapple runs `workcell run` with the same flags and config directory. Only the daemon's user can write that directory, so nothing else changes it between the check and the launch.
3. **Holding the prompt.** The wrapper starts Claude Code only once the prompt arrives on stdin. Grapple sends it only after `workcell ls` shows the session running and `workcell verify` reports its log intact. In the fit check, a guest blocked on `read` until the host wrote, and `verify` printed `intact` while the session ran ([workcell-fit.md](../workcell-fit.md#6-planned-settings-and-the-first-prompt)).
4. **The as-started gap.** Workcell's audit log has no launch summary, and `session_start` holds only a time and an event name (`internal/audit/audit.go:41-65`). Grapple confirms the scope as planned, not as started. The gap is the window between `explain` and the supervisor reading the same files, which only the daemon's user can write. Each run's event log records that its scope as started is unconfirmed.
5. **During the run.** On macOS the proxy runs in the supervisor's process with the VM, and a dead proxy takes the guest's network with it (I11). No separate proxy needs watching. Grapple watches its own `workcell run` child.
6. **After the run.** Grapple runs `workcell verify` again. A run whose log fails or is incomplete is recorded as unverified, and its work isn't offered for import until the person looks at it. A supervisor killed with SIGKILL leaves an incomplete log, as the fit check showed.

### Output and capabilities

- The wrapper carries Claude Code's stdout to the host in frames, described below. Grapple parses stream-json from those frames. A result event is a turn end and carries that turn's usage. A usage or rate-limit error becomes the typed event FR-AC-2 needs.
- Workcell's messages and the wrapper's diagnostics go to stderr. Grapple records stderr in the run's log and never parses it for events.
- The adapter declares `TurnEnd` and `TurnUsage`. It declares `SessionResume` where ADR-022's native resume applies.
- It doesn't declare `ToolCallHook` in Phase 3. v2 doesn't block settings files, so Grapple could pass a hook with `--settings`, but the hook's decision would need the same host channel as MCP. Carrying hook decisions over the relay is a later ADR, after which the adapter declares `ToolCallHook` (FR-HA-3).

### Reaching Grapple's MCP endpoint (fit question 1)

- **The relay.** One static binary, built and pinned with Grapple, sits in the read-only tools cache. It has two roles.
  - As the launch wrapper, it is the guest command and Claude Code's parent. It owns the run's stdin and stdout.
  - As Claude Code's stdio MCP server, named in the relay config, it passes each MCP message to the wrapper over a pipe inside the guest.
- **Framing.** Each direction of the run's stdio carries length-prefixed frames, each tagged with its channel.
  - Host to guest, on stdin: the prompt, MCP responses, and a stop request (ADR-022).
  - Guest to host, on stdout: Claude Code's stream-json lines and MCP requests.
  - Each frame has a size limit. A frame that is too large, badly formed, or on an unknown channel ends the run.
- **The node's token.** Grapple sends the node's token in the first stdin frame. The wrapper keeps it in its own memory and adds it to each MCP request frame, so Claude Code never handles it. The runner checks the token before it parses the payload (FR-MCP-2, TM-7).
- **Naming the node.** The runner owns the `workcell run` child's pipes, so a frame can come only from that run. The token is a second check.
- **Untrusted input.** Both streams are guest-written. The runner checks each frame's size, token, and schema before it acts on it, and marks every harness event as harness-reported (ADR-003, TM-4, TM-7). This fits Workcell's I4 and its assumption that the guest is hostile.
- **When.** Phase 3a doesn't need MCP. Phase 3b builds the relay, with no Workcell change.
- **Later.** The preferred later path is option B2, a declared host service over vsock in Workcell ([workcell-fit.md](../workcell-fit.md#1-mcp-configuration-reaching-a-host-endpoint)). Grapple proposes it upstream later, naming the product lines it deletes. If it lands, a new ADR moves MCP to it.

### Credentials

- **One binding per run.** The run's config holds exactly one `[[secret]]` row, for Claude Code's account (FR-RN-2). The guest holds only its placeholder (ADR-020).
- **An API key now.** The row names `anthropic` and a `keychain:` or `file:` source. Workcell's provider definition fills in the host `api.anthropic.com`, the header `x-api-key`, and the variable `ANTHROPIC_API_KEY` (`docs/providers.md:21`).
- **A subscription token, pending a check.** `claude setup-token` makes a long-lived OAuth token. Grapple binds it as a static row with `host = "api.anthropic.com"`, `header = "authorization"`, `env = "CLAUDE_CODE_OAUTH_TOKEN"`, and `path = "/v1/"` (`docs/policy.md:24-47`).
  - Narrowing to `/v1/` keeps the guest from using the token on other paths. In the fit check the proxy refused six Claude Code requests outside `/v1/`.
  - The fit check used a dummy token. The maintainer runs the check with a real one. It shows whether a real token works through the swap, and whether Claude Code works with its requests outside `/v1/` refused.
  - If the check passes, Claude runs on the subscription with no login in the guest. If it fails, Claude runs on an API key. The plan's provider-terms risk applies to the subscription path.

### Phone prompts

- Graph nodes don't use Claude Code's permission prompts or Remote Control.
- Remote Control needs a claude.ai login, and v2 supports no subscription sign-in for any provider (`docs/providers.md:28-29`). Remote Control is blocked under Workcell until v2 supports one, and a later `grapple run --interactive` waits with it. Phase 3 doesn't depend on it.

## Alternatives considered

- **B2, a declared host service over vsock.** It is the preferred later path. It lost for Phase 3 because it waits on Workcell's maintainer, and Workcell's product code is at its line budget, so the change must delete as many lines as it adds (ADR-020). The fit check estimated 30 to 50 product lines, unmeasured.
- **ADR-007's file relay through the clone's `.git` directory.** It no longer works. The guest gets a copy, and `--mount` isn't available on macOS, so host and guest share no live files.
- **An `.mcp.json` in the clone.** v2 doesn't deny it. It lost because the agent can rewrite the file for its next session, and the clone's own MCP servers would load with it. It would also still need a way to reach the host.
- **HTTP MCP to a host address.** Workcell's proxy refuses every host address (I4). Lifting that would weaken an invariant Grapple relies on.
- **MCP on stderr, apart from stdout.** The fit check carried messages on stderr in a live test. It lost because Workcell and the wrapper also write diagnostics there, and one framed stream each way keeps parsing in one place.
- **The prompt in the arguments.** ADR-007 put it there because v1 gave the container no stdin. v2 relays stdin, which lifts the argument limit and lets Grapple hold the prompt.

## Consequences

- No Workcell change is on Phase 3's critical path.
- The relay is new Grapple code that runs in the guest. It is built and pinned with Grapple, and ships in the tools cache, so it changes only when the maintainer refreshes the cache.
- ADR-007's open questions close. v2 has no Colima profiles, and the prompt goes on stdin.
- Every run's event log records that its scope as started is unconfirmed.
- Settings and hooks a repository defines run inside the guest. They can change Claude Code's behavior there, but not the sandbox, the allowlist, or the binding (ADR-020).

## Changes to other documents

These go in with this proposal.

- **ADR index.** ADR-021 is listed, and ADR-007 is marked superseded by it once ADR-021 is accepted.
- **Plan.** The Models and Phone rows, the 3a Remote Control line, the 3b MCP line, the risks on provider terms and `claude -p` usage, and decision rows 007 and 021.
- **Requirements.** FR-RN-2, FR-MCP-1, FR-HA-3, and FR-CR-2.
- **Threat model.** TM-7.
- **Architecture.** Remote Control in the local-mode diagram and the trust boundaries.
- **Vision.** The walkthrough, approvals, the adapter note, and the proof of concept.

## Open questions

- **The real-token check.** It needs the maintainer's login, and it settles whether Claude runs on the subscription in Phase 3.
- **Remote Control.** It waits until v2 supports a subscription sign-in.
- **Codex in Phase 3.** Workcell has no Codex release, and a ChatGPT login needs a sign-in flow v2 hasn't tested against a real provider ([workcell-fit.md](../workcell-fit.md#other-findings)). One option is an OpenAI API key, with the Codex binary in the tools cache at a pinned version and checksum. The other is to wait until Workcell pins a Codex release and supports a ChatGPT sign-in. The maintainer decides before Phase 3a's Codex demo.
- **Other hosts.** Whether Claude Code in `-p` mode needs a host beyond `api.anthropic.com`. Phase 3a reads denials in `workcell log`, and adds a host only through the run's scope.
- **B2 upstream.** When Grapple proposes it. The maintainer decides.
- **The frame format.** Its details and size limits. Phase 3b sets them.
