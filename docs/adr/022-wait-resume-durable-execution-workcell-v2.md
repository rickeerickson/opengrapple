# ADR-022: Wait, resume, and durable execution on Workcell v2

- Status: Accepted by the maintainer on 2026-12-14
- Date: 2026-12-14
- Needed by: Phase 3
- Supersedes: ADR-017, once accepted
- Related: FR-GR-10 to FR-GR-13, FR-LC-1, FR-LC-3, FR-LC-5, FR-LC-6, FR-EX-9, FR-EX-10, FR-HA-3, FR-HA-5, FR-CLI-4, NFR-2, ADR-003, ADR-004, ADR-013, ADR-016, ADR-017, ADR-020, ADR-021, [workcell-fit.md](../workcell-fit.md), [architecture.md wait and resume](../architecture.md#wait-and-resume)

## Context

A node waits on its children or a gate by ending its turn. Grapple stops its sandbox and later starts a new one (FR-EX-9). Plan Phase 1 lists eleven questions this design has to answer, and ADR-017 answers them for Workcell v1.

Workcell v2 changes four of those answers (ADR-020).

- **Native resume.** Under v1, Workcell rebuilt the harness home at every launch, kept the login in the same tree as session state, and couldn't stage a transcript back in. ADR-017 therefore proposed a Workcell change that exports transcripts. Under v2 the guest holds no login, only placeholders, and `workcell pull` brings the work tree to the host. Native resume needs no Workcell change ([workcell-fit.md](../workcell-fit.md#session-state-and-resume-adr-017)).
- **The node's work.** Under v1 the clone was a mount, so a node's work stayed on the host across a wait. Under v2 the guest gets a copy, and the run directory on the host never changes.
- **Stopping.** Under v1, a node was stopped when Docker reported its containers gone. v2 has no Docker. On macOS each VM lives inside its `workcell run` process and dies with it.
- **Crash fencing.** Under v1, recovery stopped Grapple's Colima profiles. v2 has no profiles.

This ADR restates ADR-017 in full, with those parts replaced, so it stands alone. A citation in the form `path:line` is in Workcell's tree at `5a0008ef`.

## Decision

### Durable execution (question 1)

- **SQLite in the daemon.** It holds the event log (ADR-003) and a job table. It runs in WAL mode with full sync, and one writer appends events and updates projections in the same transaction (NFR-2). A pure-Go driver keeps the build free of cgo.
- **Jobs.** Launch, stop, resume, notify, and expire are rows with an idempotency key. Jobs run at least once, and each handler checks the node's state in the transaction that records its effect.
- **Timers.** Deadlines live in the store, and the scheduler wakes at the next one.
- **Server mode.** The store sits behind an interface. Phase 4 decides whether a server-mode control plane keeps SQLite or moves to Postgres.

### Resume: handoff first, native where the transcript passes (questions 9 and 11)

The maintainer chose this hybrid on 2026-12-11 (ADR-017). Phase 3b builds handoff resume for every adapter that reports turn ends, then native resume for adapters that declare `SessionResume`. Handoff stays as the fallback. Under v2 neither needs a Workcell change.

#### Handoff resume

A resumed node starts a new harness session. It gets only what Grapple recorded:

- its original task and current scope;
- the checkpoint it wrote when it called `wait`, which is a required argument of `wait`;
- the outcome of each blocker, i.e. child results with their trust labels, and gate decisions;
- its work as of its latest bundle, at `/workspace` as before, with a note that the work may hold changes made after the checkpoint;
- a new node token.

**Waits Grapple creates.** A usage or rate limit moves a node to `waiting` without a `wait` call (FR-AC-2), so the node wrote no checkpoint. Grapple stops its run if the CLI hasn't exited. The node's one blocker is the account hold, and it resumes when the hold lifts. Its handoff has a digest in place of the checkpoint. Grapple builds the digest from the stopped session's recorded stream: the last assistant message, and the files its tool calls reported changing. Like a retry (FR-LC-5), the handoff says the earlier session may have changed the work.

Nothing from the earlier session's harness state carries over: no transcript, no session files, and no settings. The checkpoint is the node's own output, so it keeps the node's trust label and reaches the new session as data, not as Grapple's instructions. Grapple keeps the raw stream of every turn (ADR-003), so the person can read the full history, but it isn't fed back to the agent.

#### The node's work across a wait

The run directory on the host doesn't change during a run (ADR-020), so a node's work reaches its next session the way it reaches the host, as its git bundle (ADR-016).

- When the harness exits, or when Grapple asks the wrapper to stop (below), the launch wrapper commits any uncommitted change to the node's branch as a checkpoint commit, then writes the bundle. It runs git as the harness's user, with git from the tools cache.
- After `workcell pull`, Grapple keeps the node's latest bundle in a store per node, owned by the daemon's user. It opens the bundle as TM-3 requires.
- The node's next session gets a new run directory. It holds a fresh clone of the host-owned repo at the commit the node started from, plus that bundle as a file. Before the harness starts, the wrapper fetches the bundle and checks out the node's branch. The host runs no git against anything a node wrote (ADR-016).
- A run that ends without a bundle, e.g. after a crash, leaves the node's work at its previous bundle. That node always resumes from a handoff, never natively, and the handoff says its work rolled back to that bundle. The pulled work tree stays in staging for the person to look at.

#### Native resume

An adapter declares `SessionResume` (ADR-013) once Grapple can carry the harness's transcript to a new session. The resumed session keeps its conversation, and Grapple adds the blocker outcomes as a new message. For Claude Code it works like this, with no Workcell change.

- **Where the transcript lives.** The wrapper sets `CLAUDE_CONFIG_DIR` to `/workspace/.grapple/claude`. The guest's home sits on a tmpfs overlay and is lost with the VM (`cmd/workcell-init/root.go:174-177`), so the workspace is where the transcript survives until `workcell pull`. The wrapper keeps `.grapple/` out of the node's commits, and Grapple refuses a repo that tracks a `.grapple/` path.
- **No login in it.** The guest holds placeholders and never a login (ADR-020), so session state is apart from the login by construction.
- **What Grapple takes.** From the pulled tree, Grapple takes one file, `.grapple/claude/projects/-workspace/<session id>.jsonl`. It handles the file as agent-written input, like the bundle: a regular file only, no links, a size limit, and a fixed name (TM-3, TM-34). Nothing else from the config directory carries over.
- **Restaging.** The next session's run directory gets that one file at the same path, and the wrapper starts Claude Code with `--resume <session id>`. The guest's workspace is `/workspace` in every session, so the project key, `-workspace`, matches. In the fit check, a new copy holding only that file resumed with the same `session_id`, though no model turn ran.
- **The session reference.** It holds the harness's session ID, the transcript's digest, and the harness version (ADR-013).
- **Codex.** The Codex adapter does the same with `CODEX_HOME` and its rollout file, once Codex runs on Workcell (ADR-021).

**Grapple's checks before it restages a transcript.**

- The transcript matches, in order, what Grapple recorded from that session's stream. The adapter does the matching, because harnesses store messages differently. Claude Code, for example, stores tool results as user-role messages.
  - Each prompt, i.e. a user message a person or Grapple wrote, matches a prompt or handoff Grapple sent. A prompt Grapple didn't send fails the check.
  - Each tool result matches a tool result in the recorded stream, including the result of the `wait` call.
  - Each assistant message matches an assistant event in the recorded stream.
- The node carries no untrusted label (ADR-009). Otherwise a node could turn untrusted text into a fake user message that its resumed session trusts.
- The harness version is the one that wrote the transcript.
- The run that wrote the transcript also wrote a bundle, so the work the next session gets matches the conversation. Without one, the transcript could describe edits that the restored work doesn't hold.

If any check fails, if the transcript is missing or incomplete, or if the adapter doesn't declare `SessionResume`, the node resumes from a handoff, and the event log records why.

### Ending a turn the agent won't end (question 2)

- The `wait` call records the wait and the checkpoint. Only after that event is durable does its response tell the agent to end its turn now.
- From then on, the node's MCP endpoint refuses `spawn`, `request_capability`, and `report_result`.
- If the stream shows another tool call, or no turn end arrives within a grace period, Grapple stops the run. The node stays `waiting` (FR-LC-6). Any work after the checkpoint goes into the bundle, and the resume note covers it.

### Stopping a run

- Grapple sends the wrapper a stop request on stdin (ADR-021). The wrapper ends the harness, writes the bundle, and exits.
- If the run hasn't exited within a timeout, Grapple runs `workcell stop`. It sends the supervisor SIGTERM, which Workcell passes to the command in the guest, then SIGTERM again, then SIGKILL (`cmd/workcell/session.go:162-166`). A run stopped this way may end without a bundle.
- If the supervisor still runs after that, Grapple sends SIGKILL to the process it started (FR-CLI-4).

### Order of events (question 3)

1. `node.waiting` is appended with the checkpoint and the blockers.
2. The turn ends, or Grapple stops the run.
3. Once the run's `workcell run` process has exited, Grapple pulls its work tree into an empty staging directory (ADR-020). `run.exited` is appended after the pull, with the digest of the bundle and, where native resume is on, of the transcript. Grapple then runs `workcell rm`.
4. Blockers resolve in any order.
5. A resume job is queued once the wait is recorded, the run has exited, and every blocker has resolved (FR-GR-11).

A handoff needs nothing from the session except its bundle. A missing or incomplete transcript, e.g. after a crash, sends the node to a handoff. A missing bundle sends the node to a handoff too, with its work at its previous bundle and a note that says so.

### Launches that survive a crash (question 4)

- Grapple appends `run.launching` before it calls Workcell and `run.started` after.
- A launcher from before a crash can still be running, and it could start a `workcell run` after a sweep of existing sessions. So recovery fences launches before it schedules anything (FR-GR-12):
  1. The new daemon takes its single-instance lock.
  2. It ends every process the daemon's macOS user runs, other than itself. That user runs only Grapple (ADR-004), so this ends any launcher from before the crash and every `workcell run` supervisor. On macOS each VM dies with its supervisor.
  3. It runs `workcell ls` and confirms that no session is running. A supervisor holds its session's lock while it lives, and the kernel drops the lock when the process ends (`cmd/workcell/session.go:22-24`).
  4. For each session, it pulls the work tree into that run's staging directory, records the run's exit, and runs `workcell rm`.
- Running nodes then move to `interrupted`, and nodes with a recorded wait stay `waiting` (FR-LC-6). A killed supervisor leaves its audit log incomplete, so those runs are recorded as unverified (ADR-021).

### When a node counts as stopped (question 5)

A node is stopped when its run's `workcell run` supervisor has exited. On macOS the VM lives in that process and dies with it (`docs/adr/accepted/001-vmm.md:37-41`). In the fit check, SIGKILL to a supervisor left no VM process ([workcell-fit.md](../workcell-fit.md#6-planned-settings-and-the-first-prompt)). The harness process exiting isn't enough. Native subagents, background shells, and nested CLIs run in the same VM, and they all end with it. `workcell ls` confirms the session is no longer running.

### Kill and expiry against spawn and resume (question 6)

- One writer orders every command by `seq`. Kill and expiry append terminal events for the whole subtree in one transaction.
- A spawn admission, launch, or resume job checks the node's state in the same transaction that records its own effect, and it does nothing if the node or an ancestor has ended.
- A run that started just before a kill is stopped by the kill's stop jobs.

### Gate decisions (questions 7 and 10)

- A capability request records the exact grant, the node, the scope version it extends, and a digest of all three. The Signal reply code or the Touch ID signature covers that digest (ADR-015).
- Grapple applies a decision only if the request is still open, the node hasn't ended, and its scope version hasn't changed. Otherwise it records the decision as stale and asks again.
- A decision resolves one blocker, whether it approves or denies. A resume needs every blocker resolved.
- `request_capability` returns a request ID and doesn't pause the node by itself. Workcell fixes the workspace copy, caches, egress, and secrets at launch, so a grant takes effect only in a new sandbox, and a node that needs it calls `wait`. A gate wait works like any other wait. Native subagents stop with the sandbox, and their work goes into the bundle.

### `interrupted` (question 8)

- A node enters `interrupted` from `running` when its run exits with no turn end and no recorded wait, or when Grapple restarts while it runs.
- It leaves only through a retry by the person (FR-LC-5), a kill, or its deadline.
- A recorded wait outranks `interrupted`. Terminal states are final, and the first terminal event by `seq` wins.

## Alternatives considered

- **Temporal.** It lost because it is another service to install and run beside the daemon (NFR-5), its history doesn't replace Grapple's own log (ADR-003), and Grapple's state machine needs little of its retry and timer machinery.
- **Native resume only.** This lost because Grapple needs handoff resume anyway, when a transcript fails its checks and for adapters that don't declare `SessionResume`.
- **Handoff only.** This lost because agents would lose their working context at every wait, and v2 can carry a checked transcript with no Workcell change.
- **Keeping the sandbox alive during a wait.** This lost because it holds a VM and an account slot, keeps a node token live, and can't apply a scope narrowed during the wait, all against FR-EX-9.
- **Rebuilding a session file from the recorded stream.** This lost because the session format is undocumented and changes between harness versions.
- **A writable named cache for session state.** A cache persists across sessions, and in the fit check a session resumed from one. It lost because the host never mounts or reads a cache (`cmd/workcell/cache.go:17-19`), so Grapple couldn't check the transcript, and everything else in the cache would carry over too.
- **ADR-017's transcript export in Workcell.** It lost because `workcell pull` does the job with no Workcell change, and Workcell's product code is at its line budget (ADR-020).
- **Pulling the work tree into the node's run directory.** This would carry a node's files without a bundle. It lost because pull leaves out `.git`, so the node's commits wouldn't carry, and files the guest deleted would stay on the host (`cmd/workcell/pull_vm.go:36`).

## Consequences

- Until native resume works for an adapter, and whenever a check fails, an agent loses its working context across a wait, and a long-running coordinator may re-read files after each one. That cost shows up in usage. Agent instructions tell nodes to write a checkpoint a new session can act on.
- Every resume is a new session. A session started in 0.36 seconds in the fit check ([workcell-fit.md](../workcell-fit.md#3-two-runs-with-different-allowlists)), so the clone, the bundle fetch, and the harness's own start set the cost.
- Resume works for every adapter that reports turn ends, so session resume doesn't gate spawn and wait (ADR-013, ADR-008).
- Uncommitted work becomes checkpoint commits on the node's branch, so `grapple import` lists them with the rest (ADR-016).
- Moving a waiting node to another runner in Phase 4 needs its latest bundle, plus its transcript where native resume is on.
- FR-EX-10 holds. Under handoff, no session state crosses sessions. Under native resume, only a checked transcript crosses, and the guest never held a login.
- The pulled transcripts, bundles, and staging directories belong to the daemon's user, and the retention rule in ADR-003 covers them. A transcript holds every file an agent read.

## Changes to other documents

These go in with this proposal.

- **ADR index.** ADR-022 is listed, and ADR-017 is marked superseded by it once ADR-022 is accepted.
- **ADR-013 and ADR-019.** Their Workcell wording is updated under the index's outside-tools exception, with a status note. ADR-019's change follows from ADR-021's relay.
- **Requirements.** FR-GR-13, FR-EX-10, FR-HA-3, and FR-HA-5.
- **Threat model.** TM-32 and TM-34.
- **Plan.** Decision rows 017 and 022, the ADR-017 questions, and the 3b waits line.
- **Architecture.** The node lifecycle and wait and resume notes, and the decided-elsewhere table.

## Open questions

- How recovery finds stray supervisors if fit question 8 rules out a separate macOS user for the daemon.
- Whether the handoff should also include a digest Grapple builds from the node's earlier turns, e.g. files changed and tool calls made. Phase 3b decides from use.
- The grace period before Grapple stops an agent that keeps working after `wait`. Phase 3b sets it from the demo.
- The timeout between the stop request and `workcell stop`. Phase 3b sets it from measured bundle times.
