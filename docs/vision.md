# Grapple vision

- Status: Draft
- Updated: 2026-12-09
- Related: [requirements.md](requirements.md), [plan.md](plan.md)

## Summary

People who run more than one AI agent today juggle a separate tool for each harness. Claude Code runs in one terminal, Codex in another, an open-weight model in a third. Each one has its own permission model, its own logs, and its own idea of when work is done. None of them knows what the others are doing, and none of them can be started, watched, or stopped safely from a phone.

Grapple is a control plane for agents. A person gives it a goal. Grapple runs agents from any harness as nodes in a graph, scopes each node's lifetime, budget, and capabilities, and lets agents grow the graph of tasks and knowledge without exceeding the scope they were given. People steer from a mobile app or the `grapple` CLI.

## Problem

- Developers who run several agents in parallel lose track of what each agent is doing, what it costs, and what it touched.
- Each harness enforces permissions differently and inside its own process. A prompt injection that subverts the harness also subverts the permissions.
- Agents that split work into subagents do it inside one harness on one machine. Fan-out has no shared budget, so a runaway decomposition spends money before anyone notices.
- Agent work outlives a laptop session. Today people either sit at the terminal to approve tool calls or grant broad permissions up front so the agent never blocks.
- Teams that want to offer agents to many users build sandboxing, credential handling, and audit from scratch.

## Users

| Persona | Need |
| --- | --- |
| Solo developer (first user) | Run coding agents across harnesses on their own repos. Start work and approve escalations from a phone. See cost and provenance per agent. |
| Team or platform lead | Offer agents to a team with tenancy, policy, approvals, and audit. |
| Harness author | Run their harness under Grapple through a small adapter contract. |

## Principles

1. **Grow freely, never escalate.** Agents add tasks and knowledge without asking. Every parent-to-child edge narrows scope. A child's capabilities are a subset of its parent's, its budget comes out of the parent's remainder, and its lifetime ends no later than the parent's. Gaining scope takes an explicit approval.
2. **Enforce outside the harness.** The sandbox, egress proxy, and credential broker form the boundary. Harness-native permissions add defense in depth but are never the boundary.
3. **Harness-agnostic by contract.** Any harness that runs in a sandbox and speaks MCP can be a node. Harnesses that expose more get more control, described by adapter tiers.
4. **The graph is the record.** Every spawn, grant, denial, tool call, fact, and artifact is a node or an edge with provenance. Monitoring, audit, cost, and replay all read the same graph.
5. **The phone steers; runners execute.** The mobile app is where people decide (approve, answer, redirect, stop) and watch. Agents never run on the phone.
6. **Durable by default.** A goal survives client disconnects and runner restarts. Nobody keeps a laptop open for an agent.
7. **Runners go where the data is.** The control plane is hosted and multi-tenant. Execution happens on hosted runners or on self-hosted runners next to private code and local GPUs.

## Core concepts

| Concept | Meaning |
| --- | --- |
| Tenant | Isolation boundary for people, policy, credentials, and billing. |
| Workspace | A project inside a tenant. Owns one knowledge graph and many task graphs. |
| Goal | A request from a person. Roots one task graph. |
| Task graph | The control graph. Nodes are tasks; edges are `spawned`, `depends-on`, and `blocks`. |
| Node | One task bound to one agent run on one harness, with a scope. |
| Scope | The capabilities, budget, and lifetime attached to a node. |
| Capability | A named permission that can only be narrowed when passed on, e.g. read a repo, push to a branch, call a tool, reach a host, read a knowledge namespace. |
| Budget | Limits on turns, tokens, and tool calls, plus cost when a runtime reports a price. Wall-clock limits are deadlines, not budgets. |
| Gate | A node that blocks on a decision: a capability request, a question, or a review. A person or a policy resolves it. |
| Knowledge graph | Facts, artifacts, and decisions. Persists across goals within a workspace. |
| Provenance edge | Links a knowledge item to the node that produced or read it. |
| Taint | A label on knowledge from untrusted sources. Spreads along read edges. |
| Runtime interface | The contract every way of running an agent implements. It starts a node with a scope and an account, streams events, stops, reports usage per turn, and resumes a session. |
| Adapter | An implementation of the runtime interface. A CLI adapter wraps a harness CLI such as `claude` or `codex`. A direct-API adapter calls a provider's API. |
| Account | The model-provider login or API key an adapter runs under. Every node that uses it shares its usage limits. |
| Gate channel | Where a gate reaches a person and the decision comes back, e.g. the CLI, a Telegram bot, or the mobile client. |
| Runner | A host that executes nodes in sandboxes. Hosted or self-hosted. |

## How it works

One goal, end to end:

1. A person runs `grapple run "Add retry logic to the payments client and update its docs"`, or starts the same goal from the mobile client. Grapple creates a root node with the scope the person set, e.g. write access to one branch, egress to the Anthropic and OpenAI APIs and a local Ollama endpoint, and a budget.
2. The root node starts Claude Code in a sandbox. Claude Code sees Grapple as an MCP server.
3. Claude Code splits the work. It spawns a Codex node to write tests and a second Codex node, running a local open-weight model, to draft docs. Each child gets a narrower scope and a slice of the remaining budget. Claude Code then ends its turn, and Grapple resumes its session when the children finish.
4. The docs node needs to read a second repo. It calls `request_capability` and ends its turn. The person gets the request in Telegram or as a push notification, reviews it, and approves read-only access for that node alone. Grapple resumes the docs node with the decision.
5. Each node writes facts and artifacts to the knowledge graph as it works. The root node reads them, merges the work, and reports a result.
6. The task graph now shows which node did what, what it cost, what it touched, and where each fact came from.

