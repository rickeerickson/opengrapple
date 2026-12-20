# 09. Find an interrupted node after a restart, and retry it

- Flow: F9 Restart and retry
- Requirements: FR-LC-3, FR-LC-5, FR-LC-6, FR-GR-12, NFR-1, NFR-2, ADR-021, ADR-022
- Phone side: [../signal/02-run-notices.md](../signal/02-run-notices.md)

The Mac restarts at 14:22 while `run_m3t8w2` runs `node_b6q2zs`. launchd starts the daemon after boot, and it recovers before it takes requests. The run ended with no turn end and left no bundle, so `node_b6q2zs` becomes `interrupted`, and its work falls back to the bundle from `run_j2k7v4`. Grapple never resumes an interrupted node on its own (FR-LC-6). At 14:30 the person retries it.

## 1. The daemon is still recovering, 14:25

```text
$ grapple status
grapple: the daemon is recovering after a restart and isn't taking requests yet. Try again in a moment.
```

Exit status 1.

## 2. What the restart left, 14:27

```text
$ grapple status
Goals live or ended in the last 24 hours.

GOAL         STATE        STARTED  ENDED  NODES  TITLE
goal_r8y4nc  interrupted  13:02    -      1      Rename the ledger enum values to past tense
goal_w2z5ra  completed    11:20    11:41  1      Review refs/grapple/q4m8tz/node_h2c9wd for correctness
goal_q4m8tz  completed    09:14    11:02  3      Add retry logic to the payments client

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
goal_r8y4nc       19     119         1,582,000  36,500      $2.70
goal_w2z5ra       7      44          655,000    11,800      not reported
goal_q4m8tz       42     226         3,523,000  78,600      $4.73 for 2 of 3 nodes

1 node is interrupted, and Grapple won't resume it on its own. See grapple status goal_r8y4nc.
```

The completed goals didn't rerun (FR-LC-3).

```text
$ grapple status goal_r8y4nc
goal_r8y4nc  interrupted  "Rename the ledger enum values to past tense"
Repo ledger-schema from main. Started 13:02. Deadline 21:02.

NODE          STATE        HARNESS  ACCOUNT      RUN  SINCE  DETAIL
node_b6q2zs   interrupted  claude   claude-main  -    14:26  root. run_m3t8w2 ended in the restart with no turn end.

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_b6q2zs       19     119         1,582,000  36,500      $2.70
goal total        19     119         1,582,000  36,500      $2.70

Budget (reported)  19 of 120 turns, 1,618,500 of 8,000,000 tokens, 119 of 600 tool calls
Next               grapple retry node_b6q2zs, or grapple kill goal_r8y4nc
```

`logs` with no ID shows every event, including the daemon's own.

```text
$ grapple logs --since 14:20 --until 14:27
TIME      SOURCE    NODE         EVENT               DETAIL
14:25:40  grapple   -            daemon.started      grapple serve 0.1.0 as _grapple. Took the single-instance lock. Recovering before it takes requests.
14:25:41  grapple   -            recovery.fenced     Ended 0 other processes of _grapple. workcell ls shows no session running.
14:26:02  grapple   node_b6q2zs  run.exited          run_m3t8w2 lost in the restart. Its last event was at 14:22:07, and no turn end. Work tree pulled into /Library/Grapple/staging/run_m3t8w2. No bundle in it.
14:26:03  grapple   node_b6q2zs  run.checked         workcell verify after the run stopped failed. The audit log is incomplete, as a killed supervisor leaves it. run_m3t8w2 is unverified.
14:26:03  grapple   node_b6q2zs  node.interrupted    run_m3t8w2 ended with no turn end and no recorded wait. Its work is back at run_j2k7v4's bundle.
14:26:10  grapple   -            recovery.done       1 node interrupted, 0 nodes waiting, 0 gates open. Scheduling resumed.
14:26:11  grapple   node_b6q2zs  signal.sent         Node interrupted notice to +1 555 0142.

Hidden: 3 tool.called and 1 usage.reported events. Show them with --all.
```

The hidden events are `run_m3t8w2`'s last ones, from 14:20 to 14:22:07. A node that had recorded a wait would stay `waiting` instead (FR-LC-6), and a gate still open would expire on its own time.

## 3. Retry, 14:30

A retry starts a new session from the node's recorded inputs, with the same scope or a narrower one (FR-LC-5). The same scope needs no Touch ID. `--scope <file>` narrows it, and a file that adds anything is refused.

```text
$ grapple retry node_b6q2zs
Retry node_b6q2zs in goal_r8y4nc.

Task       "Rename the ledger enum values to past tense" (your text)
Scope      v1, the scope it had
Work       from run_j2k7v4's bundle, 13:40. run_m3t8w2 left no bundle.
           Its pulled work tree stays in /Library/Grapple/staging/run_m3t8w2 for you to look at.
Note       the new session is told that earlier attempts may have changed the work
Children   none

14:30:04  workcell explain   passed       planned settings match the run's scope
14:30:05  workcell run       running      session started
14:30:06  workcell verify    passed       audit log intact
14:30:06  prompt             sent         held until verify passed
          scope as started   unconfirmed  Workcell records no launch summary

Retrying in run_p4x6z9. Follow it: grapple logs -f node_b6q2zs
```

Exit status 0. If the node had children, they would stay in the graph in their own states.

## 4. Done, 14:52

```text
$ grapple status node_b6q2zs
node_b6q2zs  completed  root of goal_r8y4nc
Task        "Rename the ledger enum values to past tense" (your text)
Harness     claude on claude-main, runner mac
Scope       v1, the default scope
Ended       14:51, result reported
Result      agent wrote:
            "Renamed all 46 ledger enum values to past tense, regenerated the Go code, and updated the JSON fixtures. Wire names keep their old numbers, so the change is compatible."

RUN         STARTED  ENDED  HOW IT STARTED                         HOW IT ENDED             AUDIT LOG
run_j2k7v4  13:02    13:40  new session                            stopped for usage limit  intact
run_m3t8w2  14:05    14:22  handoff with a digest                  lost in the restart      unverified, incomplete
run_p4x6z9  14:30    14:51  retry by you, from run_j2k7v4's work   completed                intact

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
run_j2k7v4        14     88          1,180,000  27,400      $2.02
run_m3t8w2        5      31          402,000    9,100       $0.68
run_p4x6z9        9      52          618,000    15,800      $1.12
node total        28     171         2,200,000  52,300      $3.82
```

`run_m3t8w2` stays unverified. Its work never reached a bundle, so nothing from it can be imported.
