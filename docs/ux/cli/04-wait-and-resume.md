# 04. Watch a node spawn a child, wait, and resume

- Flow: F4 Wait and resume
- Requirements: FR-GR-2, FR-GR-10, FR-GR-11, FR-GR-13, FR-EX-9, FR-OB-6, FR-AC-1, ADR-022

Goal 1 from 09:31 to 11:03. `node_h2c9wd` spawns two children in turn and waits on each. While a node waits, it holds no sandbox and no account slot (FR-EX-9). `node_h2c9wd` resumes natively from its own checked transcript. `node_p7xk3r` resumes from a handoff, because the Codex adapter doesn't declare session resume yet (ADR-022).

## 1. The parent waits on its first child, 09:31

`node_h2c9wd` spawned `node_p7xk3r` and called `wait`. Its run is still stopping, so the child hasn't started (FR-GR-11).

```text
$ grapple status goal_q4m8tz
goal_q4m8tz  waiting  "Add retry logic to the payments client"
Repo payments from main. Started 09:14. Deadline 17:14.

NODE             STATE    HARNESS  ACCOUNT      RUN         SINCE  DETAIL
node_h2c9wd      waiting  claude   claude-main  run_a1f3k9  09:31  root, waiting on node_p7xk3r. run_a1f3k9 is stopping.
└─ node_p7xk3r   pending  codex    codex-main   -           09:31  starts once node_h2c9wd's bundle is pulled

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_h2c9wd       11     58          980,000    24,100      $1.67
node_p7xk3r       0      0           0          0           not reported
goal total        11     58          980,000    24,100      $1.67 for 1 of 2 nodes

Budget (reported)  11 of 120 turns, 1,004,100 of 8,000,000 tokens, 58 of 600 tool calls
Accounts           claude-main 1 of 2 in use, codex-main 0 of 1 in use
```

The tree comes from the event log (FR-OB-6). `├─` and `└─` mark `spawned` edges.

## 2. Both children spawned, 10:12

`node_p7xk3r` completed at 09:52. `node_h2c9wd` resumed, spawned `node_v5bn6e`, and waits again. `node_v5bn6e` waits on a high-risk gate, the subject of [06-high-risk-gate.md](06-high-risk-gate.md).

```text
$ grapple status goal_q4m8tz
goal_q4m8tz  waiting  "Add retry logic to the payments client"
Repo payments from main. Started 09:14. Deadline 17:14.

NODE             STATE      HARNESS  ACCOUNT      RUN  SINCE  DETAIL
node_h2c9wd      waiting    claude   claude-main  -    10:05  root, waiting on node_v5bn6e
├─ node_p7xk3r   completed  codex    codex-main   -    09:52  result reported
└─ node_v5bn6e   waiting    claude   claude-main  -    10:07  waiting on gate_m6t2xh, high risk, approve at this Mac

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_h2c9wd       18     96          1,620,000  38,900      $2.71
node_p7xk3r       9      61          812,000    14,200      not reported
node_v5bn6e       3      9           118,000    2,400       $0.24
goal total        30     166         2,550,000  55,500      $2.95 for 2 of 3 nodes

Budget (reported)  30 of 120 turns, 2,605,500 of 8,000,000 tokens, 166 of 600 tool calls
Accounts           claude-main 0 of 2 in use, codex-main 0 of 1 in use
Open gates         gate_m6t2xh. See grapple gates.
```

No node runs, so no account slot is in use. `status` on a node shows its runs, how each one started, and the text its agent wrote. A child's task is agent text, since the parent's agent wrote it in the `spawn` call.

```text
$ grapple status node_h2c9wd
node_h2c9wd  waiting  root of goal_q4m8tz
Task        "Add retry logic to the payments client" (your text)
Harness     claude on claude-main, runner mac
Scope       v1, the default scope
Deadline    17:14
Waiting     since 10:05 on node_v5bn6e. It resumes once node_v5bn6e ends.
Checkpoint  10:05
            agent wrote:
            "Added a total timeout and a 429 Retry-After test from the review. Spawned node_v5bn6e to run the retry tests against the PayLink sandbox. Waiting on its result."

Children
  node_p7xk3r  completed  spawned 09:31, result reported 09:52
               task, agent wrote:
               "Review the retry change for correctness and missing tests"
  node_v5bn6e  waiting    spawned 10:05, waiting on gate_m6t2xh
               task, agent wrote:
               "Run the retry tests against the PayLink sandbox API"

RUN         STARTED  ENDED  HOW IT STARTED                        AUDIT LOG
run_a1f3k9  09:14    09:31  new session                           intact
run_c8d2m4  09:52    10:05  native resume, session of run_a1f3k9  intact

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
run_a1f3k9        11     58          980,000    24,100      $1.67
run_c8d2m4        7      38          640,000    14,800      $1.04
node total        18     96          1,620,000  38,900      $2.71
```

## 3. The whole graph over time, 11:03

The goal completed at 11:02. A type filter limits the log to the graph's lifecycle, i.e. spawns, waits, gates, resumes, and run exits.

