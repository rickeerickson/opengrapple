# Grapple vision

- Status: Draft
- Updated: 2026-12-14
- Related: [requirements.md](requirements.md), [plan.md](plan.md), [architecture.md](architecture.md)

## Summary

A developer who uses both Claude Code and Codex runs each one with its own approvals, logs, usage limits, and sandbox settings. Each vendor now covers its own harness well, including control from a phone (see [What vendors ship today](#what-vendors-ship-today)). For local runs on the person's own subscriptions, no tool gives one record and one set of controls across both harnesses, with the boundary enforced outside either one.

Grapple is a planned control plane for agents. It runs agents from any harness inside a boundary it doesn't share with them, records what each one did, and reaches the person wherever they are. When work needs several agents, Grapple runs them as nodes in a graph, scopes each node's lifetime, budget, and capabilities, and lets agents grow the graph without exceeding the scope they were given.

Grapple runs in two modes, and every release supports both. Local mode runs entirely on the person's Mac, steered from the CLI and Signal. Server mode adds an always-on control plane, runners on other hosts, and a mobile/web client. [plan.md](plan.md) builds local mode first, as the proof of concept.

## Problem

These are hypotheses about the first user. The plan builds Grapple without measuring them first, and its [risks](plan.md#risks) table records that choice.

- Work that crosses vendors is stitched together by hand inside a boundary. On the host, the Codex plugin runs a Codex review from inside a Claude Code session. Inside Workcell, which blocks plugins, the same handoff takes separate sessions with no shared record.
- Each vendor's phone control covers only its own harness. Status and stops for the other harness need a different app or the desk.
- Each harness has its own sandbox and permission settings, configured per vendor. [Workcell](https://github.com/omkhar/workcell) puts both harnesses inside one boundary, but nothing ties that boundary to a task and its record.
- Usage limits apply per account and are shared by every tool on it, so a graph of agents can spend an account's limit on one goal.
- Teams that want to offer agents to many people build sandboxing, credential handling, and audit from scratch. The plan leaves this for later.

## What vendors ship today

Checked on 2026-12-09. Vendor features change quickly, so the plan checks them again at the start of each phase.

| Product | What it covers | Source |
| --- | --- | --- |
| Claude Code Remote Control | Server mode accepts sessions started from the Claude app on a phone. `--spawn worktree` gives each session its own git worktree. Permission prompts reach the phone as push notifications once that setting is on. It needs a claude.ai login and doesn't support API keys. | [Remote Control](https://code.claude.com/docs/en/remote-control) |
| Claude Code auto mode | Decides routine permission prompts without asking the person. | [Permission modes](https://code.claude.com/docs/en/permission-modes) |
| `claude -p --max-budget-usd` | Caps the spend of a headless run, subagents included. It works in print mode only, and the cap is a client-side estimate that can overshoot. | [CLI reference](https://code.claude.com/docs/en/cli-reference) |
| Codex remote connections | A phone can start and approve Codex work when the ChatGPT desktop app is the host. The CLI's `remote-control` command is experimental. | [Remote connections](https://learn.chatgpt.com/docs/remote-connections), [CLI commands](https://learn.chatgpt.com/docs/developer-commands?surface=cli) |
| Codex plugin for Claude Code | Adds Codex reviews and tasks to Claude Code. | [openai/codex-plugin-cc](https://github.com/openai/codex-plugin-cc) |
| GitHub Agent HQ | Runs Claude and Codex agents from GitHub, including GitHub Mobile. It bills through GitHub Copilot usage, not the person's Claude or ChatGPT subscriptions. | [GitHub docs](https://docs.github.com/en/copilot/concepts/agents/about-third-party-coding-agents) |
| Workcell | Runs Claude Code, Codex, Copilot CLI, Gemini, or any command in a short-lived microVM per session, on Apple Silicon macOS or on Linux amd64 with KVM. The guest gets a copy of the working directory and is never trusted. An always-on proxy on the host enforces `host:port` egress, answers DNS, and swaps in API keys, so the guest holds only placeholders. It has no modes or argument policy, and doesn't support subscription sign-in yet. | [Workcell](https://github.com/omkhar/workcell) |

## Users

| Persona | Need |
| --- | --- |
| Solo developer (first user) | Run Claude Code and Codex on their own repos inside one boundary, check on and stop runs from a phone, and see what each run did. |
| Team or platform lead (later) | Offer agents to a team with tenancy, policy, approvals, and audit. |
| Harness author (later) | Run their harness under Grapple through a small adapter contract. |

## Principles

1. **Local first.** Everything works on one Mac with no server. Server mode adds reach, runners, and a richer client, and every release keeps local mode working.
2. **Enforce outside the harness.** The sandbox and its egress controls form the boundary. What a harness reports about itself, e.g. usage, tool calls, and transcripts, is untrusted input to Grapple. Harness-native permissions add defense in depth but are never the boundary.
3. **Grow freely, never escalate.** Agents add tasks to the graph without asking, and every parent-to-child edge narrows scope. A child's capabilities are a subset of its parent's, its usage counts against the goal, and its lifetime ends no later than its parent's. Gaining scope takes an explicit approval.
4. **The event log is the record.** Every launch, spawn, grant, denial, and reported tool call is an event with provenance. Status views, the task graph, the mobile/web client, and audit all read the log.
5. **The phone steers; agents run elsewhere.** The phone is where people decide and watch. High-risk decisions need a presence check Signal can't give, so in local mode they happen at the host. In server mode, the mobile/web client gives one with passkey step-up.
6. **Harness-agnostic by capability.** Any harness that runs in the sandbox can run under Grapple. Adapters declare optional capabilities, and Grapple uses only what an adapter declares.

## Core concepts

| Concept | Meaning |
| --- | --- |
| Run | One harness session in one sandbox. `grapple run` starts one, and a node runs as a new run each time it starts or resumes. |
| Goal | A request from a person that roots one task graph. |
| Task graph | Nodes are tasks and edges are `spawned`. Grapple builds the graph from the event log. |
| Node | One task bound to one agent run on one harness, with a scope. |
| Scope | The mounts, egress hosts, staged inputs, capabilities, budget caps, and lifetime attached to a run or node. |
| Default scope | The scope every run starts with, made of its clone, its harness login, Workcell's provider endpoints for that harness, and for a node, Grapple's MCP endpoint. |
| Capability | A named permission that can only be narrowed when passed on, e.g. read a repo, call a tool, or reach a host. |
| Gate | A pending decision recorded on a node, e.g. a capability request. A person resolves it. |
| High-risk grant | Secrets, new egress hosts, push or publish rights, and anything else SR-1 marks. In local mode only the host CLI approves one, with Touch ID. In server mode the mobile/web client can too, with passkey step-up. |
| Gate channel | Where gates and run notices reach a person and their decisions and commands come back. Both modes have the host CLI and Signal, and server mode adds the mobile/web client. |
| Budget | Per-goal counters of model turns, tokens, and tool calls, with a cap per node. Wall-clock limits are deadlines, not budgets. |
| Runtime interface | The contract every way of running an agent implements. It starts a run with a scope and an account, streams events, and stops. Turn-end reporting, per-turn usage, session resume, and a per-tool-call decision hook are optional. |
| Adapter | An implementation of the runtime interface. A CLI adapter wraps a harness CLI such as `claude` or `codex`. A direct-API adapter calls a provider's API. |
| Account | The model-provider login or API key an adapter runs under. Every run that uses it shares its usage limits. |
| Control plane | The part of Grapple that holds the event log, the scheduler, the gate service, and the API. In local mode it runs in the daemon on the Mac, and in server mode as a container on an always-on host. |
| Runner | The part of Grapple that runs nodes in sandboxes on one host. The Mac runner uses Workcell. From Phase 4, Linux runners use the sandbox ADR-018 designs. |
| Local mode | Grapple entirely on the person's Mac. One daemon holds the control plane and the Mac runner, and the person steers it from the CLI and Signal. |
| Server mode | From Phase 4. The control plane on an always-on host, with runners that connect out to it, and from Phase 5 a mobile/web client. |
| Tenant and workspace | Later. Isolation boundaries for people, policy, credentials, and billing. |
| Knowledge graph | Later, and only if a phase shows the need. Facts and artifacts with provenance that persist across goals. |

## How it works

Grapple has two modes, and every release supports both. They share one API and one event model, so the CLI works the same in either.

### Local mode

1. The person runs `grapple run --agent claude --repo ~/src/payments "Add retry logic to the payments client"`. That starts a goal with one root node.
2. Grapple clones the repo to a new branch and starts Claude Code in its own Workcell sandbox. The sandbox holds only the clone and the Claude login. Its egress allows only Workcell's Anthropic endpoints and Grapple's MCP endpoint for the node.
3. Claude Code works inside that boundary, native subagents included. Claude Code runs with its prompts off, and Workcell's boundary is the only check. Remote Control, which would carry prompts to the phone, waits until Workcell supports a subscription sign-in (ADR-021).
4. Claude Code spawns a Codex node to review its branch, with a narrower scope, and calls `wait`. Grapple ends the turn, stops the sandbox, and resumes the node in a new sandbox when the review finishes, from its own transcript where the sandbox carries one and from a handoff otherwise.
5. The Codex node asks to read a second repo the person owns. That's a low-risk grant, so the gate goes to Signal. A request for a secret or a new egress host would wait for the host CLI and Touch ID instead.
6. Signal tells the person when the goal starts, ends, fails, or hits a usage limit. A quote-reply with the code from the start message stops it.
7. When the goal ends, `grapple import` fetches its branch into a repo the host owns, from a git bundle made inside the sandbox. It lists changed files that run code or steer agents, and the person reviews them before pushing from the host.
8. `grapple status` shows the tree, built from the event log. `grapple logs` shows each node's launch scope, gates, Signal commands, Workcell's egress denies, and the usage each harness reported, marked as harness-reported.

### Server mode

Server mode arrives in Phase 4, and its mobile/web client in Phase 5.

1. The control plane runs as a container on an always-on host. The Mac runner and Linux runners connect out to it over Tailscale.
2. The person starts a goal from the mobile/web client, or from the CLI, which uses the same API as in local mode.
3. The control plane places each node on a runner by its labels. Nodes on the Mac run in Workcell, and nodes on a Linux runner run in that runner's sandbox.
4. Runs use brokered logins, so no sandbox holds a portable login.
5. The client shows the inbox, the graph, and live logs. The person approves low-risk gates there or over Signal, and high-risk gates there with passkey step-up or at the host CLI with Touch ID.

## Node lifecycle

A node moves through `pending`, `running`, and `waiting` (on gates, children, or an account's usage limit). It ends in `completed`, `failed`, `expired` (lifetime or budget ran out), or `killed`. A node whose harness process stops without a recorded turn end becomes `interrupted`, and only a person retries or kills it. When a node ends for any reason, Grapple stops every descendant that hasn't ended. A waiting node holds no sandbox and no account slot.

## Safety model

### Enforced outside the harness

- **Sandbox per run.** Workcell runs each harness in its own microVM, with a copy of the run's clone and a read-only tools cache, and nothing else from the host (ADR-020). Grapple's launch wrapper runs the harness as a non-root user. Runs at once each get their own VM and allowlist. If Workcell allows it, Workcell runs under the gate service's macOS user, so the person's own processes can't change a live run. From Phase 4, Linux runners use the sandbox ADR-018 designs.
- **Egress.** The guest has no network device, and vsock is its only channel to the host. Workcell's proxy on the host allows only listed `host:port` entries, answers DNS only for them, and refuses every host and private address. Grapple checks Workcell's planned scope before launch, refuses the run on any mismatch with the run's scope, and holds the task until the live session's audit log verifies.
- **Work import.** Work leaves the sandbox only as a git bundle made inside it. The host fetches the bundle into a repo it owns, with object checks, into a ref namespace for that run. It never runs git against a repo a node wrote, so hooks and config a node plants never run on the host. The next run clones from the host-owned repo.
- **Fail closed.** If Workcell can't confirm the boundary, the run doesn't start, or stops at once. If the gate service is unavailable, pending approvals are denied.

### Approvals and commands

- Grapple doesn't relay a harness's own permission prompts. Workcell v2 would let Grapple pass the hook a relay needs, but the decision needs a host channel Grapple hasn't built (ADR-021). Remote Control would carry Claude Code's prompts to the phone on a vendor path Grapple doesn't see or log, and it waits until Workcell supports a subscription sign-in. Grapple's own gates cover capability requests from nodes.
- Signal carries notices, stop commands, and low-risk approvals. Grapple accepts a decision or command only as a quote-reply to its message, carrying that message's single-use code, from the approver's primary device, under the identity key pinned at setup. Signal Desktop is a linked device, so its replies don't count.
- A change to the pinned Signal key needs administrator authentication on the host. In local mode, only the host CLI approves high-risk grants, and every decision from it needs a signature from a key that requires Touch ID for each use. In server mode, the mobile/web client can approve one with passkey step-up.
- The gate service, signal-cli, and the default scope belong to a separate macOS user. Agents the person runs directly on the host, outside Grapple, can't reach the channel's credentials, write decisions, or widen the default scope.

### Accepted risks until Phase 4

Workcell gives the guest only a placeholder for the harness credential and swaps in the real value at its proxy, so a node can use the credential while it runs but can't copy it out (ADR-020). Workspace data can still leave through the provider API. When a run uses Remote Control, any device signed in to the person's claude.ai account can send that session messages and answer its prompts, outside Grapple's record and Signal's device check. Every coding node therefore holds private data and a provider connection it can use with the person's account. The plan accepts this risk until Phase 4, with limits:

- One harness credential per sandbox.
- No untrusted input. Runs work only on the person's own repos, with no web fetch or search tools, no package registries, and no egress host the person hasn't declared as trusted (ADR-023). Claude Code's web search runs on Anthropic's side, past the egress allowlist, so the run excludes it. A task that needs untrusted input doesn't run under Grapple until then.
- Each run records which credential it used and how it was bound.
- Once Phase 4 brokers logins on every runner, the person rotates every credential Grapple used.

From Phase 4, every runner brokers credentials, through Workcell or [Warden](https://github.com/rickeerickson/warden) (ADR-006), so no sandbox on any runner holds a portable login. API keys bill per token and don't support Remote Control, so ADR-006 records the option the person takes and its cost.

### Graph rules

- **Capability narrowing.** Grapple rejects a spawn that asks for more than the parent holds.
- **Lifetime bounds.** A child's deadline is no later than its parent's.
- **Budget caps.** Goal counters with per-node caps. Grapple counts what the harness reports, stops a run at the first report past a cap, and records the overshoot.
- **Lethal trifecta.** Simon Willison's [lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) is access to private data, exposure to untrusted content, and a way to send data out. Every coding node already holds a form of all three through its login, its repo, and its provider connection. Grapple treats any grant that adds to them as high-risk (SR-1). ADR-023 defines which sources count as untrusted.

## Adapter capabilities

Every adapter can start a run with a scope and an account, stream events, and stop. The rest is optional, and Grapple uses only what an adapter declares.

| Capability | Needed for | Claude Code (`claude`) | Codex (`codex exec --json`) | Generic CLI |
| --- | --- | --- | --- | --- |
| Turn-end reporting | Spawn and wait | Yes | Yes | No |
| Per-turn usage | Budgets | Yes | Yes | No |
| Session resume | Keeping the conversation across a wait | Where the sandbox carries transcripts (ADR-017) | Where the sandbox carries transcripts (ADR-017) | No |
| Per-tool-call decision hook | Approvals for each tool call | Yes, through hooks, where the sandbox allows them | No | No |

Workcell's proxy refuses every host address, so a node reaches Grapple's MCP endpoint over its run's stdin and stdout, through a relay Grapple puts in the sandbox (ADR-021). Workcell v2 lets Grapple pass a hook, but the hook's decisions would need the same channel, so the Claude Code adapter doesn't declare the decision hook in Phase 3. Neither adapter declares session resume until native resume works on Workcell v2 (ADR-022). Without it, a node resumes from a handoff.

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
| Grapple | Claude Code and Codex runs on the person's own subscriptions, with one record across both | Signal in both modes, plus a mobile/web client in server mode | Workcell on the Mac and a Linux sandbox on other runners, plus decisions only the host or a passkey can make |

## Non-goals

- **An agent framework.** Grapple doesn't define how an agent reasons. It runs agents that already exist.
- **A model host.** Model serving stays with providers, Ollama, and vLLM.
- **An editor on the phone.** The phone steers and reviews; it doesn't edit code.
- **A general workflow engine.** Non-agent jobs belong in Temporal, Airflow, or CI.

## What success looks like

For the proof of concept, success is the person doing their own agent work through local Grapple, within SR-9's limits. The work crosses Claude Code and Codex with one record, stops and low-risk approvals come over Signal, and high-risk grants happen only at the host.

For the finished product:

- In local mode, the person runs cross-vendor work from the Mac, steers it over Signal, and approves high-risk grants at the host, with no server.
- In server mode, the person also starts and steers work from a phone or a browser, approves high-risk grants there with passkey step-up, and runs work off the Mac.
- A node subverted by a prompt injection can't act outside its scope, and the event log shows what it tried, as far as the boundary can see.
- For any goal, the log answers what ran, under which login and scope, what it touched, and what each harness reported it used.

## Proof of concept

The proof of concept is plan Phase 3, local mode. Phases 1 and 2 design it and test its experience first. It runs for one person on an Apple Silicon Mac. It costs a phone number for the Signal bot, OpenAI API usage for Codex (ADR-024), and Anthropic API usage unless Claude Code can run on the person's subscription (ADR-021).

- **Runtimes.** The `claude` CLI on an API key, or on the person's subscription if the real-token check passes, with one credential per sandbox (ADR-021). Codex runs on an API key (ADR-024). A direct-API adapter can replace a CLI adapter later behind the same runtime interface.
- **Sandbox.** Workcell v2, with a microVM per run (ADR-020).
- **Phone.** Signal for notices, stops, and low-risk approvals. Remote Control for Claude Code prompts waits until Workcell supports a subscription sign-in. High-risk grants go to the host CLI with Touch ID. signal-cli connects out, so the Mac needs no public address.
- **Waiting.** A CLI run ends when its turn ends. A node that waits ends its turn, Grapple stops its sandbox, and Grapple resumes the node in a new sandbox once every blocker resolves, from its own transcript where the sandbox carries one and from a handoff otherwise (ADR-017).
- **Not in the proof of concept.** Containers for Grapple's own services; remote runners, including a cloud VM; the server and the mobile/web client; the credential broker; local models through Ollama; the knowledge graph; direct-API adapters; and multi-tenancy.

## Open questions

Each question has a proposed default, or the decision where an ADR has settled it. [plan.md](plan.md) lists the ADR and the phase for each one.

1. **First user.** A solo developer, already decided. Tenant fields arrive with Phase 3 storage.
2. **Sandbox and broker.** Local mode uses Workcell. Still open is whether Workcell or Warden brokers OAuth logins in Phase 4 (ADR-006).
3. **Graph lifetime.** Proposed: one task graph per goal. A knowledge graph only if a phase shows the need.
4. **Child harness and model choice.** Decided in ADR-008: the parent proposes a harness and model, and policy approves or rejects with a reason.
5. **Mobile/web client.** Proposed: a PWA over Tailscale. ADR-010 settles its form from the Phase 2 mockup tests.
6. **Remote runners.** Proposed: Phase 4 designs the runner endpoint, node placement, and a sandbox for Linux hosts together (ADR-018).
7. **Direct-API adapter.** Grapple is written in Go, and the vendor agent SDKs are Python and TypeScript. Proposed: when hosted use needs API keys, choose between an SDK in a sidecar process and a minimal Go loop.
8. **Deployment modes.** Decided in ADR-019: one `grapple` binary with a control plane and a runner. In local mode, one native daemon runs both and serves the API on a local socket. In server mode, the control plane runs as a container and serves the same API over Tailscale with HTTPS (ADR-019).
9. **Moving between modes.** Decided in ADR-019: a person moves from local mode to server mode by exporting the event log and importing it into the server, with no other migration (ADR-019).
