# Grapple architecture

- Status: Draft
- Updated: 2026-12-14
- Related: [vision.md](vision.md), [requirements.md](requirements.md), [plan.md](plan.md), [ADRs](adr/README.md)

This doc shows how Grapple's parts fit together in local mode and server mode, where the trust boundaries sit, and how a node moves through its life. It names parts and the connections between them. ADRs hold the mechanisms, and a choice whose ADR isn't accepted yet is marked as proposed.

## Parts

| Part | What it does | Where it runs |
| --- | --- | --- |
| CLI (`grapple`) | Starts goals, shows status and logs, imports work, and signs gate decisions with a Secure Enclave key that needs Touch ID (FR-CLI-3). | The person's macOS user |
| Control plane | Holds the event log, the scheduler, the gate service, and the API. Every other part reads state through it. | In local mode, inside the daemon. In server mode, a container on an always-on host. |
| Runner | Starts and stops sandboxes for nodes on one host, stages each node's scope, runs the adapters, and serves each node's MCP endpoint. | The Mac runner, inside the daemon in local mode. Linux runners from Phase 4. |
| Daemon (`grapple serve`) | Local mode's one process, holding the control plane and the Mac runner (ADR-004). | A separate macOS user |
| Sandbox | One per run, holding a copy of the clone, the harness, and a placeholder for one harness credential. | On the Mac, a Workcell v2 microVM, one per `workcell run` process (ADR-020, proposed). On Linux runners, the sandbox ADR-018 designs. |
| Adapter | Wraps a harness CLI in the runtime interface (FR-HA-1) and turns its output into events. | The runner, outside the sandbox |
| MCP endpoint | One per node, exposing `spawn`, `wait`, `request_capability`, and `report_result` (FR-MCP-1), and passing calls to the control plane. | The runner, reached over the run's stdin and stdout through Grapple's relay in the sandbox (ADR-021, proposed) |
| Gate channels | The host CLI, Signal through signal-cli, and in server mode the mobile/web client (FR-GC-1). | signal-cli runs beside the gate service. |
| Credential broker | Adds credentials at the egress proxy so they never enter a sandbox (FR-CR-2). On the Mac, Workcell v2's proxy does this from Phase 3 (ADR-020, proposed). | Each runner, through Workcell or Warden (ADR-006) |

## Local mode

Everything runs on the person's Mac. Nothing outside the Mac can connect to Grapple (FR-DP-1), and signal-cli reaches Signal by connecting out.

```mermaid
flowchart TB
  subgraph phone["Person's phone"]
    sigapp["Signal app"]
    claudeapp["Claude app"]
  end
  subgraph mac["Person's Mac"]
    subgraph personuser["Person's macOS user"]
      cli["grapple CLI<br/>and Touch ID key"]
      other["Agents the person<br/>runs outside Grapple"]
    end
    subgraph daemonuser["Daemon's macOS user"]
      subgraph daemon["grapple serve"]
        api["API on a local socket"]
        cp["Event log, scheduler,<br/>gate service"]
        runner["Mac runner, adapters,<br/>and MCP endpoints"]
      end
      signalcli["signal-cli"]
      repos[("Host-owned repos")]
      rundirs[("Run directories<br/>and staging")]
      subgraph wc["workcell run, one process per run"]
        proxy["Proxy, resolver,<br/>and secret broker"]
        subgraph box["microVM"]
          wrapper["Grapple's launch<br/>wrapper and relay"]
          harness["claude or codex, non-root,<br/>placeholder credential"]
          clone[("Copy of the clone")]
        end
      end
    end
  end
  providers["Anthropic and OpenAI APIs"]
  signalsrv["Signal servers"]

  cli -->|"requests and signed decisions"| api
  other --x|"no access, SR-8"| daemonuser
  api --> cp
  cp --> runner
  runner -->|"explain, run, verify, pull, rm"| wc
  runner <-->|"stdin and stdout over vsock,<br/>events and MCP calls"| wrapper
  wrapper --> harness
  repos -->|"clone per run"| rundirs
  rundirs -->|"copied in at start"| clone
  clone -->|"bundle, by workcell pull"| rundirs
  rundirs -->|"bundle fetched with object checks"| repos
  harness -->|"vsock only"| proxy
  proxy -->|"allowlisted host:port only,<br/>credential swapped in"| providers
  cp <--> signalcli
  signalcli -->|"connects out"| signalsrv
  signalsrv <--> sigapp
  providers -.->|"Remote Control, blocked under Workcell v2"| claudeapp
```

