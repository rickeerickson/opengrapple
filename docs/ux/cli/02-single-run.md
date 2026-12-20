# 02. Start a run, watch it, and read its log

- Flow: F2 Single run
- Requirements: FR-RN-1 to FR-RN-6, FR-CLI-1, FR-CLI-2, FR-CLI-5, FR-CLI-7, FR-GR-1, FR-AC-3, FR-OB-1, FR-OB-2
- Phone side: [../signal/02-run-notices.md](../signal/02-run-notices.md)

Sessions 1 to 4 show goal 1's start at 09:14 on Monday 2026-12-21. Session 5 shows goal 2, a single Codex run from start to end, which starts from the ref imported in [03-import.md](03-import.md).

## 1. Start goal 1

```text
$ grapple run --agent claude --repo ~/src/payments "Add retry logic to the payments client"
Goal       goal_q4m8tz  "Add retry logic to the payments client"
Root node  node_h2c9wd  claude on claude-main
Run        run_a1f3k9
Repo       payments, Grapple's copy of ~/src/payments, from main
           Sent main from ~/src/payments as a git bundle.
Branch     grapple/q4m8tz/node_h2c9wd, a new branch in the run's own clone
Scope      v1, the default scope
             clone of payments, read-write
             egress api.anthropic.com:443, claude's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, claude-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   17:14 today

09:14:04  workcell explain   passed       planned settings match the run's scope
09:14:05  workcell run       running      session started
09:14:06  workcell verify    passed       audit log intact
09:14:06  prompt             sent         held until verify passed
          scope as started   unconfirmed  Workcell records no launch summary
09:14:07  Signal             sent         Goal started notice to +1 555 0142

Started. Follow it:  grapple logs -f goal_q4m8tz
Stop it:             grapple kill goal_q4m8tz, or quote-reply stop to the Signal notice
```

Exit status 0. `grapple run` returns once the prompt is sent. `--repo` takes the path of a repo declared at setup, or its name.

## 2. Follow the log

`logs -f` hides `tool.called` and `usage.reported` events, since a run makes many of them. The first line says so.

```text
$ grapple logs -f goal_q4m8tz
Following goal_q4m8tz. Hidden: tool.called, usage.reported (show them with --all). Ctrl-C stops following.
TIME      SOURCE    NODE         EVENT               DETAIL
09:14:02  grapple   -            goal.created        By you (uid 501) at the CLI. Repo payments from main. Deadline 17:14.
09:14:02  grapple   node_h2c9wd  node.created        Root node. claude on claude-main. Scope v1, the default scope.
09:14:02  grapple   node_h2c9wd  node.pending        Queued to start. claude-main has 0 of 2 in use.
09:14:03  grapple   node_h2c9wd  run.launching       run_a1f3k9. Clone of payments at main, new branch grapple/q4m8tz/node_h2c9wd.
09:14:04  grapple   node_h2c9wd  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.anthropic.com:443, one secret binding (anthropic), the run's own policy file.
09:14:05  grapple   node_h2c9wd  run.started         Session running. Account claude-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
09:14:05  grapple   node_h2c9wd  node.running        run_a1f3k9 on mac. claude-main has 1 of 2 in use.
09:14:06  grapple   node_h2c9wd  run.checked         workcell verify passed on the live session. Audit log intact.
09:14:06  grapple   node_h2c9wd  run.prompt_sent     Task prompt sent on stdin.
09:14:07  reported  node_h2c9wd  harness.init        claude 2.1.318. Its tool list matches the run's list. WebFetch and WebSearch are excluded.
09:14:07  grapple   node_h2c9wd  signal.sent         Goal started notice to +1 555 0142. Reply code stored as a hash.
^C
```

Exit status 0 after Ctrl-C. `SOURCE` is `grapple` for Grapple's own events, `workcell` for Workcell's audit records, and `reported` for what the harness reported, which Grapple can't verify (FR-OB-1).

## 3. Check status at 09:20

```text
$ grapple status
Goals live or ended in the last 24 hours.

GOAL         STATE    STARTED  ENDED  NODES  TITLE
goal_q4m8tz  running  09:14    -      1      Add retry logic to the payments client

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
goal_q4m8tz       4      21          356,000    8,400       $0.61
```

