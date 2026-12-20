# 03. Import a goal's work and review flagged files

- Flow: F3 Import
- Requirements: FR-EX-7, FR-EX-8, FR-CLI-8, ADR-016

Goal 1 completed at 11:02. At 11:10 the person imports its work into Grapple's copy of `payments`, then fetches it into their own checkout to review.

## 1. Import the goal

`grapple import` takes a goal, a node, or a run. For a goal, it imports each node's latest bundle into `refs/grapple/<goal>/<node>`.

```text
$ grapple import goal_q4m8tz
Importing goal_q4m8tz into payments, Grapple's copy of ~/src/payments.
Each bundle was made inside its sandbox and pulled with workcell pull.
Grapple fetches it with object checks on, and runs no git command in any
repo a node wrote.

NODE         BUNDLE FROM  AUDIT LOG  OBJECTS  REF                              COMMITS  FILES
node_h2c9wd  run_d5h8p6   intact     checked  refs/grapple/q4m8tz/node_h2c9wd  5        9
node_p7xk3r  run_f9n5t8   intact     checked  none, the node made no commits   0        0
node_v5bn6e  run_h6k2r9   intact     checked  refs/grapple/q4m8tz/node_v5bn6e  2        2

These changed files run code or steer agents. Review them before you push.
  NODE         FILE                      KIND                CHANGE
  node_h2c9wd  .github/workflows/ci.yml  CI workflow         modified
  node_h2c9wd  CLAUDE.md                 agent instructions  modified

Imported at 11:10.

To review in your checkout:
  git -C ~/src/payments fetch /Library/Grapple/repos/payments.git 'refs/grapple/q4m8tz/*:refs/grapple/q4m8tz/*'
  git -C ~/src/payments diff main refs/grapple/q4m8tz/node_h2c9wd -- .github/workflows/ci.yml CLAUDE.md
```

Exit status 0. `FILES` counts files changed by the node's own commits, from the commit its clone started at.

## 2. Review in the person's checkout

These are the person's own git commands, run as the person in their own repo. Git's progress lines are left out.

```text
$ git -C ~/src/payments fetch /Library/Grapple/repos/payments.git 'refs/grapple/q4m8tz/*:refs/grapple/q4m8tz/*'
From /Library/Grapple/repos/payments
 * [new ref]         refs/grapple/q4m8tz/node_h2c9wd -> refs/grapple/q4m8tz/node_h2c9wd
 * [new ref]         refs/grapple/q4m8tz/node_v5bn6e -> refs/grapple/q4m8tz/node_v5bn6e

$ git -C ~/src/payments diff main refs/grapple/q4m8tz/node_h2c9wd -- .github/workflows/ci.yml CLAUDE.md
diff --git a/.github/workflows/ci.yml b/.github/workflows/ci.yml
index 4b1c2d0..9e7a3f1 100644
--- a/.github/workflows/ci.yml
+++ b/.github/workflows/ci.yml
@@ -21,4 +21,6 @@ jobs:
       - name: Unit tests
         run: go test ./...
+      - name: Retry tests
+        run: go test -run 'TestRetry' -count=1 ./client/...
       - name: Lint
         run: golangci-lint run
diff --git a/CLAUDE.md b/CLAUDE.md
index 7d2e915..c04b8a2 100644
--- a/CLAUDE.md
+++ b/CLAUDE.md
@@ -14,2 +14,4 @@
 - Wrap errors with fmt.Errorf and %w.
 - Table-driven tests.
+- Retries go through client/retry.go. Retry a POST only when it carries an
+  idempotency key.
```

The person reads both changes, then merges and pushes from `~/src/payments` as usual. No sandbox holds push credentials (FR-EX-7).

## 3. The import in the log

```text
$ grapple logs goal_q4m8tz --type import
TIME      SOURCE    NODE         EVENT               DETAIL
11:10:19  grapple   -            import.started      By you (uid 501) at the CLI. Into payments.
11:10:20  grapple   node_h2c9wd  import.fetched      Bundle from run_d5h8p6 into refs/grapple/q4m8tz/node_h2c9wd. Objects checked. 5 commits, 9 files. Flagged .github/workflows/ci.yml (CI workflow) and CLAUDE.md (agent instructions).
11:10:20  grapple   node_p7xk3r  import.skipped      Bundle from run_f9n5t8 holds no commits. No ref written.
11:10:21  grapple   node_v5bn6e  import.fetched      Bundle from run_h6k2r9 into refs/grapple/q4m8tz/node_v5bn6e. Objects checked. 2 commits, 2 files. Nothing flagged.
11:10:21  grapple   -            import.completed    2 refs written, 2 files flagged.
```

## 4. Import one run

FR-CLI-8 names `grapple import <run>`. A run's bundle goes under `runs/`, so it never moves a node's ref.

```text
$ grapple import run_g3w6y1
Importing run_g3w6y1 (node_v5bn6e, goal_q4m8tz) into payments, Grapple's copy of ~/src/payments.

RUN         AUDIT LOG  OBJECTS  REF                                  COMMITS  FILES
run_g3w6y1  intact     checked  refs/grapple/q4m8tz/runs/run_g3w6y1  1        1

No changed file runs code or steers agents.

Imported at 11:12.
```

Exit status 0. Goal 2 starts at 11:20 from `refs/grapple/q4m8tz/node_h2c9wd`, as [02-single-run.md](02-single-run.md#5-goal-2-one-codex-run-from-start-to-end) shows.