Trust boundaries in local mode:

- **Phone to Grapple.** Signal carries notices, stops, and low-risk approvals. Grapple accepts a reply only as a quote-reply carrying the message's single-use code, from the pinned primary device (FR-GC-4). Signal can show a high-risk gate but can't approve it (FR-GT-7).
- **Person's user to the daemon's user.** macOS user separation keeps the person's other processes, including agents they run outside Grapple, away from signal-cli, the default scope, and the gate service (SR-8). A host CLI decision counts only with a Touch ID signature (FR-CLI-3). If fit question 8 shows Workcell can't run under the daemon's user, Workcell and its microVMs run under the person's user, and the [threat model](threat-model.md) records what that exposes (TM-18).
- **Daemon to sandbox.** Each run's microVM is the boundary (ADR-020, proposed).
  - The guest has no network device, and vsock is its only channel to the host. Workcell's proxy on the host lets it reach only the provider endpoints for its harness (FR-EX-2), and refuses every host address ([workcell-fit.md](workcell-fit.md#1-mcp-configuration-reaching-a-host-endpoint)).
  - The node reaches its MCP endpoint over the run's stdin and stdout, which the runner owns. The runner treats both streams as guest-written input (ADR-021, proposed).
  - Work leaves only through `workcell pull` into an empty staging directory, as a git bundle the daemon fetches with object checks. The daemon never runs git in a repo a node wrote (FR-EX-8).
- **Sandbox to providers.** The guest holds only a placeholder, and Workcell's proxy swaps in the real credential on the way out (ADR-020, proposed). Until Phase 4, a node can use that credential while it runs and can send workspace data through the provider API. SR-9 states the limits on that accepted risk.
- **Remote Control.** Claude Code's prompts could reach the Claude app through Anthropic, on a path Grapple doesn't see or log. It needs a claude.ai login, so it is blocked until Workcell supports a subscription sign-in (ADR-021, proposed).

## Server mode

From Phase 4, the control plane runs as a container on an always-on host, and runners on the Mac and on Linux hosts connect out to it. Phase 5 adds the mobile/web client. Local mode keeps working without any of this (FR-DP-1).

```mermaid
flowchart TB
  subgraph tailnet["Tailscale network"]
    subgraph clients["Phone or browser"]
      web["Mobile/web client<br/>with passkey step-up"]
    end
    subgraph server["Always-on host"]
      subgraph cpc["Control plane container"]
        api["API over HTTPS"]
        cp["Event log, scheduler,<br/>gate service"]
      end
      signalcli["signal-cli"]
    end
    subgraph mac["Person's Mac"]
      direction TB
      cli["grapple CLI<br/>and Touch ID key"]
      macrunner["Mac runner, native"]
      macbox["Workcell sandboxes"]
    end
    subgraph linux["Linux host"]
      direction TB
      lrunner["Linux runner container"]
      lbox["ADR-018 sandboxes"]
    end
  end
  sigapp["Signal app"]
  broker["Credential broker<br/>on each runner, ADR-006"]
  providers["Model provider APIs"]

  web -->|"HTTPS"| api
  cli -->|"HTTPS"| api
  api --> cp
  macrunner -->|"connects out"| api
  lrunner -->|"connects out"| api
  macrunner --> macbox
  lrunner --> lbox
  macbox -->|"egress proxy"| broker
  lbox -->|"egress proxy"| broker
  broker -->|"adds credentials"| providers
  cp <--> signalcli
  signalcli <-->|"through Signal's servers"| sigapp
```

What changes from local mode:

- **Runners connect out** to the control plane and open no inbound ports (FR-EX-4, FR-DP-4).
- **People and runners authenticate.** People use OIDC, and each runner uses a credential issued at enrollment (FR-TN-2).
- **No sandbox holds a portable login.** The broker adds credentials at the egress proxy (FR-CR-1, FR-CR-2).
- **Approvals.** High-risk grants need the host CLI with Touch ID or the mobile/web client with passkey step-up (FR-GT-7, FR-MB-5).
- **The client is reachable only on Tailscale,** with HTTPS and no public address (FR-MB-8).

## API and event model