```text
$ grapple status goal_q4m8tz
goal_q4m8tz  running  "Add retry logic to the payments client"
Repo payments from main. Started 09:14. Deadline 17:14.

NODE          STATE    HARNESS  ACCOUNT      RUN         SINCE  DETAIL
node_h2c9wd   running  claude   claude-main  run_a1f3k9  09:14  root

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_h2c9wd       4      21          356,000    8,400       $0.61
goal total        4      21          356,000    8,400       $0.61

Budget (reported)  4 of 120 turns, 364,400 of 8,000,000 tokens, 21 of 600 tool calls
Accounts           claude-main 1 of 2 in use
```

`--json` prints the API's goal resource (ADR-019). Usage objects carry `"source": "harness-reported"`, and a cost the harness didn't report is `null`.

```text
$ grapple status goal_q4m8tz --json
{
  "id": "goal_q4m8tz",
  "tenant": "tenant_a2e7kw",
  "workspace": "workspace_b5n8qd",
  "title": "Add retry logic to the payments client",
  "state": "running",
  "repo": {"name": "payments", "from": "main"},
  "root_node": "node_h2c9wd",
  "created_at": "2026-12-21T09:14:02-08:00",
  "ended_at": null,
  "deadline": "2026-12-21T17:14:02-08:00",
  "budget": {
    "goal": {"turns": 120, "tokens": 8000000, "tool_calls": 600},
    "per_node": {"turns": 40, "tokens": 3000000, "tool_calls": 250}
  },
  "usage": {
    "source": "harness-reported",
    "turns": 4,
    "tool_calls": 21,
    "tokens_in": 356000,
    "tokens_out": 8400,
    "cost_usd": "0.61",
    "cost_reported_by": ["node_h2c9wd"]
  },
  "nodes": [
    {
      "id": "node_h2c9wd",
      "goal": "goal_q4m8tz",
      "parent": null,
      "state": "running",
      "state_since": "2026-12-21T09:14:05-08:00",
      "harness": "claude",
      "account": "claude-main",
      "runner": "mac",
      "scope_version": 1,
      "current_run": "run_a1f3k9",
      "runs": ["run_a1f3k9"],
      "children": [],
      "blockers": [],
      "deadline": "2026-12-21T17:14:02-08:00",
      "usage": {
        "source": "harness-reported",
        "turns": 4,
        "tool_calls": 21,
        "tokens_in": 356000,
        "tokens_out": 8400,
        "cost_usd": "0.61"
      }
    }
  ]
}
```

## 4. Read the log with every event, and as JSON

`--all` adds tool calls and per-turn usage. The text view shows each tool's name only. Its input is agent text, so it appears only in `--json`, marked untrusted.

```text
$ grapple logs node_h2c9wd --all --since 09:14:07 --until 09:14:45
TIME      SOURCE    NODE         EVENT               DETAIL
09:14:07  reported  node_h2c9wd  harness.init        claude 2.1.318. Its tool list matches the run's list. WebFetch and WebSearch are excluded.
09:14:07  grapple   node_h2c9wd  signal.sent         Goal started notice to +1 555 0142. Reply code stored as a hash.
09:14:19  reported  node_h2c9wd  usage.reported      Model turn 1. 61,000 tokens in, 1,700 out, $0.10.
09:14:19  reported  node_h2c9wd  tool.called         Read
09:14:24  reported  node_h2c9wd  tool.called         Grep
09:14:31  reported  node_h2c9wd  tool.called         Read
```

`--json` prints one event per line in `seq` order, with the ADR-003 envelope. This shows the run's launch events.

