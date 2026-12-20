# 07. Kill a subtree at the host, and see a goal stopped from the phone

- Flow: F7 Stop and kill
- Requirements: FR-LC-2, FR-CLI-4, FR-RN-6, FR-GR-5, FR-GC-3, ADR-004, ADR-022
- Phone side: [../signal/05-stop.md](../signal/05-stop.md)

Goal 4, `goal_t3v7hb`, starts at 15:10. `node_s4m1qf` spawns `node_y7d3ka` at 15:13 and keeps running. `node_y7d3ka` spawns `node_x2r9pb` at 15:17 and waits on it. At 15:24 the person kills `node_y7d3ka` at the Mac. At 15:40 they stop the whole goal from the phone.

A kill needs no Touch ID. Stopping work fails safe, so the local API takes it on the person's word (ADR-004).

## 1. Kill a subtree, 15:24

`kill` takes a goal, a node, or a live run. It lists what stops and what doesn't, and asks first when more than one node stops. `--yes` skips the question.

```text
$ grapple kill node_y7d3ka
Kill node_y7d3ka and its subtree in goal_t3v7hb?

NODE             STATE    RUN         WHAT HAPPENS
node_y7d3ka      waiting  -           ends as killed. It holds no sandbox while it waits.
└─ node_x2r9pb   running  run_r5w7e3  ends as killed. Grapple stops run_r5w7e3 and every process in its sandbox.

Not affected: node_s4m1qf, the root, keeps running in run_n2c5j8 and gets node_y7d3ka's result as killed.
Kill 2 nodes? [y/N] y
15:24:31  node_y7d3ka and node_x2r9pb ended as killed.
15:24:31  run_r5w7e3  stop request sent to the launch wrapper
15:24:38  run_r5w7e3  the wrapper wrote the bundle and exited, and the workcell run supervisor exited
15:24:39  run_r5w7e3  workcell ls shows the session stopped. Work tree pulled. Audit log intact.
Killed 2 nodes. Their work stays available to import.
```

Exit status 0. `kill` returns once every sandbox in the subtree has stopped. A node counts as stopped when its `workcell run` supervisor has exited (ADR-022).

## 2. The goal stopped from the phone, 15:41

At 15:40 the person quote-replied `stop` to the goal's start notice. It killed the root, and so the whole goal (FR-GR-5).

```text
$ grapple status goal_t3v7hb
goal_t3v7hb  killed  "Split the webhook verifier into its own package"
Repo payments from main. Started 15:10. Ended 15:40.

NODE                STATE   HARNESS  ACCOUNT      RUN  SINCE  DETAIL
node_s4m1qf         killed  claude   claude-main  -    15:40  root, stopped over Signal by +1 555 0142
└─ node_y7d3ka      killed  claude   claude-main  -    15:24  killed by you at the CLI
   └─ node_x2r9pb   killed  codex    codex-main   -    15:24  killed with node_y7d3ka

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_s4m1qf       12     71          1,040,000  22,600      $1.79
node_y7d3ka       3      14          236,000    4,800       $0.40
node_x2r9pb       4      19          288,000    5,300       not reported
goal total        19     104         1,564,000  32,700      $2.19 for 2 of 3 nodes

Budget (reported)  19 of 120 turns, 1,596,700 of 8,000,000 tokens, 104 of 600 tool calls
Import             not imported. Killed nodes' work stays available: grapple import goal_t3v7hb
```

