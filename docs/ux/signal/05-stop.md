# 05. Stop

- Flow: F7 Stop and kill
- Requirements: FR-RN-6, FR-GC-3, FR-GC-4, FR-GR-5, FR-LC-2
- Data: goal 4 (`goal_t3v7hb`), code `WN3JRA`, and goal 1's code `KTR4MW` for the late stop

A stop is a quote-reply to a goal's start notice. It kills the goal's root, and Grapple stops every descendant that hasn't ended (FR-GR-5), so the whole goal stops.

## 1. Goal 4 starts

```text
Grapple bot, 15:10
Goal started
Goal: goal_t3v7hb
"Split the webhook verifier into its
own package"
Repo: payments
Root node: node_s4m1qf (claude)
Account: claude-main
Deadline: 23:10
Budget: 120 turns, 8,000,000 tokens,
600 tool calls

To stop the whole goal, quote-reply:
stop WN3JRA
```

At 15:24 the person runs `grapple kill node_y7d3ka` at the Mac, which kills `node_y7d3ka` and `node_x2r9pb`. Signal sends nothing, since the person acted at the host and the goal is still live. `node_s4m1qf` keeps running.

## 2. The stop

```text
You, 15:40, quote-replying to Grapple bot 15:10
stop WN3JRA
```

```text
Grapple bot, 15:40, quote-replying to You 15:40
Goal stopped
Goal: goal_t3v7hb
"Split the webhook verifier into its
own package"
Started: 15:10
Ended: 15:40, killed

Grapple killed node_s4m1qf and its
run, run_n2c5j8. node_y7d3ka and
node_x2r9pb were already killed from
the Mac at 15:24. Every sandbox in
the goal has stopped.

Usage and logs are on the Mac.
```

- Grapple sends the answer once every sandbox in the goal has stopped, so "Goal stopped" means stopped, not stopping.
- The answer is also the goal's end notice, and Grapple sends no second message. It leaves out the usage lines to keep the confirmation short.

## 3. The same stop sent twice

The person isn't sure the first stop went through and sends it again.

```text
You, 15:42, quote-replying to Grapple bot 15:10
stop WN3JRA
```

```text
Grapple bot, 15:42, quote-replying to You 15:42
Not accepted. Nothing changed.
That code was used at 15:40, and a
code works once. goal_t3v7hb is
already stopped.
```

## 4. A stop after the goal ended

Goal 1 completed at 11:02. At 11:05 the person, reading back through the chat, quote-replies to its start notice.

```text
You, 11:05, quote-replying to Grapple bot 09:14
stop KTR4MW
```

```text
Grapple bot, 11:05, quote-replying to You 11:05
Not accepted. Nothing changed.
goal_q4m8tz completed at 11:02, so
there is nothing to stop.
```

`KTR4MW` was never spent, but its goal ended, so the reply fails check 9 in the [README](README.md#how-grapple-checks-a-reply). The 11:02 end notice already said the stop code no longer works.
