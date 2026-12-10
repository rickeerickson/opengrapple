# Grapple vision

- Status: Draft
- Updated: 2026-12-09
- Related: [requirements.md](requirements.md), [plan.md](plan.md)

## Summary

A developer who uses both Claude Code and Codex runs each one with its own approvals, logs, usage limits, and sandbox settings. Each vendor now covers its own harness well, including control from a phone (see [What vendors ship today](#what-vendors-ship-today)). For local runs on the person's own subscriptions, no tool gives one record and one set of controls across both harnesses, with the boundary enforced outside either one.

Grapple is a planned control plane for agents. It runs agents from any harness inside a boundary it doesn't share with them, records what each one did, and reaches the person wherever they are. If the first user needs several agents working together, Grapple runs them as nodes in a graph, scopes each node's lifetime, budget, and capabilities, and lets agents grow the graph without exceeding the scope they were given.

The proof of concept first tests whether that gap costs its first user enough work to justify the graph engine. [plan.md](plan.md#phase-1-decision-criteria) fixes the criteria for continuing, pivoting, or stopping.

## Problem

These are hypotheses about the first user. Phase 1 of the plan measures them.

- Work that crosses vendors is stitched together by hand inside a boundary. On the host, the Codex plugin runs a Codex review from inside a Claude Code session. Inside Workcell, which blocks plugins, the same handoff takes separate sessions with no shared record.
- Each vendor's phone control covers only its own harness. Status and stops for the other harness need a different app or the desk.
- Each harness has its own sandbox and permission settings, configured per vendor. [Workcell](https://github.com/omkhar/workcell) puts both harnesses inside one boundary, but nothing ties that boundary to a task and its record.
- Usage limits apply per account and are shared by every tool on it. Whether limit hits cost the first user work is an open question, so budgets wait for Phase 1 data.
- Teams that want to offer agents to many people build sandboxing, credential handling, and audit from scratch. This comes after the proof of concept.

## What vendors ship today

Checked on 2026-12-09. Vendor features change quickly, so each decision record checks them again.

| Product | What it covers | Source |
| --- | --- | --- |
| Claude Code Remote Control | Server mode accepts sessions started from the Claude app on a phone. `--spawn worktree` gives each session its own git worktree. Permission prompts reach the phone as push notifications once that setting is on. It needs a claude.ai login and doesn't support API keys. | [Remote Control](https://code.claude.com/docs/en/remote-control) |
| Claude Code auto mode | Decides routine permission prompts without asking the person. | [Permission modes](https://code.claude.com/docs/en/permission-modes) |
| `claude -p --max-budget-usd` | Caps the spend of a headless run, subagents included. It works in print mode only, and the cap is a client-side estimate that can overshoot. | [CLI reference](https://code.claude.com/docs/en/cli-reference) |
| Codex remote connections | A phone can start and approve Codex work when the ChatGPT desktop app is the host. The CLI's `remote-control` command is experimental. | [Remote connections](https://learn.chatgpt.com/docs/remote-connections), [CLI commands](https://learn.chatgpt.com/docs/developer-commands?surface=cli) |
| Codex plugin for Claude Code | Adds Codex reviews and tasks to Claude Code. | [openai/codex-plugin-cc](https://github.com/openai/codex-plugin-cc) |
| GitHub Agent HQ | Runs Claude and Codex agents from GitHub, including GitHub Mobile. It bills through GitHub Copilot usage, not the person's Claude or ChatGPT subscriptions. | [GitHub docs](https://docs.github.com/en/copilot/concepts/agents/about-third-party-coding-agents) |
| Workcell | Runs Codex, Claude Code, Copilot CLI, and Gemini in a hardened container inside a Colima VM on Apple Silicon macOS, with fail-closed `host:port` egress through a per-session proxy. It brokers API keys in proxy sessions so they never enter the container, and keeps OAuth logins inside the container. Agents run with their prompts off by default, and a prompt mode exists. It blocks plugins, hooks, settings files, and permission-prompt tools, and admits MCP configuration only through a reviewed input. | [Workcell](https://github.com/omkhar/workcell) |

## Users

| Persona | Need |
| --- | --- |
| Solo developer (first user) | Run Claude Code and Codex on their own repos inside one boundary, check on and stop runs from a phone, and see what each run did. |
| Team or platform lead (later) | Offer agents to a team with tenancy, policy, approvals, and audit. |
| Harness author (later) | Run their harness under Grapple through a small adapter contract. |

## Principles

1. **Measure before building.** Work past the Phase 1 baseline, and past the proof of concept, starts only on a recorded decision that applies criteria fixed in advance.
2. **Enforce outside the harness.** The sandbox and its egress controls form the boundary. What a harness reports about itself, e.g. usage, tool calls, and transcripts, is untrusted input to Grapple. Harness-native permissions add defense in depth but are never the boundary.
3. **Grow freely, never escalate.** When Grapple runs a graph, agents add tasks without asking, and every parent-to-child edge narrows scope. A child's capabilities are a subset of its parent's, its usage counts against the goal, and its lifetime ends no later than its parent's. Gaining scope takes an explicit approval.
4. **The event log is the record.** Every launch, spawn, grant, denial, and reported tool call is an event with provenance. Status views, the task graph, and audit all read the log.
5. **The phone steers; agents run elsewhere.** The phone is where people decide and watch. High-risk decisions need a presence check the phone channel can't give yet, so they happen at the host.
6. **Harness-agnostic by capability.** Any harness that runs in the sandbox can run under Grapple. Adapters declare optional capabilities, and Grapple uses only what an adapter declares.

## Core concepts

| Concept | Meaning |
| --- | --- |
| Run | One harness session in one sandbox, started by `grapple run`. Phase 1 runs stand alone. From Phase 2, a run is a node. |
| Goal | From Phase 2, a request from a person that roots one task graph. |
| Task graph | From Phase 2. Nodes are tasks and edges are `spawned`. Grapple builds the graph from the event log. |
| Node | One task bound to one agent run on one harness, with a scope. |
| Scope | The mounts, egress hosts, staged inputs, capabilities, budget caps, and lifetime attached to a run or node. |
| Default scope | The scope every run starts with, made of its clone, its harness login, and Workcell's provider endpoints for that harness. From Phase 2 it adds Grapple's MCP endpoint. |
| Capability | A named permission that can only be narrowed when passed on, e.g. read a repo, call a tool, or reach a host. |
| Gate | From Phase 2, a pending decision recorded on a node, e.g. a capability request. A person resolves it. |
| High-risk grant | Secrets, new egress hosts, push or publish rights, and anything else SR-1 marks. Only the host CLI approves one, with a presence check, until a passkey page or a phone client with passkey step-up exists. |
| Gate channel | Where gates and run notices reach a person and their decisions and commands come back, either the host CLI or Signal. |
| Budget | From Phase 2, and only if Phase 1 shows the need. Per-goal counters of turns, tokens, and tool calls, with a cap per node. Wall-clock limits are deadlines, not budgets. |
| Runtime interface | The contract every way of running an agent implements. It starts a run with a scope and an account, streams events, and stops. Per-turn usage, session resume, and a per-tool-call decision hook are optional. |
| Adapter | An implementation of the runtime interface. A CLI adapter wraps a harness CLI such as `claude` or `codex`. A direct-API adapter calls a provider's API. |
| Account | The model-provider login or API key an adapter runs under. Every run that uses it shares its usage limits. |
| Tenant and workspace | Later. Isolation boundaries for people, policy, credentials, and billing. |
| Knowledge graph | Later, and only if a phase shows the need. Facts and artifacts with provenance that persist across goals. |
| Runner | Later. A host other than the person's Mac that executes nodes. |

## How it works

### Phase 1: one run at a time

1. The person runs `grapple run --agent claude --repo ~/src/payments "Add retry logic to the payments client"`.
2. Grapple clones the repo to a new branch and starts Claude Code in its own Workcell sandbox. The sandbox holds only the clone and the Claude login. Its egress allows only Workcell's Anthropic endpoints.
3. Claude Code works inside that boundary, native subagents included. If the person started the run in Workcell's prompt mode and Remote Control works inside Workcell, permission prompts reach the phone through the Claude app. Otherwise Claude Code runs with its prompts off, and Workcell's boundary is the only check.
4. Signal tells the person when the run starts, ends, fails, or hits a usage limit. A quote-reply with the code from the start message stops it.
5. When the run ends, `grapple import` fetches its branch into a repo the host owns, from a git bundle made inside the sandbox. It lists changed files that run code or steer agents, and the person reviews them.
6. The person runs `grapple run --agent codex --repo ~/src/payments --branch <imported-branch> "Review this branch"`. Codex runs in a second sandbox, on a clone of the host-owned repo, with only the Codex login.
7. After importing the review, the person pushes from the host. `grapple logs` shows both runs with their launch scope, Signal commands, Workcell's egress denies, and the usage each harness reported, marked as harness-reported.

The person chains runs by hand in Phase 1. The baseline log records each time they wanted Grapple to do it for them.

### Phase 2, if Phase 1 says continue

This example is illustrative. The Phase 1 log decides which flows Phase 2 builds.

1. `grapple run` creates a root node. Claude Code in that node reaches Grapple's MCP server through a configuration staged by Workcell.
2. Claude Code spawns a Codex node to review its branch, with a narrower scope, and calls `wait`. Grapple ends the turn, stops the sandbox, and resumes the session in a new sandbox when the review finishes.
3. The Codex node asks to read a second repo the person owns. That's a low-risk grant, so the gate goes to Signal. A request for a secret or a new egress host would wait for the host CLI and Touch ID instead.
4. `grapple status` shows the tree, built from the event log, with each node's state, scope, and reported usage.

## Node lifecycle

From Phase 2, a node moves through `pending`, `running`, and `waiting` (on gates, children, or an account's usage limit). It ends in `completed`, `failed`, `expired` (lifetime or budget ran out), or `killed`. A node whose harness process stops without a recorded turn end becomes `interrupted`, and only a person retries or kills it. When a node ends for any reason, Grapple stops every descendant that hasn't ended. A waiting node holds no sandbox and no account slot.

## Safety model

### Enforced outside the harness

- **Sandbox per run.** Workcell strict mode runs each harness as a non-root user in a hardened container. Grapple's runs share one Colima VM and one Colima profile that only Grapple uses. Each container mounts only the run's clone and its staged inputs, and the container is read-only to package managers. A launch replaces the allowlist for every container in the profile, so Phase 1 runs one sandbox at a time. If Workcell allows it, Workcell and the profile run under the gate service's macOS user, so the person's own processes can't change a live run.
- **Egress.** Workcell's firewall drops all egress except allowlisted `host:port` entries, routes egress through a per-session proxy, and resolves DNS through that proxy. Grapple checks Workcell's planned settings before launch and its launch summary as the run starts, and stops the run on any mismatch with the run's scope.
- **Work import.** Work leaves the sandbox only as a git bundle made inside it. The host fetches the bundle into a repo it owns, with object checks, into a ref namespace for that run. It never runs git against a repo a node wrote, so hooks and config a node plants never run on the host. The next run clones from the host-owned repo.
- **Fail closed.** If Workcell can't confirm the boundary, the run doesn't start, or stops at once. From Phase 2, if the gate service is unavailable, pending approvals are denied.

### Approvals and commands

- In Phase 1, Grapple makes no approval decisions inside a run. Workcell blocks the flags and settings a Grapple relay would need. In Workcell's prompt mode, Claude Code's permission prompts can reach the phone through Remote Control, a vendor path Grapple doesn't see or log.
- Signal carries run notices and stop commands in Phase 1, and low-risk approvals from Phase 2. Grapple accepts a decision or command only as a quote-reply to its message, carrying that message's single-use code, from the approver's primary device, under the identity key pinned at setup. Signal Desktop is a linked device, so its replies don't count.
- A change to the pinned Signal key needs administrator authentication on the host. From Phase 2, only the host CLI approves high-risk grants, and every decision from it needs a signature from a key that requires Touch ID for each use.
- The gate service, signal-cli, and the default scope belong to a separate macOS user. Agents the person runs directly on the host, outside Grapple, can't reach the channel's credentials, write decisions, or widen the default scope.

### Accepted proof-of-concept risks

Workcell keeps OAuth logins inside the sandbox, so a node can use and copy its harness login. Workspace data can also leave through the provider API. Workcell's proxy checks only the TLS server name on hosts it doesn't decrypt, so other origins behind an allowed CDN host stay reachable through domain fronting ([Workcell residual risks](https://github.com/omkhar/workcell/blob/main/docs/security/credential-broker-residual-risk.md)). When a run uses Remote Control, any device signed in to the person's claude.ai account can send that session messages and answer its prompts, outside Grapple's record and Signal's device check. Every coding node therefore holds private data, a provider connection, and a portable login. The proof of concept accepts this risk with limits:

- One harness login per sandbox.
- No untrusted input. Runs work only on the person's own repos, with no web fetch or search tools and no package registries. Claude Code's web search runs on Anthropic's side, past the egress allowlist, so the run excludes it. A task that needs untrusted input doesn't run under Grapple during the proof of concept.
- Each run records which login it used and how the login reached the sandbox.
- The person rotates every login used when the proof of concept ends, at whichever decision record ends it.

After the proof of concept, no sandbox holds a portable login. If Grapple stays in use, its runs move to brokered credentials, through Workcell's API-key broker today or through OAuth brokering in Workcell or [Warden](https://github.com/rickeerickson/warden) later. API keys bill per token and don't support Remote Control, so the decision record names the option the person takes and its cost.

### From Phase 2

- **Capability narrowing.** Grapple rejects a spawn that asks for more than the parent holds.
- **Lifetime bounds.** A child's deadline is no later than its parent's.
- **Budget caps.** If Phase 1 shows the need, goal counters with per-node caps. Concurrent turns can overshoot a cap by at most the turns in progress, and Grapple records the overshoot.
- **Lethal trifecta.** Simon Willison's [lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) is access to private data, exposure to untrusted content, and a way to send data out. Every coding node already holds a form of all three through its login, its repo, and its provider connection. Grapple treats any grant that adds to them as high-risk (SR-1). ADR-009 defines which sources count as untrusted.

## Adapter capabilities

Every adapter can start a run with a scope and an account, stream events, and stop. The rest is optional, and Grapple uses only what an adapter declares.

| Capability | Needed for | Claude Code (`claude`) | Codex (`codex exec --json`) | Generic CLI |
| --- | --- | --- | --- | --- |
| Per-turn usage | Budgets | Yes | Yes | No |
| Session resume | Spawn and wait | Yes | Yes | No |
| Per-tool-call decision hook | Approvals for each tool call | Yes, through hooks, where the sandbox allows them | No | No |

Inside Workcell, MCP configuration reaches a harness only through Workcell's reviewed `claude_mcp` input, and Workcell offers no input for hooks. Phase 1 tests whether the MCP input can reach Grapple on the host. Under Workcell today, the Claude Code adapter doesn't declare the decision hook.

## Positioning

| Tool | What it runs | Phone control | Boundary |
| --- | --- | --- | --- |
| LangGraph | LLM calls and tools in a graph a developer writes, which can fan out at runtime | Whatever the app builds on its interrupts | The app's own process |
| Temporal | Durable workflow code, which can start child workflows at runtime | Whatever the app builds on its signals | None specific to agents |
| Claude Code | One harness, with subagents | Remote Control | Its OS sandbox and permission settings |
| Codex | One harness | Through the ChatGPT desktop app | Its sandbox settings |
| Codex plugin for Claude Code | Codex reviews and tasks inside Claude Code | Through Claude Code | Claude Code's |
| GitHub Agent HQ | Claude and Codex agents started from GitHub, billed through Copilot | GitHub Mobile | GitHub's |
| OpenClaw | One personal assistant with broad local access | Chat apps, including Signal | The host, with an optional tool sandbox |
| Workcell | Codex, Claude Code, Copilot CLI, and Gemini | None of its own | VM, container, egress allowlist, and key broker |
| Grapple | Claude Code and Codex runs inside Workcell on the person's own subscriptions, with one record across both | Signal for notices, stops, and low-risk approvals | Workcell, plus decisions only the host can make |

## Non-goals

- **An agent framework.** Grapple doesn't define how an agent reasons. It runs agents that already exist.
- **A model host.** Model serving stays with providers, Ollama, and vLLM.
- **An editor on the phone.** The phone steers and reviews; it doesn't edit code.
- **A general workflow engine.** Non-agent jobs belong in Temporal, Airflow, or CI.

## What success looks like

For the proof of concept, success is a decision backed by data. Phase 1 ends with pivot to Workcell, continue, wrapper is enough, or stop, against criteria fixed in [plan.md](plan.md#phase-1-decision-criteria). Stopping early counts as success.

If the project continues after the proof of concept:

- The person starts and steers cross-vendor work from a phone and approves high-risk grants without weakening the presence check.
- A node subverted by a prompt injection can't act outside its scope, and the event log shows what it tried, as far as the boundary can see.
- For any goal, the log answers what ran, under which login and scope, what it touched, and what each harness reported it used.

## Proof of concept

The proof of concept is plan Phases 1 to 3. It runs for one person on an Apple Silicon Mac, the only host Workcell launches on. It costs nothing beyond the person's existing Claude and ChatGPT subscriptions and a phone number for the Signal bot.

- **Runtimes.** The `claude` and `codex` CLIs on the person's subscriptions, one login per sandbox. A direct-API adapter can replace a CLI adapter later behind the same runtime interface.
- **Sandbox.** Workcell strict mode with a read-only container.
- **Phone.** In Phase 1, Remote Control for Claude Code prompts where it works inside Workcell, and Signal for run notices and stops. From Phase 2, Signal for low-risk approvals and the host CLI with Touch ID for high-risk ones. signal-cli connects out, so the Mac needs no public address.
- **Waiting, from Phase 2.** A CLI run ends when its turn ends. A node that waits ends its turn, Grapple stops its sandbox, and Grapple resumes the session in a new sandbox once every blocker resolves. ADR-017 settles how.
- **Not in the proof of concept.** Remote runners, including a cloud VM; local models through Ollama; a mobile app; the knowledge graph; the credential broker; direct-API adapters; and multi-tenancy.

## Open questions

Each question has a proposed default. [plan.md](plan.md) lists the ADR and the phase that settles each one.

1. **First user.** A solo developer, already decided. Tenant fields arrive with Phase 2 storage.
2. **Sandbox and broker.** The proof of concept uses Workcell. Still open is whether Workcell or Warden brokers OAuth logins after it (ADR-006).
3. **Graph lifetime.** Proposed: one task graph per goal. A knowledge graph only if a phase shows the need.
4. **Child harness and model choice.** Proposed: the parent proposes a harness and model, and policy approves or overrides.
5. **Phone client.** The proof of concept uses Signal, and adds a passkey approval page over Tailscale only if Phase 1 shows high-risk approvals needed away from the desk. After the proof of concept, ADR-010 chooses between a PWA and an extended chat channel.
6. **Remote runners.** Proposed: Phase 4 designs the runner endpoint, node placement, and a sandbox for Linux hosts together (ADR-018).
7. **Direct-API adapter.** Grapple is written in Go, and the vendor agent SDKs are Python and TypeScript. Proposed: when hosted use needs API keys, choose between an SDK in a sidecar process and a minimal Go loop.