```text
$ grapple logs goal_t3v7hb --type goal,node,run.stopping,run.exited,signal
TIME      SOURCE    NODE         EVENT               DETAIL
15:10:02  grapple   -            goal.created        By you (uid 501) at the CLI. Repo payments from main. Deadline 23:10.
15:10:02  grapple   node_s4m1qf  node.created        Root node. claude on claude-main. Scope v1, the default scope.
15:10:02  grapple   node_s4m1qf  node.pending        Queued to start. claude-main has 0 of 2 in use.
15:10:05  grapple   node_s4m1qf  node.running        run_n2c5j8 on mac. claude-main has 1 of 2 in use.
15:10:07  grapple   node_s4m1qf  signal.sent         Goal started notice to +1 555 0142. Accepts stop. Reply code stored as a hash.
15:13:20  grapple   node_y7d3ka  node.spawned        By node_s4m1qf, edge spawned. claude on claude-main. Scope v1: its own clone of payments with node_s4m1qf's work, read-write, plus claude's harness base. Deadline 23:10.
                                                     task, agent wrote:
                                                     "Move the webhook signature check into a new verifier package with its own tests"
15:13:20  grapple   node_y7d3ka  node.pending        Starts once node_s4m1qf's latest bundle is ready.
15:13:40  grapple   node_y7d3ka  node.running        run_q8v1m4 on mac. claude-main has 2 of 2 in use.
15:17:05  grapple   node_x2r9pb  node.spawned        By node_y7d3ka, edge spawned. codex on codex-main. Scope v1: its own clone of payments with node_y7d3ka's work, read-write, plus codex's harness base. Deadline 23:10.
                                                     task, agent wrote:
                                                     "Review the new verifier package API for breaking changes"
15:17:05  grapple   node_x2r9pb  node.pending        Starts once node_y7d3ka's bundle is pulled.
15:17:09  grapple   node_y7d3ka  node.waiting        On node_x2r9pb. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "verifier package created with Verify and its tests. Old call sites still use the inline check. Waiting on the API review before I move them."
15:17:22  grapple   node_y7d3ka  run.exited          run_q8v1m4, exit status 0 after its turn ended. Bundle and transcript pulled. claude-main has 1 of 2 in use.
15:18:01  grapple   node_x2r9pb  node.running        run_r5w7e3 on mac. codex-main has 1 of 1 in use.
15:24:31  grapple   node_y7d3ka  node.killed         By you (uid 501) at the CLI. Subtree: node_x2r9pb.
15:24:31  grapple   node_x2r9pb  node.killed         Its ancestor node_y7d3ka was killed.
15:24:31  grapple   node_s4m1qf  node.child_ended    node_y7d3ka ended as killed. node_s4m1qf keeps running and gets that result.
15:24:31  grapple   node_x2r9pb  run.stopping        run_r5w7e3. Stop request sent on stdin.
15:24:38  grapple   node_x2r9pb  run.exited          run_r5w7e3, exit status 0 after the stop request. Bundle pulled. Audit log intact. codex-main has 0 of 1 in use.
15:40:12  grapple   node_s4m1qf  signal.received     Quote-reply "stop" from +1 555 0142, device 1, pinned key. Code matched the goal_t3v7hb start notice. Accepted.
15:40:12  grapple   node_s4m1qf  node.killed         Stopped over Signal by +1 555 0142. No live descendants left.
15:40:12  grapple   -            goal.killed         Root node killed.
15:40:12  grapple   node_s4m1qf  run.stopping        run_n2c5j8. Stop request sent on stdin.
15:40:19  grapple   node_s4m1qf  run.exited          run_n2c5j8, exit status 0 after the stop request. Bundle pulled. Audit log intact. claude-main has 0 of 2 in use.
15:40:20  grapple   node_s4m1qf  signal.sent         "Goal stopped" answer to +1 555 0142, sent once every sandbox in the goal had stopped.
```

## 3. Kill a live run

FR-CLI-4 names `grapple kill <run>`. A run ID kills the node that run belongs to, with its subtree, and only while the run is live (FR-GC-3). The same kill at 15:24, given by run, looks like this.

```text
$ grapple kill run_r5w7e3 --yes
run_r5w7e3 belongs to node_x2r9pb in goal_t3v7hb. Killing node_x2r9pb, which has no children.
15:24:31  node_x2r9pb ended as killed.
15:24:31  run_r5w7e3  stop request sent to the launch wrapper
15:24:38  run_r5w7e3  the wrapper wrote the bundle and exited, and the workcell run supervisor exited
15:24:39  run_r5w7e3  workcell ls shows the session stopped. Work tree pulled. Audit log intact.
Killed 1 node. Its work stays available to import.
```

Exit status 0. This variant leaves `node_y7d3ka` waiting. Its wait on `node_x2r9pb` resolves as `killed`, and it resumes. [10-errors.md](10-errors.md#10-a-command-on-something-already-ended) shows a kill of a run that already exited.