```text
$ grapple logs run_a1f3k9 --json --type run
{"seq":191,"id":"event_r7v794","time":"2026-12-21T09:14:03-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"grapple"},"source":"grapple","type":"run.launching","schema":1,"data":{"runner":"mac","repo":"payments","from":"main","branch":"grapple/q4m8tz/node_h2c9wd","scope_version":1,"account":"claude-main"}}
{"seq":192,"id":"event_rrt7wg","time":"2026-12-21T09:14:04-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"grapple"},"source":"grapple","type":"run.checked","schema":1,"data":{"check":"workcell-explain","result":"pass","planned":{"workspace":"copy","caches":[{"name":"grapple-tools","mode":"ro"}],"egress":["api.anthropic.com:443"],"secrets":[{"provider":"anthropic","env":"ANTHROPIC_API_KEY"}],"policy_files":["/Library/Grapple/runs/run_a1f3k9/config/workcell/config.toml"]},"mismatches":[]}}
{"seq":193,"id":"event_f5tsyx","time":"2026-12-21T09:14:05-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"grapple"},"source":"grapple","type":"run.started","schema":1,"data":{"scope_as_started":"unconfirmed","account":"claude-main","credential":{"kind":"api-key","binding":"workcell-secret","guest_holds":"placeholder"}}}
{"seq":195,"id":"event_5fdrke","time":"2026-12-21T09:14:06-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"grapple"},"source":"grapple","type":"run.checked","schema":1,"data":{"check":"workcell-verify-live","result":"pass"}}
{"seq":196,"id":"event_cv582y","time":"2026-12-21T09:14:06-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"grapple"},"source":"grapple","type":"run.prompt_sent","schema":1,"data":{"channel":"stdin","prompt":"task"}}
```

`--type` takes event type prefixes, so `run` matches `run.launching`, `run.checked`, and the rest. Seq 194 is `node.running`, which the filter leaves out.

A harness-reported event carries `observed_at`, the time the runner saw it, and marks agent text as untrusted.

```text
$ grapple logs node_h2c9wd --json --type tool --until 09:14:20
{"seq":200,"id":"event_bxpry3","time":"2026-12-21T09:14:19-08:00","observed_at":"2026-12-21T09:14:19-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_h2c9wd","run":"run_a1f3k9","actor":{"kind":"node","node":"node_h2c9wd"},"source":"harness-reported","type":"tool.called","schema":1,"data":{"tool":"Read","input":{"text":"{\"file_path\":\"/workspace/client/client.go\"}","untrusted":true}}}
```

## 5. Goal 2, one Codex run from start to end

At 11:20 the person starts a review of the work imported at 11:10. `--branch` takes a branch or a ref in Grapple's copy of the repo.

```text
$ grapple run --agent codex --repo payments --branch refs/grapple/q4m8tz/node_h2c9wd "Review refs/grapple/q4m8tz/node_h2c9wd for correctness"
Goal       goal_w2z5ra  "Review refs/grapple/q4m8tz/node_h2c9wd for correctness"
Root node  node_j8f4hv  codex on codex-main
Run        run_k7s3d5
Repo       payments, Grapple's copy of ~/src/payments, from refs/grapple/q4m8tz/node_h2c9wd
           The ref is already in Grapple's copy, imported at 11:10. Nothing sent from ~/src/payments.
Branch     grapple/w2z5ra/node_j8f4hv, a new branch in the run's own clone
Scope      v1, the default scope
             clone of payments, read-write
             egress api.openai.com:443, codex's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, codex-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   19:20 today

11:20:06  workcell explain   passed       planned settings match the run's scope
11:20:07  workcell run       running      session started
11:20:08  workcell verify    passed       audit log intact
11:20:08  prompt             sent         held until verify passed
          scope as started   unconfirmed  Workcell records no launch summary
11:20:09  Signal             sent         Goal started notice to +1 555 0142

Started. Follow it:  grapple logs -f goal_w2z5ra
Stop it:             grapple kill goal_w2z5ra, or quote-reply stop to the Signal notice
```

At 11:42, after the goal ends:

```text
$ grapple status goal_w2z5ra
goal_w2z5ra  completed  "Review refs/grapple/q4m8tz/node_h2c9wd for correctness"
Repo payments from refs/grapple/q4m8tz/node_h2c9wd. Started 11:20. Ended 11:41.

NODE          STATE      HARNESS  ACCOUNT     RUN  SINCE  DETAIL
node_j8f4hv   completed  codex    codex-main  -    11:41  root, result reported

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_j8f4hv       7      44          655,000    11,800      not reported
goal total        7      44          655,000    11,800      not reported

Budget (reported)  7 of 120 turns, 666,800 of 8,000,000 tokens, 44 of 600 tool calls
Import             not imported. grapple import goal_w2z5ra
```

