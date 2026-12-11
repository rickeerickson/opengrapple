# ADR-007: Claude Code integration

- Status: Proposed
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

### Output and capabilities

- Grapple parses stream-json from stdout. A result event is a turn end and carries that turn's usage. A usage or rate-limit error becomes the typed event FR-AC-2 needs. Workcell's own messages go to stderr.
- The adapter declares `TurnEnd` and `TurnUsage`. It doesn't declare `SessionResume`, because Workcell rebuilds the harness home at every launch (ADR-017), or `ToolCallHook`, because Workcell has no hook input (FR-HA-3).

### Reaching Grapple's MCP endpoint (fit question 1)

- The node's MCP configuration goes in through `claude_mcp`, Workcell's reviewed input (FR-MCP-1). It names one HTTP endpoint and carries the node's token.
- That path has two gaps. Workcell's proxy refuses the Colima host address. And from source, it's unknown whether Claude Code loads `~/.mcp.json` while it works in `/workspace`.
- **Grapple proposes a Workcell change in the Workcell repo.** A launch would declare one host service, a single port on the Colima host interface, and the egress proxy would forward to it. The service would be off unless declared, shown in the launch summary, and recorded in the audit log. If the spike shows Claude Code doesn't load `~/.mcp.json`, the same change also stages the configuration where Claude Code reads user-scope MCP servers.
- Phase 3a doesn't need MCP. Phase 3b starts on this change, or on the fallback below if the change isn't accepted.

### Phone prompts

Graph nodes don't use Claude Code's permission prompts or Remote Control. If the fit question 2 spike works, a later `grapple run --interactive` can launch in Workcell's prompt mode with Remote Control, so the person answers prompts on the phone. Phase 3 doesn't depend on it.

## Alternatives considered

- **Turning the egress proxy off and allowing the host address.** This lost because FR-RN-5 refuses a run with the proxy off, and without the proxy only the profile-wide rules filter traffic.
- **A `.mcp.json` in the clone.** This lost because Workcell denies repo-defined MCP servers unless the launch takes a dated acknowledgment that lowers its assurance. It would also let the agent rewrite its own MCP configuration.
- **A stdio shim that relays MCP calls through files under the clone's `.git` directory.** It needs no Workcell change, so it's the fallback. It lost as the main path because the daemon would read and write files in a tree the agent controls, where a link can point anywhere the daemon can write, and polling adds latency. If used, every file is opened relative to a directory handle without following links.
- **Detached Workcell sessions.** They could hold the first prompt, but they run the harness on a pseudo-terminal and relay input a key at a time, which suits the interactive interface, not a stream-json parser.

## Consequences

- The Workcell change is on Phase 3b's critical path. It follows Workcell's own contribution rules, including signed commits and its review workflow.
- Prompts and handoffs pass as arguments, so their size is bounded by the host's argument limit.
- Claude Code's permission prompts don't run under no-prompt autonomy. The sandbox, the tool exclusion, and Grapple's scope checks are the controls.

## Open questions

- How Grapple passes a prompt too long for the argument limit, e.g. through a staged input file the prompt points to. Phase 3a decides if it comes up.