```text
$ grapple logs goal_q4m8tz --type goal,node,gate,resume,run.exited
TIME      SOURCE    NODE         EVENT               DETAIL
09:14:02  grapple   -            goal.created        By you (uid 501) at the CLI. Repo payments from main. Deadline 17:14.
09:14:02  grapple   node_h2c9wd  node.created        Root node. claude on claude-main. Scope v1, the default scope.
09:14:02  grapple   node_h2c9wd  node.pending        Queued to start. claude-main has 0 of 2 in use.
09:14:05  grapple   node_h2c9wd  node.running        run_a1f3k9 on mac. claude-main has 1 of 2 in use.
09:31:10  grapple   node_p7xk3r  node.spawned        By node_h2c9wd, edge spawned. codex on codex-main. Scope v1: its own clone of payments with node_h2c9wd's work, read-write, plus codex's harness base. Deadline 17:14.
                                                     task, agent wrote:
                                                     "Review the retry change for correctness and missing tests"
09:31:10  grapple   node_p7xk3r  node.pending        Starts once node_h2c9wd's bundle is pulled.
09:31:14  grapple   node_h2c9wd  node.waiting        On node_p7xk3r. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "Retry wrapper added in client/retry.go with exponential backoff and jitter. Unit tests pass. Next step after review: wire it into Client.Do and cover POST calls."
09:31:27  grapple   node_h2c9wd  run.exited          run_a1f3k9, exit status 0 after its turn ended. Bundle and transcript pulled. claude-main has 0 of 2 in use.
09:32:04  grapple   node_p7xk3r  node.running        run_e4j7q2 on mac. codex-main has 1 of 1 in use.
09:33:40  grapple   node_p7xk3r  gate.requested      gate_k3r8vb. repo.read on ledger-schema. Low risk. Against scope v1. Expires 10:33.
09:33:44  grapple   node_p7xk3r  node.waiting        On gate_k3r8vb. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "Read client/retry.go and its tests. I need ledger-schema to check which payment status values are final before I judge the retry mapping."
09:33:51  grapple   node_p7xk3r  run.exited          run_e4j7q2, exit status 0 after its turn ended. Bundle pulled. codex-main has 0 of 1 in use.
09:36:12  grapple   node_p7xk3r  gate.decided        gate_k3r8vb approved over Signal by +1 555 0142, device 1, pinned key. Code matched, stored as a hash. Scope v1 becomes v2.
09:36:12  grapple   node_p7xk3r  node.pending        Every blocker resolved. Resume queued as run_f9n5t8.
09:36:13  grapple   node_p7xk3r  resume.planned      Handoff, because the codex adapter doesn't declare session resume. The handoff holds the task, scope v2, the 09:33 checkpoint, gate_k3r8vb approved, and the work in run_e4j7q2's bundle.
09:36:16  grapple   node_p7xk3r  node.running        run_f9n5t8 on mac, with repo.read on ledger-schema. codex-main has 1 of 1 in use.
09:52:20  grapple   node_p7xk3r  node.result         Result reported through report_result. Trust label: trusted.
                                                     agent wrote:
                                                     "Two findings. 1. The retry loop does not cap total wait time, so a slow upstream can hold a call for minutes. 2. No test covers a 429 response with a Retry-After header. Suggest a total timeout and a" [cut]
09:52:21  grapple   node_p7xk3r  node.completed      Result reported and turn ended.
09:52:28  grapple   node_p7xk3r  run.exited          run_f9n5t8, exit status 0. Bundle pulled. codex-main has 0 of 1 in use.
09:52:28  grapple   node_h2c9wd  node.pending        Every blocker resolved, node_p7xk3r completed. Resume queued as run_c8d2m4.
09:52:29  grapple   node_h2c9wd  resume.planned      Native resume of the session from run_a1f3k9. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_a1f3k9 wrote a bundle. node_p7xk3r's result goes in as a new message.
09:52:33  grapple   node_h2c9wd  node.running        run_c8d2m4 on mac. claude-main has 1 of 2 in use.
10:05:08  grapple   node_v5bn6e  node.spawned        By node_h2c9wd, edge spawned. claude on claude-main. Scope v1: its own clone of payments with node_h2c9wd's work, read-write, plus claude's harness base. Deadline 17:14.
                                                     task, agent wrote:
                                                     "Run the retry tests against the PayLink sandbox API"
10:05:08  grapple   node_v5bn6e  node.pending        Starts once node_h2c9wd's bundle is pulled.
10:05:11  grapple   node_h2c9wd  node.waiting        On node_v5bn6e. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "Added a total timeout and a 429 Retry-After test from the review. Spawned node_v5bn6e to run the retry tests against the PayLink sandbox. Waiting on its result."
10:05:24  grapple   node_h2c9wd  run.exited          run_c8d2m4, exit status 0 after its turn ended. Bundle and transcript pulled. claude-main has 0 of 2 in use.
10:05:40  grapple   node_v5bn6e  node.running        run_g3w6y1 on mac. claude-main has 1 of 2 in use.
10:07:31  grapple   node_v5bn6e  gate.requested      gate_m6t2xh. Egress to sandbox.paylink.test:443. High risk, egress beyond the default scope. Against scope v1. Expires 11:07.
10:07:35  grapple   node_v5bn6e  node.waiting        On gate_m6t2xh. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "Retry tests are ready in client/paylink_sandbox_test.go. Waiting on egress to sandbox.paylink.test:443 to run them."
10:07:49  grapple   node_v5bn6e  run.exited          run_g3w6y1, exit status 0 after its turn ended. Bundle and transcript pulled. claude-main has 0 of 2 in use.
10:21:14  grapple   node_v5bn6e  gate.decided        gate_m6t2xh approved by you (uid 501) at the CLI. Touch ID signature verified. Scope v1 becomes v2.
10:21:14  grapple   node_v5bn6e  node.pending        Every blocker resolved. Resume queued as run_h6k2r9.
10:21:15  grapple   node_v5bn6e  resume.planned      Native resume of the session from run_g3w6y1. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_g3w6y1 wrote a bundle. gate_m6t2xh's decision goes in as a new message.
10:21:19  grapple   node_v5bn6e  node.running        run_h6k2r9 on mac, with egress to sandbox.paylink.test:443. claude-main has 1 of 2 in use.
10:48:02  grapple   node_v5bn6e  node.result         Result reported through report_result. Trust label: trusted.
                                                     agent wrote:
                                                     "All 14 retry tests pass against the PayLink sandbox. 429 responses honor Retry-After, 503 responses back off with jitter, and the total timeout stops a call at 30 seconds."
10:48:03  grapple   node_v5bn6e  node.completed      Result reported and turn ended.
10:48:15  grapple   node_v5bn6e  run.exited          run_h6k2r9, exit status 0. Bundle pulled. claude-main has 0 of 2 in use.
10:48:15  grapple   node_h2c9wd  node.pending        Every blocker resolved, node_v5bn6e completed. Resume queued as run_d5h8p6.
10:48:16  grapple   node_h2c9wd  resume.planned      Native resume of the session from run_c8d2m4. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_c8d2m4 wrote a bundle. node_v5bn6e's result goes in as a new message.
10:48:20  grapple   node_h2c9wd  node.running        run_d5h8p6 on mac. claude-main has 1 of 2 in use.
11:02:05  grapple   node_h2c9wd  node.result         Result reported through report_result. Trust label: trusted.
                                                     agent wrote:
                                                     "Retry logic is in client/retry.go and wired into Client.Do. POST calls retry only with an idempotency key. Added a CI step for the retry tests and a CLAUDE.md note on the retry policy."
11:02:06  grapple   node_h2c9wd  node.completed      Result reported and turn ended.
11:02:14  grapple   node_h2c9wd  run.exited          run_d5h8p6, exit status 0. Bundle pulled. claude-main has 0 of 2 in use.
11:02:14  grapple   -            goal.completed      Root node completed.
```

