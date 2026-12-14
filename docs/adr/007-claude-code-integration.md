# ADR-007: Claude Code integration

- Status: Accepted by the maintainer on 2026-12-11. ADR-021 proposes to supersede this ADR.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-RN-1, FR-RN-2, FR-RN-5, FR-HA-3, FR-MCP-1, FR-AC-2, SR-9, ADR-005, ADR-009, ADR-013, ADR-017, [workcell-fit.md](../workcell-fit.md)

## Context

Phase 3 runs Claude Code inside Workcell (ADR-005). The fit answers settle most of how. Workcell launches `claude` with arguments it checks against a denylist. A foreground launch without a terminal gives the container no stdin. Workcell offers no hook input. And Workcell's egress proxy refuses the private address where a node's MCP endpoint would listen ([workcell-fit.md](../workcell-fit.md)).

## Decision

### Launch

- **Each run is one foreground Workcell launch.** It runs `workcell --agent claude` in strict mode with:
  - a read-only container;
  - Workcell's default no-prompt autonomy, because the sandbox is the boundary ([vision principle 2](../vision.md#principles));
  - one of Grapple's Colima profiles;
  - the run's clone as the workspace (ADR-016).
- **Claude Code runs headless.** The arguments are `-p <prompt> --output-format stream-json --verbose --disallowed-tools WebFetch,WebSearch`.
  - The prompt goes in the arguments, because the container has no stdin. It comes right after `-p`, because `--disallowed-tools` takes a variable number of values and would swallow a prompt placed after it.
  - Grapple reads the tool list in the run's first event, `system` `init`, and stops the run if any tool outside the run's list appears. A live run confirmed that the exclusion removes both tools ([workcell-fit.md](../workcell-fit.md#4-excluding-web-fetch-and-search)).
  - The tool exclusion keeps web content out (SR-9, ADR-009). Web search runs on the provider's side, so the egress allowlist can't stop it, and the exclusion is the control.
- **One login per sandbox.** Grapple stages the account's login as `claude_auth` (FR-RN-2). Until Phase 4 it is a portable login (SR-9).

### Checks around launch (FR-RN-5)

1. Grapple runs the same command with `--dry-run` and reads the launch summary. That includes network policy, endpoints, egress enforcement, credential mode, autonomy, container mutability, and profile. Grapple refuses the run if any of them differs from the run's scope. `--inspect` omits the egress fields, so Grapple doesn't use it.
2. Workcell applies the egress rules and starts the proxy before `docker run`, and it stops the launch if either fails. So the prompt never runs before enforcement is in place, even though Grapple can't hold it back.
3. Once the run starts, Grapple reads the run's `launch` record from the profile's audit log and compares it with the dry run. The session record lacks the endpoints and the autonomy, so it isn't enough by itself. On a mismatch Grapple stops the run. The event log records the time between launch and this check, as FR-RN-5 requires when the prompt can't be held.
4. Workcell signs the audit chain only when a session ends, so `workcell session verify` fails on a live run. Grapple runs it after the run stops. A run whose chain fails is recorded as unverified, and its work isn't offered for import until the person looks at it.
5. While the run is live, Grapple watches the run's proxy container, `wc-egress-<session id>`, on the profile's Docker socket, and stops the run if it exits. A dead proxy cuts all egress, but Workcell doesn't notice or record it ([workcell-fit.md](../workcell-fit.md#6-planned-settings-and-the-first-prompt)).

### Output and capabilities

- Grapple parses stream-json from stdout. A result event is a turn end and carries that turn's usage. A usage or rate-limit error becomes the typed event FR-AC-2 needs. Workcell's own messages go to stderr.
- The adapter declares `TurnEnd` and `TurnUsage`. It doesn't declare `SessionResume`, because Workcell rebuilds the harness home at every launch (ADR-017), or `ToolCallHook`, because Workcell has no hook input (FR-HA-3).

### Reaching Grapple's MCP endpoint (fit question 1)

- The node's MCP configuration goes in through `claude_mcp`, Workcell's reviewed input (FR-MCP-1). It names one HTTP endpoint and carries the node's token.
- The fit question 1 spike showed that path is closed twice ([workcell-fit.md](../workcell-fit.md#1-mcp-configuration-reaching-a-host-endpoint)).
  - Claude Code 2.1.325 ignores the `~/.mcp.json` that `claude_mcp` stages.
  - Workcell's proxy refuses the host's private address, whether it's given as an IP or a name.
- **Grapple proposes a two-part Workcell change in the Workcell repo.**
  1. **Make `claude_mcp` take effect.** When `claude_mcp` is staged, Workcell's own provider wrapper passes `--mcp-config` with the staged file and `--strict-mcp-config`, so Claude Code loads that file and no other MCP configuration. People still can't pass `--mcp-config` themselves. This also fixes an input that does nothing today.
  2. **A declared host service.** A launch declares one host port, and the egress proxy forwards to it despite its private-address block. The service is off unless declared, shown in the launch summary, and recorded in the audit log.
- Phase 3a doesn't need MCP. Phase 3b starts once both parts land, or once part 1 lands if Grapple falls back to the file relay below.

### Phone prompts

Graph nodes don't use Claude Code's permission prompts or Remote Control. If the fit question 2 spike works, a later `grapple run --interactive` can launch in Workcell's prompt mode with Remote Control, so the person answers prompts on the phone. Phase 3 doesn't depend on it.

## Alternatives considered

- **Turning the egress proxy off and allowing the host address.** This lost because FR-RN-5 refuses a run with the proxy off, and without the proxy only the profile-wide rules filter traffic.
- **A `.mcp.json` in the clone.** This lost because Workcell denies repo-defined MCP servers unless the launch takes a dated acknowledgment that lowers its assurance. It would also let the agent rewrite its own MCP configuration.
- **A stdio shim that relays MCP calls through files under the clone's `.git` directory.** It needs only part 1 of the change, so it's the fallback if part 2 isn't accepted. It lost as the main path because the daemon would read and write files in a tree the agent controls, where a link can point anywhere the daemon can write, and polling adds latency. If used, every file is opened relative to a directory handle without following links.
- **Putting `mcpServers` in the `claude_auth` file, which Workcell copies to `~/.claude.json`.** This lost because it mixes MCP configuration into the login file and relies on behavior Workcell doesn't promise.
- **Detached Workcell sessions.** They could hold the first prompt, but they run the harness on a pseudo-terminal and relay input a key at a time, which suits the interactive interface, not a stream-json parser.

## Consequences

- Both parts of the Workcell change are on Phase 3b's critical path, or part 1 alone with the file relay. It follows Workcell's own contribution rules, including signed commits and its review workflow.
- Prompts and handoffs pass as arguments, so their size is bounded by the host's argument limit.
- Claude Code's permission prompts don't run under no-prompt autonomy. The sandbox, the tool exclusion, and Grapple's scope checks are the controls.

## Open questions

- How runs map to Colima profiles. Workcell binds a profile to one workspace path, and a new profile prepares its own image, which took 126 seconds in the fit question 3 spike. A fresh clone path per run would pay that every time. Options include a fixed pool of workspace paths, each bound to a profile, or a Workcell change that shares one prepared image across profiles. Phase 3a decides.

- How Grapple passes a prompt too long for the argument limit, e.g. through a staged input file the prompt points to. Phase 3a decides if it comes up.
