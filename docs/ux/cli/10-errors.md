# 10. Errors, refusals, and rejected decisions

- Flow: F10 Errors
- Requirements: FR-RN-3, FR-RN-5, FR-GC-3, FR-GC-4, FR-GC-5, FR-GC-6, FR-GT-6, FR-CLI-3, FR-CLI-7, SR-1, SR-9, NFR-1, ADR-009, ADR-021, ADR-022, ADR-023
- Phone side: [../signal/06-rejected-replies.md](../signal/06-rejected-replies.md)

Each section is one refusal. Usage errors exit with status 2, and every other refusal exits with status 1 (FR-CLI-7). Errors go to stderr with a `grapple:` prefix, and the context lines before them go to stdout.

Most cases happen on Monday 2026-12-21 after goal 4 ends, on goals added for this file. [README.md](README.md#data-added-in-these-transcripts) lists their IDs.

## 1. Usage errors

```text
$ grapple run --agnet claude --repo payments "Tidy the payments client error types"
grapple: unknown flag --agnet for grapple run. Did you mean --agent?
Usage: grapple run --agent <harness> --repo <path or name> [--branch <branch or ref>] [--scope <file>] [--deadline <time>] "<task>"
Run grapple help run for details.
```

```text
$ grapple run --agent gemini --repo payments "Tidy the payments client error types"
grapple: unknown harness "gemini". Harnesses with an account here: claude, codex.
```

```text
$ grapple run --agent claude --repo payments
grapple: grapple run needs a task, in quotes, after the flags.
Usage: grapple run --agent <harness> --repo <path or name> [--branch <branch or ref>] [--scope <file>] [--deadline <time>] "<task>"
Run grapple help run for details.
```

```text
$ grapple logs node_k2w8rx
grapple: no node matches node_k2w8rx.
```

```text
$ grapple approve gate_m6
grapple: gate_m6 is too short. Give at least 4 characters after the underscore, e.g. gate_m6t2.
```

```text
$ grapple approve gate_m6t2xh --path client/
grapple: --path narrows a repo grant, and gate_m6t2xh asks for egress. For this gate, narrow with --node-only or --for.
```

Each exits with status 2. An unknown ID, or a flag that doesn't fit the gate, is a usage error even though the CLI asks the daemon to find out.

## 2. The daemon isn't running

```text
$ grapple status
grapple: can't reach the daemon. Nothing answers on /Library/Grapple/run/grapple.sock.
The daemon is the launchd job org.opengrapple.serve, run as _grapple. To start it:
  sudo launchctl kickstart system/org.opengrapple.serve
```

Exit status 1. While the daemon is down, nothing launches, no decision lands, and no Signal reply is read (NFR-1). When it starts, it recovers first, as [09-restart-and-retry.md](09-restart-and-retry.md) shows, and a gate whose expiry passed resolves as denied.

## 3. workcell explain finds a live workspace, 16:02

```text
$ grapple run --agent claude --repo payments "Tidy the payments client error types"
Goal       goal_c7f2ha  "Tidy the payments client error types"
Root node  node_d4k8sm  claude on claude-main
Run        run_t6b3zq
Repo       payments, Grapple's copy of ~/src/payments, from main
           Sent main from ~/src/payments as a git bundle.
Branch     grapple/c7f2ha/node_d4k8sm, a new branch in the run's own clone
Scope      v1, the default scope
             clone of payments, read-write
             egress api.anthropic.com:443, claude's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, claude-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   00:02 tomorrow

16:02:06  workcell explain   refused      the planned settings don't match the run's scope

  CHECK      PLANNED                                                    RUN'S SCOPE                RESULT
  workspace  live mount of /Library/Grapple/runs/run_t6b3zq/clone       a copy                     mismatch
  caches     grapple-tools, read-only                                   grapple-tools, read-only   ok
  egress     api.anthropic.com:443                                      api.anthropic.com:443      ok
  secrets    anthropic                                                  anthropic                  ok
  policy     the run's own config.toml                                  the run's own config.toml  ok

grapple: Grapple refused the run. Nothing started, and no prompt was sent.
goal_c7f2ha ended as failed. Grapple passes no mount flag and the policy files match,
so check the Workcell build at /Library/Grapple/bin/workcell.
The log keeps the full explain output: grapple logs run_t6b3zq
```

Exit status 1. Signal sends nothing, since the goal never started and the person saw the refusal at the Mac.

## 4. workcell explain finds a host outside the scope, 16:06

Someone merged a `workcell.toml` into `ledger-schema`'s `main` since goal 3 ran. It adds a host.

```text
$ grapple run --agent claude --repo ledger-schema "Add a deprecation note to the old refund enum"
Goal       goal_e5n9xd  "Add a deprecation note to the old refund enum"
Root node  node_f8r2wa  claude on claude-main
Run        run_w3h7cv
Repo       ledger-schema, Grapple's copy of ~/src/ledger-schema, from main
           Sent main from ~/src/ledger-schema as a git bundle.
Branch     grapple/e5n9xd/node_f8r2wa, a new branch in the run's own clone
Scope      v1, the default scope
             clone of ledger-schema, read-write
             egress api.anthropic.com:443, claude's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, claude-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   00:06 tomorrow

16:06:04  workcell explain   refused      the planned settings don't match the run's scope

  CHECK      PLANNED                                                    RUN'S SCOPE                RESULT
  workspace  a copy                                                     a copy                     ok
  caches     grapple-tools, read-only                                   grapple-tools, read-only   ok
  egress     api.anthropic.com:443, api.github.com:443                  api.anthropic.com:443      mismatch, api.github.com:443 is outside the scope
  secrets    anthropic                                                  anthropic                  ok
  policy     the run's own config.toml, and workcell.toml in the clone  the run's own config.toml  mismatch, a policy file other than the run's

grapple: Grapple refused the run. Nothing started, and no prompt was sent.
goal_e5n9xd ended as failed. The clone's workcell.toml came from main in ~/src/ledger-schema.
Remove it there, or start from a branch without it.
The log keeps the full explain output: grapple logs run_w3h7cv
```

Exit status 1. The log records the check (FR-RN-5).

```text
$ grapple logs goal_e5n9xd
TIME      SOURCE    NODE         EVENT               DETAIL
16:06:02  grapple   -            goal.created        By you (uid 501) at the CLI. Repo ledger-schema from main. Deadline 00:06 tomorrow.
16:06:02  grapple   node_f8r2wa  node.created        Root node. claude on claude-main. Scope v1, the default scope.
16:06:02  grapple   node_f8r2wa  node.pending        Queued to start. claude-main has 0 of 2 in use.
16:06:03  grapple   node_f8r2wa  run.launching       run_w3h7cv. Clone of ledger-schema at main, new branch grapple/e5n9xd/node_f8r2wa.
16:06:04  grapple   node_f8r2wa  run.checked         workcell explain refused. Planned egress adds api.github.com:443, outside the run's scope. Planned policy adds workcell.toml in the clone, a policy file other than the run's.
16:06:04  grapple   node_f8r2wa  run.refused         Nothing started. No prompt sent.
16:06:04  grapple   node_f8r2wa  node.failed         Launch refused by the explain check.
16:06:04  grapple   -            goal.failed         Root node failed.
```

## 5. workcell verify fails, so the prompt isn't sent, 16:10

```text
$ grapple run --agent claude --repo payments "Add structured logging to the refund handler"
Goal       goal_g6p4ty  "Add structured logging to the refund handler"
Root node  node_k9v3eb  claude on claude-main
Run        run_x5m2nf
Repo       payments, Grapple's copy of ~/src/payments, from main
           Sent main from ~/src/payments as a git bundle.
Branch     grapple/g6p4ty/node_k9v3eb, a new branch in the run's own clone
Scope      v1, the default scope
             clone of payments, read-write
             egress api.anthropic.com:443, claude's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, claude-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   00:10 tomorrow

16:10:05  workcell explain   passed       planned settings match the run's scope
16:10:06  workcell run       running      session started
16:10:07  workcell verify    failed       the live session's audit log isn't intact
          prompt             not sent     held until verify passes, and it didn't
16:10:08  workcell stop      stopped      the session ended before the harness started

grapple: Grapple refused the run. goal_g6p4ty ended as failed. The agent never got the task.
The log keeps workcell verify's output: grapple logs run_x5m2nf
```

Exit status 1. The launch wrapper waits for the prompt before it starts Claude Code (ADR-021), so no harness ran.

## 6. Extra egress without Touch ID, 16:20

The person is logged in to the Mac over SSH from another computer. Launch scope beyond the default scope is a high-risk grant, and it counts only with a Touch ID signature (FR-RN-3, SR-1).

```text
$ cat paylink-scope.toml
[[egress]]
host = "sandbox.paylink.test"
port = 443

$ grapple run --agent claude --repo payments --scope paylink-scope.toml "Run the retry tests against the PayLink sandbox API"
This launch needs scope beyond the default scope:
  egress sandbox.paylink.test:443   high risk, egress beyond the default scope
A launch like this counts only with a Touch ID signature from this Mac.

grapple: Touch ID isn't available in this session. You're logged in over SSH, and macOS shows Touch ID only at the Mac.
Nothing started. Run it at the Mac, or drop the extra scope.
```

Exit status 1. The daemon checks the signature, not the CLI, so any process that calls the API without one gets the same refusal (TM-15). `--json` shows the API's answer.

```text
$ grapple run --json --agent claude --repo payments --scope paylink-scope.toml "Run the retry tests against the PayLink sandbox API"
{"error":{"code":"signature_required","message":"Launch scope beyond the default scope needs a Touch ID signature.","beyond_default":[{"egress":{"host":"sandbox.paylink.test","port":443},"risk":"high","risk_reasons":["egress beyond the default scope"]}]}}
```

Exit status 1. No goal exists, since the daemon refused the request before it created one. The log records the refusal with no goal.

## 7. A cancelled Touch ID prompt, 16:43

Goal `goal_h3x8ke`, "Load-test the retry backoff against the PayLink sandbox", started at 16:38. Its root, `node_m5t9qc`, requested two gates and waits on both. `gate_s8w3fn` asks for `repo.read` on `ledger-schema` at 16:40, and `gate_t2k6pb` asks for egress to `sandbox.paylink.test:443` at 16:41.

```text
$ grapple approve gate_t2k6pb
You are approving a high-risk grant.

Grant          egress sandbox.paylink.test:443
Goes to        node_m5t9qc and its future children, until node_m5t9qc ends
Why high risk  egress beyond the default scope. The node could send workspace data to this host.
Host trust     declared trusted by you on 2026-12-20
Node           node_m5t9qc, claude on claude-main, waiting since 16:41
Goal           goal_h3x8ke  "Load-test the retry backoff against the PayLink sandbox"
Scope          v1 becomes v2

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to approve gate_t2k6pb: egress sandbox.paylink.test:443 for node_m5t9qc and its future children." You click Cancel.]
grapple: Touch ID was cancelled. No decision was sent, and gate_t2k6pb is still pending until 17:41.
```

Exit status 1. The daemon never saw the attempt, so the log has no event for it.

## 8. A stale decision

At 16:44 the person tries again. While the Touch ID dialog is open, they approve `gate_s8w3fn` from the phone, which moves `node_m5t9qc` from scope v1 to v2. The signature covers v1, so the daemon refuses it (ADR-022).

```text
$ grapple approve gate_t2k6pb
You are approving a high-risk grant.

Grant          egress sandbox.paylink.test:443
Goes to        node_m5t9qc and its future children, until node_m5t9qc ends
Why high risk  egress beyond the default scope. The node could send workspace data to this host.
Host trust     declared trusted by you on 2026-12-20
Node           node_m5t9qc, claude on claude-main, waiting since 16:41
Goal           goal_h3x8ke  "Load-test the retry backoff against the PayLink sandbox"
Scope          v1 becomes v2

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to approve gate_t2k6pb: egress sandbox.paylink.test:443 for node_m5t9qc and its future children." You touch the sensor.]
grapple: the decision is stale. node_m5t9qc's scope moved from v1 to v2 at 16:44, when gate_s8w3fn was approved over Signal.
Grapple recorded your decision as stale, applied nothing, and asked again against v2.
Read the gate again and decide: grapple approve gate_t2k6pb
```

Exit status 1. The CLI doesn't retry on its own, so the person reads the new version before signing again.

```text
$ grapple approve gate_t2k6pb
You are approving a high-risk grant.

Grant          egress sandbox.paylink.test:443
Goes to        node_m5t9qc and its future children, until node_m5t9qc ends
Why high risk  egress beyond the default scope. The node could send workspace data to this host.
Host trust     declared trusted by you on 2026-12-20
Node           node_m5t9qc, claude on claude-main, waiting since 16:41
Goal           goal_h3x8ke  "Load-test the retry backoff against the PayLink sandbox"
Scope          v2 becomes v3. v2 added repo.read on ledger-schema at 16:44.

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to approve gate_t2k6pb: egress sandbox.paylink.test:443 for node_m5t9qc and its future children." You touch the sensor.]
Approved gate_t2k6pb at 16:45. Signed with your Touch ID key.
node_m5t9qc is at scope v3. Resume queued as run_z7k2gw, with egress to sandbox.paylink.test:443.
Signal: sent "Gate approved at the Mac" to +1 555 0142. The gate's deny code no longer works.
Follow it: grapple logs -f node_m5t9qc
```

```text
$ grapple logs node_m5t9qc --type gate,scope --since 16:40 --until 16:46
TIME      SOURCE    NODE         EVENT               DETAIL
16:40:22  grapple   node_m5t9qc  gate.requested      gate_s8w3fn. repo.read on ledger-schema. Low risk. Against scope v1. Expires 17:40.
                                                     reason, agent wrote:
                                                     "The load test needs the ledger status values to count final and retryable responses apart."
16:41:05  grapple   node_m5t9qc  gate.requested      gate_t2k6pb. Egress sandbox.paylink.test:443. High risk, egress beyond the default scope. Against scope v1. Expires 17:41.
                                                     reason, agent wrote:
                                                     "The load test sends bursts to the PayLink sandbox to trigger 429 responses and measure the backoff."
16:44:20  grapple   node_m5t9qc  gate.decided        gate_s8w3fn approved over Signal. Scope v1 still current.
16:44:20  grapple   node_m5t9qc  scope.changed       v1 becomes v2. Adds repo.read on ledger-schema, for node_m5t9qc and its future children.
16:44:31  grapple   node_m5t9qc  gate.stale          gate_t2k6pb approval by you (uid 501) at the CLI was signed against v1. The node is at v2. Nothing applied. Asked again against v2.
16:45:02  grapple   node_m5t9qc  gate.decided        gate_t2k6pb approved by you (uid 501) at the CLI. Touch ID signature verified. Scope v2 still current.
16:45:02  grapple   node_m5t9qc  scope.changed       v2 becomes v3. Adds egress sandbox.paylink.test:443, for node_m5t9qc and its future children.
```

## 9. A package registry, refused even with Touch ID, 16:24

A package registry is an untrusted source (ADR-009). Until untrusted sources can be granted at all, Grapple refuses one at launch and on request, and doesn't ask for Touch ID, since a signature can't change the answer (SR-9).

```text
$ cat upgrade-scope.toml
[[egress]]
host = "proxy.golang.org"
port = 443

$ grapple run --agent claude --repo payments --scope upgrade-scope.toml "Upgrade the HTTP client library in payments"
This launch needs scope beyond the default scope:
  egress proxy.golang.org:443   untrusted source, a package registry on Grapple's registry list

grapple: this release grants no untrusted source, with or without Touch ID.
Package registries, web content, and MCP servers Grapple doesn't run stay out of every run. Nothing started, and Touch ID wasn't asked.
```

Exit status 1. At 16:25 the person starts the same task without the scope file. It starts as `goal_k4c9rv`, root `node_n6w3fa`, in `run_b8e5sk`, with the default scope. At 16:27 the node asks for the registry anyway, and Grapple denies the request as it records it. At 16:28 the node asks to read `ledger-schema` and waits.

```text
$ grapple gates --all --since 16:25
GATE         RISK       GRANT                        NODE         STATE    REQUESTED  RESOLVED  BY
gate_r7h4mc  low        repo.read on ledger-schema   node_n6w3fa  pending  16:28      -         -
gate_p5d2yq  untrusted  egress proxy.golang.org:443  node_n6w3fa  denied   16:27      16:27     Grapple, untrusted source

1 pending gate. Details: grapple gates gate_r7h4mc
```

```text
$ grapple approve gate_p5d2yq
grapple: gate_p5d2yq is already resolved. Grapple denied it at 16:27, since egress proxy.golang.org:443 adds an untrusted source, a package registry.
This release grants no untrusted source, with or without Touch ID. Touch ID wasn't asked.
```

Exit status 1.

## 10. A command on something already ended

At 09:40 the person tries to approve the gate they approved from the phone at 09:36. A decision applies only while its gate is pending, and only once (FR-GC-3).

```text
$ grapple approve gate_k3r8vb
grapple: gate_k3r8vb is already resolved. It was approved over Signal at 09:36 by +1 555 0142, device 1.
node_p7xk3r resumed with the grant in run_f9n5t8. Touch ID wasn't asked.
```

Exit status 1. At 09:41 they try to kill the run `node_p7xk3r` waited out of. A kill by run applies only while the run is live.

```text
$ grapple kill run_e4j7q2
grapple: run_e4j7q2 exited at 09:33, so there's nothing to stop. Its node, node_p7xk3r, is running in run_f9n5t8.
To stop the node, run grapple kill node_p7xk3r.
```

Exit status 1.

## 11. An expired gate, 17:35

`gate_r7h4mc` from section 9 got no decision. It expired at 17:28 and resolved as denied (FR-GT-6), and `node_n6w3fa` resumed in `run_v2g7ma` without the grant.

```text
$ grapple approve gate_r7h4mc
grapple: gate_r7h4mc expired at 17:28 and resolved as denied. node_n6w3fa resumed without the grant in run_v2g7ma.
If it still needs the grant, it asks again with a new gate. Touch ID wasn't asked.
```

Exit status 1.

```text
$ grapple logs node_n6w3fa --type gate,resume --since 17:28 --until 17:29
TIME      SOURCE    NODE         EVENT               DETAIL
17:28:31  grapple   node_n6w3fa  gate.expired        gate_r7h4mc had no decision after 60 minutes. Resolved as denied.
17:28:32  grapple   node_n6w3fa  resume.planned      Native resume of the session from run_b8e5sk. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_b8e5sk wrote a bundle. gate_r7h4mc's expiry goes in as a new message.
```

`goal_k4c9rv` completes at 17:52 without the upgrade. Its result says it needs the module proxy, which is a task that doesn't run under Grapple yet (SR-9).

## 12. Import refused for an unverified run, 17:30

Goal `goal_n5r3cw`, "Remove the deprecated refund endpoint", ran `node_q6f9tk` in `run_s9c4ne` from 17:02. Its node completed at 17:21, and the wrapper wrote the bundle. Then the `workcell run` supervisor died from SIGKILL, which Grapple didn't send, and the audit log failed `workcell verify` after the run stopped (ADR-021).

```text
$ grapple import goal_n5r3cw
Importing goal_n5r3cw into payments, Grapple's copy of ~/src/payments.

grapple: node_q6f9tk's latest bundle comes from run_s9c4ne, whose audit log failed workcell verify after the run stopped, at 17:21.
Grapple holds an unverified run's work until you look at it.
  See what happened:            grapple logs run_s9c4ne
  Then, to import it anyway:    grapple import run_s9c4ne --unverified
Nothing imported.
```

Exit status 1.

```text
$ grapple logs run_s9c4ne --type run,node
TIME      SOURCE    NODE         EVENT               DETAIL
17:02:05  grapple   node_q6f9tk  run.launching       run_s9c4ne. Clone of payments at main, new branch grapple/n5r3cw/node_q6f9tk.
17:02:06  grapple   node_q6f9tk  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.anthropic.com:443, one secret binding (anthropic), the run's own policy file.
17:02:07  grapple   node_q6f9tk  run.started         Session running. Account claude-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
17:02:07  grapple   node_q6f9tk  node.running        run_s9c4ne on mac. claude-main has 2 of 2 in use.
17:02:08  grapple   node_q6f9tk  run.checked         workcell verify passed on the live session. Audit log intact.
17:02:08  grapple   node_q6f9tk  run.prompt_sent     Task prompt sent on stdin.
17:21:12  grapple   node_q6f9tk  node.result         Result reported through report_result. Trust label: trusted.
                                                     agent wrote:
                                                     "Removed POST /v1/refunds/legacy, its handler, and its tests. Dropped the endpoint from scripts/gen-api.sh and regenerated the API client. No caller in this repo used it."
17:21:13  grapple   node_q6f9tk  node.completed      Result reported and turn ended.
17:21:33  grapple   node_q6f9tk  run.exited          run_s9c4ne. The wrapper wrote the bundle and exited, then the workcell run supervisor died from SIGKILL. Grapple didn't send it. Work tree and bundle pulled.
17:21:34  grapple   node_q6f9tk  run.checked         workcell verify after the run stopped failed. The audit log is incomplete, with no record after 17:21:31. run_s9c4ne is unverified, and its work is held from import.
```

The person reads the log, decides the work is worth a look, and imports the run on its own. The log records that they chose to.

```text
$ grapple import run_s9c4ne --unverified
Importing run_s9c4ne (node_q6f9tk, goal_n5r3cw) into payments, Grapple's copy of ~/src/payments.
Its audit log failed verify after the run stopped. You chose to import it anyway, and the log records that you did.

RUN         AUDIT LOG   OBJECTS  REF                                  COMMITS  FILES
run_s9c4ne  unverified  checked  refs/grapple/n5r3cw/runs/run_s9c4ne  3        6

These changed files run code or steer agents. Review them before you push.
  FILE                KIND          CHANGE
  scripts/gen-api.sh  build script  modified

Imported at 17:34.
```

Exit status 0.

## 13. The Signal channel off

At 16:50 the person can't find their phone and turns the channel off. Runs still start, since the host CLI is a channel of its own.

```text
$ grapple signal off
Signal channel off at 16:50.
Grapple sends nothing through Signal and drops every reply until you turn it back on. It sent no message about this.
Turning it back on needs administrator authentication: grapple signal on
```

At 17:02 the person starts goal `goal_n5r3cw` from section 12. `grapple run` says the channel is off.

```text
$ grapple run --agent claude --repo payments "Remove the deprecated refund endpoint"
Goal       goal_n5r3cw  "Remove the deprecated refund endpoint"
Root node  node_q6f9tk  claude on claude-main
Run        run_s9c4ne
Repo       payments, Grapple's copy of ~/src/payments, from main
           Sent main from ~/src/payments as a git bundle.
Branch     grapple/n5r3cw/node_q6f9tk, a new branch in the run's own clone
Scope      v1, the default scope
             clone of payments, read-write
             egress api.anthropic.com:443, claude's provider endpoint
             Grapple's MCP endpoint, over the run's stdin and stdout
             one credential, claude-main's API key, as a Workcell placeholder
Budget     120 turns, 8,000,000 tokens, 600 tool calls for the goal
           40 turns, 3,000,000 tokens, 250 tool calls per node
Deadline   01:02 tomorrow

17:02:06  workcell explain   passed       planned settings match the run's scope
17:02:07  workcell run       running      session started
17:02:08  workcell verify    passed       audit log intact
17:02:08  prompt             sent         held until verify passed
          scope as started   unconfirmed  Workcell records no launch summary
          Signal             off          no notice sent. It goes out if you turn the channel on while the goal runs.

Started. Follow it:  grapple logs -f goal_n5r3cw
Stop it:             grapple kill goal_n5r3cw. The Signal channel is off.
```

At 16:55 a stop reply arrived from the phone, which someone else had picked up. At 17:20 the person finds the phone and turns the channel on.

```text
$ grapple signal on
[Administrator dialog: "grapple is trying to turn on the Signal channel. Enter your password to allow this." You enter your password.]
Pinned key for +1 555 0142: unchanged.
Signal channel on at 17:20.
Sent "Signal channel on" to +1 555 0142: 1 pending gate, 2 live goals, 1 reply dropped while off.
Sent the start notice for goal_n5r3cw, held while the channel was off.
```

```text
$ grapple logs --type signal --since 16:50 --until 17:21
TIME      SOURCE    NODE         EVENT               DETAIL
16:50:03  grapple   -            signal.channel_off  By you (uid 501) at the CLI. Nothing sent about it.
16:55:41  grapple   -            signal.received     Message from +1 555 0142. Dropped, since the channel is off. Not read further and never applied.
17:02:09  grapple   node_q6f9tk  signal.not_sent     Goal started notice for goal_n5r3cw. The channel is off.
17:05:30  grapple   node_m5t9qc  signal.not_sent     Goal completed notice for goal_h3x8ke. The channel is off.
17:20:14  grapple   -            signal.channel_on   By you (uid 501) at the CLI, with administrator authentication. Pinned key unchanged.
17:20:15  grapple   -            signal.sent         "Signal channel on" to +1 555 0142. 1 pending gate, 2 live goals, 1 reply dropped while off.
17:20:16  grapple   node_q6f9tk  signal.sent         Goal started notice for goal_n5r3cw, held while the channel was off. Reply code stored as a hash.
```

Grapple sends a held start notice only while its goal runs, since the notice carries the goal's stop code. `goal_h3x8ke` ended while the channel was off, so its end notice never goes out. The stop at 16:55 was dropped before Grapple read which message it quoted, so it never stopped `goal_h3x8ke` (FR-GC-6).

## 14. Refused Signal replies in the log

During setup on 2026-12-20 the person sent one good reply and three that Grapple must refuse. The log shows each refusal and its reason, never the code (ADR-003).

```text
$ grapple logs --type signal.received --since "2026-12-20 18:00" --until "2026-12-20 18:10"
TIME      SOURCE    NODE         EVENT               DETAIL
18:02:11  grapple   -            signal.received     "pair" from +1 555 0142, device 1, not a quote-reply. Accepted as the pairing message while setup ran.
18:06:02  grapple   -            signal.received     Quote-reply "test" from +1 555 0142, device 1, pinned key. Code matched the setup test. Accepted.
18:07:15  grapple   -            signal.received     "test" from +1 555 0142, device 1, pinned key. Refused, not a quote-reply. Code not spent.
18:08:09  grapple   -            signal.received     Quote-reply "test" from +1 555 0142, device 1, pinned key. Refused, code already used at 18:06.
18:09:27  grapple   -            signal.received     Quote-reply "test" from +1 555 0142, device 2, pinned key. Refused, device 2 is a linked device.
```

The pairing code is the one code the Mac shows, since the person types it on the phone. Reply codes stay hashes.

## 15. An undeclared host, refused even with Touch ID, 16:31

A response from a host the person hasn't declared as trusted is an untrusted source (ADR-023). Grapple refuses egress to one as it refuses a package registry in section 9.

```text
$ cat rates-scope.toml
[[egress]]
host = "api.rates.test"
port = 443

$ grapple run --agent claude --repo payments --scope rates-scope.toml "Check the currency table against the rates API"
This launch needs scope beyond the default scope:
  egress api.rates.test:443   untrusted source, a host you haven't declared as trusted

grapple: this release grants no untrusted source, with or without Touch ID.
Nothing started, and Touch ID wasn't asked.
If you trust what api.rates.test sends back, declare it, then run this again:
  grapple hosts add api.rates.test:443
```

Exit status 1. The person knows this service, so they declare it. The declaration needs administrator authentication and grants no access.

```text
$ grapple hosts add api.rates.test:443
You are declaring api.rates.test:443 as trusted.

Nodes will treat what it sends back like text from your own repos. Anyone who
controls that host, or can write to what it serves, can steer a node that
reads it. This gives no node access. Each node still needs your Touch ID
approval to reach it.
[Administrator dialog: "grapple is trying to declare api.rates.test:443 as trusted. Enter your password to allow this." You enter your password.]
Declared api.rates.test:443 as trusted at 16:32.
```

```text
$ grapple hosts
HOST                      DECLARED
sandbox.paylink.test:443  2026-12-20 17:52
api.rates.test:443        2026-12-21 16:32
```

Exit status 0 for both. The same launch now asks for Touch ID, as any egress beyond the default scope does. A package registry can't be declared.

```text
$ grapple hosts add proxy.golang.org:443
grapple: proxy.golang.org is on Grapple's package-registry list, and a registry can't be declared as trusted. Nothing changed.
```

Exit status 1.
