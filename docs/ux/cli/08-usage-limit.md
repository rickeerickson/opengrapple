# 08. A usage limit, a hold, and a resume after the reset

- Flow: F8 Usage limit
- Requirements: FR-AC-1, FR-AC-2, FR-GR-13, FR-RN-6, FR-OB-2, ADR-022
- Phone side: [../signal/02-run-notices.md](../signal/02-run-notices.md)

Goal 3, `goal_r8y4nc`, starts at 13:02 on `ledger-schema` with one Claude node, `node_b6q2zs`, in `run_j2k7v4`. At 13:40 `claude-main` reports a usage limit that resets at 14:05. Grapple stops the run, holds the account, and moves the node to `waiting`. At 14:05 the hold lifts, and the node resumes from a handoff with a digest, since Grapple made the wait and the node wrote no checkpoint.

## 1. After the limit, 13:41

```text
$ grapple status goal_r8y4nc
goal_r8y4nc  waiting  "Rename the ledger enum values to past tense"
Repo ledger-schema from main. Started 13:02. Deadline 21:02.

NODE          STATE    HARNESS  ACCOUNT      RUN  SINCE  DETAIL
node_b6q2zs   waiting  claude   claude-main  -    13:40  root, waiting on the claude-main hold until 14:05

USAGE (reported)  TURNS  TOOL CALLS  TOKENS IN  TOKENS OUT  COST
node_b6q2zs       14     88          1,180,000  27,400      $2.02
goal total        14     88          1,180,000  27,400      $2.02

Budget (reported)  14 of 120 turns, 1,207,400 of 8,000,000 tokens, 88 of 600 tool calls
Accounts           claude-main on hold until 14:05, usage limit reported at 13:40
```

```text
$ grapple accounts
ACCOUNT      HARNESS  CREDENTIAL  RUNS AT ONCE  IN USE  HOLD
claude-main  claude   API key     2             0       until 14:05, usage limit reported at 13:40 by run_j2k7v4
codex-main   codex    API key     1             0       none

No run starts on a held account until the hold lifts. Waiting on the claude-main hold: node_b6q2zs.
```

```text
$ grapple accounts --json
{
  "accounts": [
    {
      "name": "claude-main",
      "harness": "claude",
      "credential": {"kind": "api-key", "binding": "workcell-secret"},
      "concurrency_cap": 2,
      "in_use": 0,
      "hold": {
        "reason": "usage-limit",
        "source": "harness-reported",
        "reported_at": "2026-12-21T13:40:02-08:00",
        "until": "2026-12-21T14:05:00-08:00",
        "reported_by_run": "run_j2k7v4"
      },
      "waiting_nodes": ["node_b6q2zs"]
    },
    {
      "name": "codex-main",
      "harness": "codex",
      "credential": {"kind": "api-key", "binding": "workcell-secret"},
      "concurrency_cap": 1,
      "in_use": 0,
      "hold": null,
      "waiting_nodes": []
    }
  ]
}
```

The reset time is what the harness reported. If a harness reports a limit with no reset time, `HOLD` shows the backoff Grapple chose instead, e.g. `until 13:55, backoff (no reset time reported)`.

```text
$ grapple logs node_b6q2zs --since 13:39
TIME      SOURCE    NODE         EVENT               DETAIL
13:40:02  reported  node_b6q2zs  account.limit       claude-main reported a usage limit. It resets at 14:05, as reported.
13:40:02  grapple   -            account.held        claude-main on hold until 14:05. No run starts on it until then.
13:40:02  grapple   node_b6q2zs  node.waiting        On the claude-main hold until 14:05. Grapple made this wait, so there is no checkpoint. The resume gets a digest of run_j2k7v4.
13:40:02  grapple   node_b6q2zs  run.stopping        run_j2k7v4. Stop request sent on stdin.
13:40:09  grapple   node_b6q2zs  run.exited          run_j2k7v4, exit status 0 after the stop request. Bundle and transcript pulled. claude-main has 0 of 2 in use.
13:40:10  grapple   node_b6q2zs  run.checked         workcell verify after the run stopped passed. Audit log intact.
13:40:11  grapple   node_b6q2zs  signal.sent         Usage-limit notice to +1 555 0142.

Hidden: 1 tool.called and 1 usage.reported events. Show them with --all.
```

A waiting node holds no account slot (FR-AC-1), so `IN USE` is 0 while the hold lasts.

## 2. The hold lifts, 14:06

```text
$ grapple logs node_b6q2zs --since 14:05 --until 14:06
TIME      SOURCE    NODE         EVENT               DETAIL
14:05:00  grapple   -            account.released    claude-main hold lifted at the reported reset time.
14:05:00  grapple   node_b6q2zs  node.pending        Every blocker resolved. Resume queued as run_m3t8w2.
14:05:01  grapple   node_b6q2zs  resume.planned      Handoff with a digest, because Grapple made the wait and the node wrote no checkpoint. The handoff holds the task, scope v1, the digest, and the work in run_j2k7v4's bundle, with a note that the earlier session may have changed the work.
                                                     digest, last message, agent wrote:
                                                     "Renamed 31 of 46 enum values in proto/ledger/v1/status.proto and updated the generated Go code. Next: the remaining values in refund.proto and the JSON fixtures."
                                                     digest, files changed: 6, as run_j2k7v4's tool calls reported them. See --json.
14:05:03  grapple   node_b6q2zs  run.launching       run_m3t8w2. Clone of ledger-schema with node_b6q2zs's bundle from run_j2k7v4. Scope v1.
14:05:04  grapple   node_b6q2zs  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.anthropic.com:443, one secret binding (anthropic), the run's own policy file.
14:05:05  grapple   node_b6q2zs  run.started         Session running. Account claude-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
14:05:05  grapple   node_b6q2zs  node.running        run_m3t8w2 on mac. claude-main has 1 of 2 in use.
14:05:06  grapple   node_b6q2zs  run.checked         workcell verify passed on the live session. Audit log intact.
14:05:06  grapple   node_b6q2zs  run.prompt_sent     Handoff prompt sent on stdin.
14:05:07  reported  node_b6q2zs  harness.init        claude 2.1.318. Its tool list matches the run's list. WebFetch and WebSearch are excluded.

Hidden: 4 tool.called and 1 usage.reported events. Show them with --all.
```

Signal sends nothing at 14:05, since the 13:40 notice said when the node would resume. [09-restart-and-retry.md](09-restart-and-retry.md) picks up at 14:22, when the Mac restarts during `run_m3t8w2`.