## Node lifecycle

A node moves through `pending`, `running`, and `waiting` (on a gate or a dependency), and can be `suspended` to a checkpoint. It ends in `completed`, `failed`, `expired` (lifetime or budget ran out), or `killed`. When a node ends, its running descendants stop unless a policy hands them to a new parent.

## Safety model

- **Capability narrowing.** Grapple rejects any spawn that asks for more than the parent holds.
- **Budget conservation.** A child's budget is reserved from the parent's. Fan-out can't spend more than the root was given.
- **Lethal trifecta as a graph rule.** Simon Willison's [lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) is access to private data, exposure to untrusted content, and a way to send data out. Grapple blocks any single node from holding all three by default.
- **Taint tracking.** Knowledge from untrusted sources carries a taint label. A node that reads tainted knowledge counts as exposed to untrusted content for the trifecta rule.
- **Credentials stay outside.** A credential broker issues short-lived, node-scoped credentials. Where a provider allows it, the egress proxy adds credentials to outbound requests so the key never enters the sandbox. [Warden](https://github.com/rickeerickson/warden), an access broker that is still in design, is the intended broker. It needs changes to meet Grapple's requirements. The broker comes after the proof of concept. Until then, each sandbox gets its CLI's own login, and Grapple records that exposure on the node.
- **Sandbox per node.** Each node runs in its own VM or container with only the mounts and egress its scope allows. [Workcell](https://github.com/omkhar/workcell) is a candidate backend.
- **Fail closed.** If the proxy, broker, or policy engine is unavailable, nodes block or stop. They never run unchecked.

## Harness adapter tiers

| Tier | What Grapple gets | Examples |
| --- | --- | --- |
| 1. Full control | Event stream plus a per-tool-call decision hook | Claude Code through its hooks; direct-API adapters, after the proof of concept |
| 2. Observe | Event stream only | `codex exec --json`, including `--oss` mode for local models through Ollama; most open-source harnesses |
| 3. Black box | Prompt in, result out | Any CLI agent. The sandbox, proxy, and broker do all enforcement. |

## Positioning

| Tool | What it orchestrates | Who builds the graph |
| --- | --- | --- |
| LangGraph | LLM calls and functions in one process | A developer, at design time |
| Temporal | Workflow code | A developer, at design time |
| Claude Code subagents | Subagents of one harness on one machine | The agent |
| OpenClaw | One personal assistant with broad local access | None; it's a single agent, not a graph |
| Grapple | Whole agents from any harness | Agents at runtime, inside scopes people set |

## Non-goals

- **An agent framework.** Grapple doesn't define how an agent reasons. It runs agents that already exist.
- **A model host.** Model serving stays with providers, Ollama, and vLLM.
- **An editor on the phone.** The app steers and reviews; it doesn't edit code.
- **A general workflow engine.** Non-agent jobs belong in Temporal, Airflow, or CI.

## What success looks like

- A developer starts a multi-harness goal from a phone, approves one escalation, and reviews the result without opening a laptop.
- A node subverted by a prompt injection can't act outside its scope, and the graph shows what it tried.
- For any goal, the graph answers "what did this cost, what did it touch, and where did this fact come from."

## Proof of concept

The first version runs for one person on hardware they already own, at no cost beyond model subscriptions they already pay for.

- **Runtimes.** Models run through the `claude` and `codex` CLIs on the person's own subscriptions. The runtime interface follows how those CLIs behave, with turn-based runs, usage reported per turn, and sessions resumed by ID. A direct-API adapter can replace a CLI adapter later without changing the graph engine.
- **Waiting.** A CLI run ends when its turn ends, so a node never blocks inside a tool call. A parent waiting on children, or a node waiting on a gate, ends its turn, and Grapple resumes its session when the wait is over.
- **Accounts and budgets.** Every node on one subscription shares that subscription's usage limits. Each account gets a concurrency cap, and Grapple backs off when a CLI reports a usage limit. Subscriptions have no per-token price, so budgets count turns, tokens, and tool calls, checked at turn boundaries.
- **Approvals from a phone.** A Telegram bot is the first gate channel. It connects out to Telegram, so the backend needs no public address.
- **Mobile client.** A PWA served over Tailscale, with Web Push and passkey step-up. It needs no static IP, open port, or paid developer account. A native app comes later if the PWA falls short.
- **Optional always-on host.** A small cloud VM on Tailscale, with no public IP, can run Grapple so goals continue with the laptop closed.
- **After the proof of concept.** The credential broker, proxy credential injection, direct-API adapters, hosted runners, and multi-tenancy.

## Open questions

Each question has a proposed default. [plan.md](plan.md) lists the ADR and the phase that settles each one.

1. **First user.** Proposed: solo developer first. Multi-tenant fields exist in the data model from day one; tenancy features ship later.
2. **Sandbox and broker.** Build our own, or adopt existing components? Proposed: sandbox and broker interfaces, with Workcell evaluated as the first sandbox backend in the proof of concept and Warden as the broker after it.
3. **Graph lifetime.** Proposed: one task graph per goal and one long-lived knowledge graph per workspace.
4. **Child harness and model choice.** Proposed: the parent proposes a harness and model, and policy approves or overrides within the parent's budget.
5. **Mobile stack.** Decided for the proof of concept: a PWA. Still open is whether and when a native app is worth the paid developer account.
6. **Knowledge storage for self-hosted runners.** Proposed: content stays on the runner; the control plane stores metadata and references.
7. **Direct-API adapter.** Grapple is written in Go, and the vendor agent SDKs are Python and TypeScript. Proposed: when hosted use needs API keys, choose between an SDK in a sidecar process and a minimal Go loop.