The 09:52 result is cut at 200 characters, and `[cut]` follows the closing quote (FR-GC-5). Agent text is collapsed to one line, so it can't start a line of its own. The terminal wraps it.

`--json` shows what the resume checked. This is the API's event for the 09:52 resume.

```text
$ grapple logs node_h2c9wd --json --type resume --until 10:00
{"seq":403,"id":"event_xyfxa6","time":"2026-12-21T09:52:29-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_c8d2m4","actor":{"kind":"grapple"},"source":"grapple","type":"resume.planned","schema":1,"data":{"mode":"native","from_run":"run_a1f3k9","checks":{"transcript_matches_stream":true,"untrusted_label":false,"harness_version":{"wrote":"2.1.318","now":"2.1.318"},"bundle_written":true},"scope_version":1,"blockers":[{"kind":"node","node":"node_p7xk3r","outcome":"completed","trust":"trusted"}]}}
```

## 4. The final state, 11:03

```text
$ grapple status goal_q4m8tz
goal_q4m8tz  completed  "Add retry logic to the payments client"
Repo payments from main. Started 09:14. Ended 11:02.

NODE             STATE      HARNESS  ACCOUNT      RUN  SINCE  DETAIL
node_h2c9wd      completed  claude   claude-main  -    11:02  root, result reported
├─ node_p7xk3r   completed  codex    codex-main   -    09:52  result reported
└─ node_v5bn6e   completed  claude   claude-main  -    10:48  result reported

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_h2c9wd       27     143         2,410,000  58,300      $4.12
node_p7xk3r       9      61          812,000    14,200      not reported
node_v5bn6e       6      22          301,000    6,100       $0.61
goal total        42     226         3,523,000  78,600      $4.73 for 2 of 3 nodes

Budget (reported)  42 of 120 turns, 3,601,600 of 8,000,000 tokens, 226 of 600 tool calls
Import             not imported. grapple import goal_q4m8tz
```
