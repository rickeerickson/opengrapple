# ADR-017: Wait, resume, and durable execution

- Status: Proposed
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-GR-10, FR-GR-11, FR-LC-1, FR-LC-3, FR-LC-5, FR-LC-6, FR-EX-9, FR-EX-10, FR-HA-3, FR-HA-5, NFR-2, ADR-003, ADR-004, ADR-013, [workcell-fit.md](../workcell-fit.md), [architecture.md wait and resume](../architecture.md#wait-and-resume)

## Context

A node waits on its children or a gate by ending its turn. Grapple stops its sandbox and later starts a new one (FR-EX-9). Plan Phase 1 lists eleven questions this design has to answer.

The Workcell fit answers change the premise. Workcell rebuilds the harness home on a tmpfs at every launch. It keeps the staged login in the same writable tree as the session state, and it refuses to stage files under `~/.claude` or `~/.codex`. So a Claude Code or Codex session can't resume in a new Workcell sandbox, and FR-EX-10's separation can't hold ([workcell-fit.md](../workcell-fit.md#session-state-and-resume-adr-017)).

## Decision

### Durable execution (question 1)

- **SQLite in the daemon.** It holds the event log (ADR-003) and a job table. It runs in WAL mode with full sync, and one writer appends events and updates projections in the same transaction (NFR-2). A pure-Go driver keeps the build free of cgo.
- **Jobs.** Launch, stop, resume, notify, and expire are rows with an idempotency key. Jobs run at least once, and each handler checks the node's state in the transaction that records its effect.
- **Timers.** Deadlines live in the store, and the scheduler wakes at the next one.
- **Server mode.** The store sits behind an interface. Phase 4 decides whether a server-mode control plane keeps SQLite or moves to Postgres.

### Handoff resume (questions 9 and 11)

A resumed node starts a new harness session. It gets only what Grapple recorded:

- its original task and current scope;
- the checkpoint it wrote when it called `wait`, which is a required argument of `wait`;
- the outcome of each blocker, i.e. child results with their trust labels, and gate decisions;
- its clone, at the same host path, with a note that the clone may hold changes made after the checkpoint;
- a new node token.

**Waits Grapple creates.** A usage or rate limit moves a node to `waiting` without a `wait` call (FR-AC-2), so the node wrote no checkpoint. Grapple stops its run if the CLI hasn't exited. The node's one blocker is the account hold, and it resumes when the hold lifts. Its handoff has a digest in place of the checkpoint. Grapple builds the digest from the stopped session's recorded stream: the last assistant message, and the files its tool calls reported changing. Like a retry (FR-LC-5), the handoff says the earlier session may have changed the clone.

Nothing from the earlier sandbox's harness home carries over: no transcript, no session files, and no settings. The checkpoint is the node's own output, so it keeps the node's trust label and reaches the new session as data, not as Grapple's instructions. Grapple keeps the raw stream of every turn (ADR-003), so the person can read the full history, but it isn't fed back to the agent.

Native resume returns as an optional adapter capability once a sandbox keeps session state apart from the login and Grapple can check that state before a resume. Grapple uses it where an adapter declares it (ADR-013).

### Ending a turn the agent won't end (question 2)

- The `wait` call records the wait and the checkpoint. Only after that event is durable does its response tell the agent to end its turn now.
- From then on, the node's MCP endpoint refuses `spawn`, `request_capability`, and `report_result`.
- If the stream shows another tool call, or no turn end arrives within a grace period, Grapple stops the sandbox. The node stays `waiting` (FR-LC-6). Any work in the clone after the checkpoint stays there, and the resume note covers it.

### Order of events (question 3)

1. `node.waiting` is appended with the checkpoint and the blockers.
2. The turn ends, or Grapple stops the sandbox.
3. `run.exited` is appended once Docker reports the run's containers gone.
4. Blockers resolve in any order.
5. A resume job is queued once the wait is recorded, the run has exited, and every blocker has resolved (FR-GR-11).

There is no session-state flush to order, because nothing from the session survives.

### Launches that survive a crash (question 4)

- Grapple appends `run.launching` before it calls Workcell and `run.started` after.
- A launcher from before a crash can still be running, and it could create a container after a sweep of existing ones. So recovery fences launches before it schedules anything (FR-GR-12):
  1. The new daemon takes its single-instance lock.
  2. It ends every process the daemon's macOS user runs, other than itself and the Colima VMs. That user runs only Grapple (ADR-004), so this ends any launcher from before the crash, and with it any further Docker request.
  3. It stops each of Grapple's Colima profiles. Stopping a VM ends every container in it, including one created by a request that was still in flight.
  4. It confirms through Colima that every profile has stopped, then records each run's exit.
- Running nodes then move to `interrupted`, and nodes with a recorded wait stay `waiting` (FR-LC-6). A crash costs a VM restart for each profile on the next launch.

### When a node counts as stopped (question 5)

A node is stopped when Docker reports its run's container and that run's egress proxy container gone. The harness process exiting isn't enough. Native subagents, background shells, and nested CLIs run in the same container, and they all end with its PID namespace. Grapple stops a run through Workcell, then removes the containers by force after a timeout (FR-CLI-4).

### Kill and expiry against spawn and resume (question 6)

- One writer orders every command by `seq`. Kill and expiry append terminal events for the whole subtree in one transaction.
- A spawn admission, launch, or resume job checks the node's state in the same transaction that records its own effect, and it does nothing if the node or an ancestor has ended.
- A run that started just before a kill is stopped by the kill's stop jobs.

### Gate decisions (questions 7 and 10)

- A capability request records the exact grant, the node, the scope version it extends, and a digest of all three. The Signal reply code or the Touch ID signature covers that digest (ADR-015).
- Grapple applies a decision only if the request is still open, the node hasn't ended, and its scope version hasn't changed. Otherwise it records the decision as stale and asks again.
- A decision resolves one blocker, whether it approves or denies. A resume needs every blocker resolved.
- `request_capability` returns a request ID and doesn't pause the node by itself. Workcell fixes mounts and egress at launch, so a grant takes effect only in a new sandbox, and a node that needs it calls `wait`. A gate wait works like any other wait. Native subagents stop with the sandbox, and their work stays in the clone.

### `interrupted` (question 8)

- A node enters `interrupted` from `running` when its run exits with no turn end and no recorded wait, or when Grapple restarts while it runs.
- It leaves only through a retry by the person (FR-LC-5), a kill, or its deadline.
- A recorded wait outranks `interrupted`. Terminal states are final, and the first terminal event by `seq` wins.

## Alternatives considered

- **Temporal.** It lost because it is another service to install and run beside the daemon (NFR-5), its history doesn't replace Grapple's own log (ADR-003), and Grapple's state machine needs little of its retry and timer machinery.
- **Native resume through a Workcell change that keeps session state apart from the login.** This lost for Phase 3. It depends on an upstream change. The session files are the harness's internal format, which the node can edit during its own turn, so Grapple would have to check a format it doesn't own. In Phase 4 they would also have to move between hosts. It remains the path to native resume later.
- **Keeping the sandbox alive during a wait.** This lost because it holds a VM and an account slot, keeps a node token live, and can't apply a scope narrowed during the wait, all against FR-EX-9.
- **Rebuilding a session file from the recorded stream.** This lost because the session format is undocumented and changes between harness versions.

## Consequences

- An agent loses its working context across a wait, and a long-running coordinator may re-read files after each one. That cost shows up in usage. Agent instructions tell nodes to write a checkpoint a new session can act on.
- Resume works the same for every adapter that reports turn ends, so session resume no longer gates spawn and wait. ADR-013 and ADR-008 change to match.
- Moving a waiting node to another runner in Phase 4 needs only its clone.
- FR-EX-10's risk goes away, because no session state crosses sandboxes.

## Changes to other documents if accepted

- **FR-EX-10.** "Grapple treats harness session state as untrusted. No session state passes from one sandbox to the next unless a sandbox keeps it apart from the login and Grapple checks it first."
- **FR-HA-3 and FR-HA-5.** Under Workcell, the Claude Code and Codex adapters don't declare session resume.
- **Vision.** In the adapter capability table, session resume is needed to keep the conversation across a wait, not for spawn and wait. The walkthrough and "How it works" say Grapple resumes the node, not the session.
- **Architecture.** The last step of the wait and resume diagram starts a new session from the handoff.

## Open questions

- How recovery finds stray launchers if fit question 8 rules out a separate macOS user for the daemon.

- Whether the handoff should also include a digest Grapple builds from the node's earlier turns, e.g. files changed and tool calls made. Phase 3b decides from use.
- The grace period before Grapple stops an agent that keeps working after `wait`. Phase 3b sets it from the demo.
