# 02. Run notices

- Flows: F2 Single run, F8 Usage limit
- Requirements: FR-RN-6, FR-AC-2, FR-GC-4, FR-GC-5, FR-OB-2
- Data: goal 1 (`goal_q4m8tz`) and goal 3 (`goal_r8y4nc`) from the [canned data](../README.md#canned-data)

Signal sends one start notice per goal, then a notice when the goal ends or fails, when a node is interrupted or fails, and when an account hits a usage limit (conflict C1 in the [README](README.md#conflicts-found)). Only the start notice takes a reply. Every later notice for the goal quotes it, so tapping the quote jumps back to the stop code.

## 1. Goal 1 starts

At 09:14 the person runs `grapple run --agent claude --repo ~/src/payments "Add retry logic to the payments client"`. Grapple records the code, starts `run_a1f3k9`, and sends this notice once `workcell verify` passes and the prompt goes to the run.

```text
Grapple bot, 09:14
Goal started
Goal: goal_q4m8tz
"Add retry logic to the payments
client"
Repo: payments
Root node: node_h2c9wd (claude)
Account: claude-main
Deadline: 17:14
Budget: 120 turns, 8,000,000 tokens,
600 tool calls

To stop the whole goal, quote-reply:
stop KTR4MW
```

Grapple sends nothing for the 09:31 wait, the 09:32 child start, or the resumes at 09:52 and 10:48. The two gates have their own messages, in [03-low-risk-gate.md](03-low-risk-gate.md) and [04-high-risk-gate.md](04-high-risk-gate.md).

## 2. Goal 1 ends

```text
Grapple bot, 11:02, quote-replying to Grapple bot 09:14
Goal completed
Goal: goal_q4m8tz
"Add retry logic to the payments
client"
Nodes: 3 completed
Started: 09:14
Ended: 11:02

Usage, as the harnesses reported it:
42 turns, 226 tool calls
3,523,000 tokens in
78,600 tokens out
Cost: $4.73 for the nodes that
reported one. node_p7xk3r reported
no cost.

The goal ended, so its stop code no
longer works. To import the work,
run on the Mac:
grapple import goal_q4m8tz

agent wrote:
"Added retries with backoff and
jitter to the payments client for
timeouts and 5xx responses. Fixed
both review findings and added
tests. The retry tests pass against
the PayLink sandbox."
```

The agent block is `node_h2c9wd`'s result summary, 186 characters, so it has no `[cut]`. Grapple's usage lines come from its own records, so an agent can't change them.

## 3. Goal 3 starts

```text
Grapple bot, 13:02
Goal started
Goal: goal_r8y4nc
"Rename the ledger enum values to
past tense"
Repo: ledger-schema
Root node: node_b6q2zs (claude)
Account: claude-main
Deadline: 21:02
Budget: 120 turns, 8,000,000 tokens,
600 tool calls

To stop the whole goal, quote-reply:
stop ZP3NVC
```

The deadline is the default, 8 hours after the start.

## 4. Goal 3 hits a usage limit

At 13:40 `claude-main` reports a usage limit that resets at 14:05 (FR-AC-2).

```text
Grapple bot, 13:40, quote-replying to Grapple bot 13:02
Usage limit, node waiting
Goal: goal_r8y4nc
"Rename the ledger enum values to
past tense"
Node: node_b6q2zs (claude)
Account: claude-main
Resets: 14:05, as reported

Grapple stopped run_j2k7v4 and holds
every new turn on claude-main until
14:05. node_b6q2zs waits, then
resumes on its own.

To stop the goal, quote-reply to the
start notice quoted above.
```

At 14:05 the hold lifts and `node_b6q2zs` resumes in `run_m3t8w2`. Grapple sends nothing, since the 13:40 notice already said it would resume then.

## 5. Goal 3 is interrupted

The Mac restarts at 14:22 while `run_m3t8w2` runs. The daemon is back at 14:26 and finds `node_b6q2zs` `interrupted`. This is the failure notice for a run that ended without a turn end.

```text
Grapple bot, 14:26, quote-replying to Grapple bot 13:02
Node interrupted
Goal: goal_r8y4nc
"Rename the ledger enum values to
past tense"
Node: node_b6q2zs (claude)
Run: run_m3t8w2

The Mac restarted at 14:22 while
run_m3t8w2 ran, so the run ended
without a turn end. Grapple doesn't
retry a node on its own.

On the Mac, retry it or kill it:
grapple retry node_b6q2zs
grapple kill node_b6q2zs

To stop the goal, quote-reply to the
start notice quoted above.
```

At 14:30 the person runs `grapple retry node_b6q2zs` at the Mac, which starts `run_p4x6z9`. Grapple sends nothing, since the person started it. At 14:51 the node completes and Grapple sends an end notice of the same form as goal 1's. The canned data has no usage for goal 3, so that notice isn't shown here.

## 6. Variant: goal 3 fails

In this variant, `node_b6q2zs` reports failure at 14:51 instead of completing. It is the root, so the goal fails.

```text
Grapple bot, 14:51, quote-replying to Grapple bot 13:02
Goal failed
Goal: goal_r8y4nc
"Rename the ledger enum values to
past tense"
Root node: node_b6q2zs (claude)
Run: run_p4x6z9
Started: 13:02
Ended: 14:51

node_b6q2zs failed, so the goal
failed. Its stop code no longer
works. To read the node's log, run
on the Mac:
grapple logs node_b6q2zs

agent wrote:
"Stopping. Renaming the enum values
breaks the migration check in
ledger-schema, and fixing it needs a
decision on how to map the old
values. My notes are in
MIGRATION.md."
```

A failed goal's notice carries the same usage lines as goal 1's end notice. The canned data has no usage for goal 3, so this variant leaves them out rather than invent numbers.