```text
$ grapple logs goal_w2z5ra
TIME      SOURCE    NODE         EVENT               DETAIL
11:20:04  grapple   -            goal.created        By you (uid 501) at the CLI. Repo payments from refs/grapple/q4m8tz/node_h2c9wd. Deadline 19:20.
11:20:04  grapple   node_j8f4hv  node.created        Root node. codex on codex-main. Scope v1, the default scope.
11:20:04  grapple   node_j8f4hv  node.pending        Queued to start. codex-main has 0 of 1 in use.
11:20:05  grapple   node_j8f4hv  run.launching       run_k7s3d5. Clone of payments at refs/grapple/q4m8tz/node_h2c9wd, new branch grapple/w2z5ra/node_j8f4hv.
11:20:06  grapple   node_j8f4hv  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.openai.com:443, one secret binding (openai), the run's own policy file.
11:20:07  grapple   node_j8f4hv  run.started         Session running. Account codex-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
11:20:07  grapple   node_j8f4hv  node.running        run_k7s3d5 on mac. codex-main has 1 of 1 in use.
11:20:08  grapple   node_j8f4hv  run.checked         workcell verify passed on the live session. Audit log intact.
11:20:08  grapple   node_j8f4hv  run.prompt_sent     Task prompt sent on stdin.
11:20:09  reported  node_j8f4hv  harness.init        codex, the build pinned in grapple-tools. Session started.
11:20:09  grapple   node_j8f4hv  signal.sent         Goal started notice to +1 555 0142. Reply code stored as a hash.
11:41:02  grapple   node_j8f4hv  node.result         Result reported through report_result. Trust label: trusted.
                                                     agent wrote:
                                                     "No blocking issues. One note: Retry-After values above the total timeout are clamped without a log line, which hides throttling. Suggest a debug log when clamping."
11:41:03  reported  node_j8f4hv  turn.ended          Session turn ended. Run totals: 7 model turns, 44 tool calls, 655,000 tokens in, 11,800 out, cost not reported.
11:41:03  grapple   node_j8f4hv  node.completed      Result reported and turn ended.
11:41:09  grapple   node_j8f4hv  run.exited          Exit status 0. Bundle written in the sandbox and pulled. codex-main has 0 of 1 in use.
11:41:10  grapple   node_j8f4hv  run.checked         workcell verify after the run stopped passed. Audit log intact.
11:41:10  grapple   -            goal.completed      Root node completed.
11:41:11  grapple   -            signal.sent         Goal completed notice to +1 555 0142.

Hidden: 44 tool.called and 7 usage.reported events. Show them with --all.
```

FR-CLI-2 asks for a list of runs with state and reported usage. `--runs` gives it, newest first.

```text
$ grapple status --runs
Runs started in the last 24 hours.

RUN         GOAL         NODE         STATE   STARTED  ENDED  AUDIT LOG
run_k7s3d5  goal_w2z5ra  node_j8f4hv  exited  11:20    11:41  intact
run_d5h8p6  goal_q4m8tz  node_h2c9wd  exited  10:48    11:02  intact
run_h6k2r9  goal_q4m8tz  node_v5bn6e  exited  10:21    10:48  intact
run_g3w6y1  goal_q4m8tz  node_v5bn6e  exited  10:05    10:07  intact
run_c8d2m4  goal_q4m8tz  node_h2c9wd  exited  09:52    10:05  intact
run_f9n5t8  goal_q4m8tz  node_p7xk3r  exited  09:36    09:52  intact
run_e4j7q2  goal_q4m8tz  node_p7xk3r  exited  09:32    09:33  intact
run_a1f3k9  goal_q4m8tz  node_h2c9wd  exited  09:14    09:31  intact

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
run_k7s3d5        7      44          655,000    11,800      not reported
run_d5h8p6        9      47          790,000    19,400      $1.41
run_h6k2r9        3      13          183,000    3,700       $0.37
run_g3w6y1        3      9           118,000    2,400       $0.24
run_c8d2m4        7      38          640,000    14,800      $1.04
run_f9n5t8        7      53          716,000    12,600      not reported
run_e4j7q2        2      8           96,000     1,600       not reported
run_a1f3k9        11     58          980,000    24,100      $1.67
```