- **One API.** The CLI, the mobile/web client, and runners use one versioned API in both modes (FR-DP-2). In local mode it listens on a local socket, and in server mode on HTTPS over Tailscale. ADR-019 defines it.
- **The event log is the record.** Every launch, spawn, grant, denial, and reported tool call is an append-only event with its node, time, and actor (FR-OB-1). The task graph, `grapple status`, and the client's views are built from the log (FR-OB-6). Events that come from a harness are marked as harness-reported. ADR-003 defines the model.
- **Moving between modes.** Decided in ADR-019: a person moves from local mode to server mode by exporting the event log and importing it into the server.

## Node lifecycle

ADR-017 settles the exact transitions, including when a node counts as stopped and what wins when a wait was already recorded. ADR-022 proposes the Workcell v2 changes. This is the shape FR-LC-1 and the vision describe.

```mermaid
stateDiagram-v2
  state "Not ended" as live {
    [*] --> pending
    pending --> running: sandbox and account slot free
    running --> waiting: wait, gate, or usage limit
    waiting --> pending: every blocker resolved
    running --> interrupted: process ended without a turn end
    interrupted --> pending: person retries
  }
  [*] --> live
  running --> completed: result reported, turn ended
  running --> failed: harness or adapter error
  failed --> pending: person retries
  live --> expired: deadline or budget ran out
  live --> killed: kill, or an ancestor ended
  completed --> [*]
  failed --> [*]
  expired --> [*]
  killed --> [*]
```

- A waiting node holds no sandbox and no account slot, so resuming it goes back through `pending` (FR-AC-1, FR-EX-9).
- When a node ends in any state, Grapple stops every descendant that hasn't ended and admits no new spawn or resume under it (FR-GR-5).
- Grapple never resumes an interrupted node on its own (FR-LC-6).

## Wait and resume

A parent spawns a child and waits for it. The parent's sandbox stops during the wait, so a waiting parent holds no VM and no account slot (FR-EX-9).

```mermaid
sequenceDiagram
  autonumber
  participant P as Parent harness
  participant M as MCP endpoints
  participant C as Control plane
  participant R as Runner
  participant K as Child harness
  P->>M: spawn with a task and a narrower scope
  M->>C: spawn request
  C->>C: check the scope is a subset of the parent's, record the spawned edge
  C-->>P: child node ID, child is pending
  P->>M: wait for the child
  M->>C: record the wait
  P-->>R: turn ends, or Grapple ends it if the agent keeps going
  R->>R: stop the parent's sandbox, release its account slot
  C->>R: start the child
  R->>K: new sandbox with the child's scope and node token
  K->>M: report_result
  M->>C: record the result
  K-->>R: turn ends, child completed
  R->>R: stop the child's sandbox
  C->>C: every blocker resolved, parent back to pending
  C->>R: resume the parent
  R->>P: new sandbox with the parent's current scope and a new token, then resume its session or start one from the handoff
```

[ADR-017](adr/017-wait-resume-durable-execution.md) settles how Grapple ends a turn the agent won't end, the order of events around a wait, and how a node resumes, from a handoff or from its own checked transcript. [ADR-022](adr/022-wait-resume-durable-execution-workcell-v2.md) proposes the Workcell v2 changes to that flow.

## Phase order

```mermaid
flowchart LR
  p1["1. Design"] --> p2["2. UX mockup<br/>and testing"]
  p2 --> p3a["3a. Runs"]
  p3a --> p3b["3b. Graph"]
  p3b --> p3c["3c. Hardening"]
  p3c --> p4["4. Containerized"]
  p4 --> p5["5. Mobile/web<br/>with a server"]
  p5 -.-> later["Later"]
  p3c -.->|"complete"| localmode(["Local mode"])
  p4 -.->|"starts"| servermode(["Server mode"])
  p5 -.->|"complete"| servermode
```

## Decided elsewhere

| Question | Where it's settled |
| --- | --- |
| The event model | ADR-003 |
| The local process model and the daemon's user | ADR-004 |
| The runtime interface and adapter capabilities | ADR-013 |
| Wait, resume, and durable execution | ADR-017, and ADR-022 for Workcell v2 (proposed) |
| The API and the two deployment modes | ADR-019 |
| Credential brokering | ADR-006 |
| The Linux runner sandbox | ADR-018 |
| The mobile/web client's form | ADR-010 |
