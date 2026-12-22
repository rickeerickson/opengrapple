# Signal message mockups

- Status: Draft, for the Phase 2 tests
- Updated: 2026-12-20
- Related: [UX conventions and canned data](../README.md), [plan Phase 2](../../plan.md#phase-2-ux-mockup-and-testing), [ADR-015](../../adr/015-phone-gate-channel.md), [ADR-023](../../adr/023-trust-labels-and-declared-hosts.md), [ADR-022](../../adr/022-wait-resume-durable-execution-workcell-v2.md), [threat model](../../threat-model.md), FR-RN-6, FR-GT-1, FR-GT-2, FR-GT-6, FR-GT-7, FR-GC-1, FR-GC-3 to FR-GC-6, FR-AC-2, SR-1, SR-8

Grapple's daemon sends these messages from the bot number +1 555 0100 to one approver, +1 555 0142. It accepts a decision or a command only as a quote-reply to its own message, carrying that message's code, from the approver's primary device, under the identity key pinned at setup. The host CLI keeps working when Signal doesn't, and only the host approves a high-risk grant in local mode.

## Index

| File | Flows | Shows |
| --- | --- | --- |
| [01-setup.md](01-setup.md) | F1 | Phone-side pairing, the setup test and its three refusals, the channel off and on, and a key change with re-pinning |
| [02-run-notices.md](02-run-notices.md) | F2, F8 | Start, end, interrupted, failed, and usage-limit notices for goals 1 and 3 |
| [03-low-risk-gate.md](03-low-risk-gate.md) | F5 | `gate_k3r8vb` approved, denied, expired, and asked again after a scope change |
| [04-high-risk-gate.md](04-high-risk-gate.md) | F6 | `gate_m6t2xh` shown but not approvable, the refused `approve`, the deny-only path, and the note after the host approves |
| [05-stop.md](05-stop.md) | F7 | `stop WN3JRA` for goal 4, and a stop after the goal ended |
| [06-rejected-replies.md](06-rejected-replies.md) | F10 | Each reply Grapple refuses, the replies it answers and the ones it ignores, and the agent-text injection case |

## How to read a mockup

- Each fenced block is one Signal message. Its first line is mockup metadata, e.g. `Grapple bot, 09:33` or `You, 09:36, quote-replying to Grapple bot 09:33`. Every line after it is the exact message text.
- A note between blocks says what happened at the Mac or why a message looks the way it does.
- The kind line, each field line, and each reply line are separate lines in the sent message. Grapple's sentences form short paragraphs that the phone wraps. The mockups break those paragraphs, and long values such as a goal title, by hand at about 36 characters. The wrap on a given phone depends on its screen and text size.
- Agent text is one paragraph in the sent message, since Grapple collapses its newlines. The mockups wrap it by hand the same way.
- Times are local on the Mac. The scenario runs on Monday 2026-12-21. Setup runs on Sunday 2026-12-20, and the key change on Tuesday 2026-12-22.

## Message anatomy

Every message from Grapple has the same parts, in this order. A part is left out when it has nothing to say.

```text
<kind line>
<field lines>

<what happened, and what Grapple does next>

<reply block, only on a message that takes a reply>

agent wrote:
"<agent text, one paragraph>"
```

- **Kind line.** One short phrase that says what the message is and whether it needs the person, e.g. `Low-risk gate, approve or deny`. It is the first thing a lock-screen preview shows.
- **Field lines.** One `Label: value` per line, from a fixed set. The mockups use `Grant`, `Risk`, `To`, `Until`, `Gate`, `Node`, `Goal`, `Repo`, `Root node`, `Run`, `Account`, `Deadline`, `Budget`, `Expires`, `Resets`, `Nodes`, `Started`, `Ended`, `Cost`, `Approved`, `Pending gates`, `Live goals`, `Dropped while off`, and `Dropped while paused`. Grapple renders each value from its own records, never from agent text, and never cuts one.
- **The grant line.** On a gate message, `Grant:` is always line 2, right under the kind line, so the lock-screen preview shows it and a fake grant line lower down can't come first.
- **Who gets the grant, and for how long.** Under the grant and risk lines, `To:` names the requesting node and its future children, and `Until:` says the grant lasts until that node ends (FR-GT-3), e.g. `To: node_p7xk3r and its future children` and `Until: node_p7xk3r ends`. The CLI shows the same as `Goes to` and the web client as `Gives it to` and `Ends`. Every gate message and every resolution note carries `Grant:`, `To:`, and `Until:`, so the thread shows what was granted. On a denial or expiry note, the three lines describe the grant that was refused.
- **The goal title.** The person's own text from `grapple run`, shown in double quotes under the `Goal:` line. ADR-023 treats it as trusted, so it is not in an agent block.
- **Usage.** Usage comes from the harnesses, so the end notice labels it `Usage, as the harnesses reported it:` (FR-OB-2).
- **Reply block.** Only on a message that takes a reply. It says `Quote-reply with one of:` or `To stop the whole goal, quote-reply:`, then the exact replies, one per line, each with the code.
- **The code.** It appears only inside the reply lines of the one message that accepts it. Grapple never repeats a code in a later message, an answer, or the CLI, so the person copies a code only from the message it belongs to. The event log stores only the code's hash (ADR-003).
- **Agent block.** Last in the message, after every line Grapple wrote. It starts with `agent wrote:` and holds the agent's text inside one pair of double quotes. A cut shows as `[cut]` after the closing quote. See [Agent text](#agent-text).
- **Quotes.** A follow-up quotes the message it follows up on, so tapping the quote jumps back. A goal's later notices quote its start notice. A gate's resolution note quotes the gate message. An answer to a reply quotes that reply.
- **No text styles.** Grapple sends plain text with no Signal bold, italic, or spoiler ranges.

### Kinds

| Kind line | Sent when | Quotes | Takes a reply |
| --- | --- | --- | --- |
| `Goal started` | A goal's root node starts its first run | Nothing | `stop` |
| `Goal completed` | The goal's root completes | The start notice | No |
| `Goal failed` | The goal's root fails | The start notice | No |
| `Node interrupted` | Grapple finds a node `interrupted`, e.g. after a restart | The start notice | No |
| `Node failed` | A node other than the root fails, and the goal goes on. Same form as `Goal failed`, with no `Started` or `Ended` line. | The start notice | No |
| `Usage limit, node waiting` | An account reports a usage limit and a node moves to `waiting` | The start notice | No |
| `Low-risk gate, approve or deny` | A node requests a low-risk grant | Nothing | `approve`, `deny` |
| `High-risk gate, approve at the Mac` | A node requests a high-risk grant | Nothing | `deny` only (open question 1) |
| `Gate approved at the Mac` and `Gate denied at the Mac` | The host CLI resolves a gate that has a Signal message | The gate message | No |
| `Gate expired, denied` | A gate's expiry passes with no decision (FR-GT-6) | The gate message | No |
| `Approved`, `Denied`, `Goal stopped` | Grapple applies a reply | The reply | No |
| `Not accepted. Nothing changed.` | Grapple refuses a reply it answers (see [Answers](#answers-to-replies)) | The reply | No |
| `Pairing started`, `Signal setup test`, `Test passed`, `Signal setup complete` | Setup on the host is running | Varies | `test` on the setup test only |
| `Signal channel on` | The host turns the channel back on (FR-GC-6) | Nothing | No |

Signal sends one start notice per goal, not one per run. A node resuming in a new run, a child starting, and a retry at the Mac send nothing, since the person either started them or sees them in the next notice. See conflict C1.

## Reply grammar

A reply is a command word and a code, and nothing else.

```text
approve <code>
deny <code>
stop <code>
test <code>
```

- Case doesn't matter for the word or the code, so `Approve hx7pqd` works.
- Leading and trailing spaces are ignored, and any run of spaces between the two parts counts as one.
- Anything else is refused, including a code alone, a word alone, extra words, and punctuation. A bare `yes` or `approve` never decides anything, and `don't approve HX7PQD` can't parse as an approval.
- Codes are six characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`. Grapple shows them in capitals.
- A code is spent when Grapple applies the reply. A refused reply doesn't spend it, so the person can fix a mistake and send again.
- A code also stops working when its target closes, e.g. the gate resolves at the Mac or expires, or the goal ends, and when Grapple asks a gate again with a new code.

| Message | Accepts |
| --- | --- |
| `Goal started` | `stop <code>`, which kills the goal's root and so the whole goal |
| `Low-risk gate, approve or deny` | `approve <code>`, `deny <code>` |
| `High-risk gate, approve at the Mac` | `deny <code>` only |
| `Signal setup test` | `test <code>` |
| Every other message | Nothing |

The quote is how the person points at a message. It isn't a secret, since a modified client can forge a quote. The code, the primary device, and the pinned key are what make a reply count.

### How Grapple checks a reply

Grapple runs these checks in order, and the first that fails decides the outcome. Every message it receives, refused or not, goes into the event log with the reason (ADR-003), with any code in it replaced by the code's hash.

1. The channel is on. If it is off, Grapple drops the message.
2. The sender is the approver's number. If not, Grapple drops it.
3. The sender's identity key is the pinned one. If not, Grapple drops it and pauses the channel until setup reruns on the host (SR-8).
4. The sending device is the primary device. If not, Grapple refuses it.
5. The message is a quote-reply. If not, Grapple refuses it.
6. The text parses as a command word and a code. If not, Grapple refuses it.
7. The code belongs to the quoted message. If not, Grapple refuses it, and says which message it belongs to when the code is one of its own.
8. The code isn't spent. If it is, Grapple refuses it.
9. The target is still open, meaning the gate is pending or the goal is live. If not, Grapple refuses it.
10. The quoted message accepts that command word. If not, Grapple refuses it.
11. For a gate, the node's scope version still matches the one in the gate's digest (ADR-022). If not, Grapple records the decision as stale, refuses it, and sends the gate again with a new code.
12. Grapple applies the decision or command, spends the code, and answers.

## Answers to replies

Grapple answers every reply it applies, and every reply it refuses at checks 4 to 11. It sends nothing for a message it drops at checks 1 to 3.

- **It answers the approver's account.** Only the approver's own account under the pinned key reaches check 4. The answer shows nothing that account can't already read, and without one the person can't tell a refused approval from an applied one. The linked-device answer also works as an alarm. If the person didn't send that reply, someone has a linked device on their account.
- **It stays silent toward any other number.** An answer would confirm to a stranger that a bot is listening and what it accepts.
- **It stays silent after a key change.** The new key may belong to someone who took over the approver's number. Answering would mean sending to a key nobody has verified, which is what the pin exists to prevent. The person learns about the pause at the Mac, from `grapple signal status`.
- **It stays silent while the channel is off.** FR-GC-6 says Grapple sends nothing then.
- **Answers are capped.** Grapple answers each refused message once and caps refusal answers per hour, so a loop or a flood can't make the bot noisy. Phase 3 sets the cap.

## Agent text

Agent text is anything a node wrote, such as a gate request's reason, a node's result summary, or a node's last message before it failed. Per FR-GC-5, Grapple cleans it before it goes into a message, in this order.

1. Every run of whitespace, newlines included, becomes one space, so agent text can't start a line of its own.
2. Unicode control and format characters are removed, which covers the bidirectional controls such as U+202E and zero-width characters such as U+200B.
3. Every double-quote character, straight or curly, becomes a straight single quote, so agent text can't close the quotes Grapple puts around it. This rule goes beyond FR-GC-5 (conflict C5).
4. The text is cut at 200 characters, and `[cut]` follows the closing quote.

When step 2 removes any characters, Grapple says how many in its own text above the reply block, e.g. `Grapple removed 3 hidden characters from the agent text below.` Hidden characters in a gate reason are a sign the node may be steered, and the person should see that without reading the raw log.

Grapple's text always comes first and the agent block always comes last, so the reader needs one rule. Anything after `agent wrote:` came from the agent. One message has at most one agent block. [06-rejected-replies.md](06-rejected-replies.md#8-agent-text-that-fakes-a-grant-and-a-command) shows an agent trying to fake a grant line and a reply.

## Channel states

| State | Sends | Accepts | Enters it | Leaves it |
| --- | --- | --- | --- | --- |
| On | Everything above | Replies that pass every check | Setup completes, or `grapple signal on` with administrator authentication | `grapple signal off`, or a key change |
| Off | Nothing | Nothing. Replies are dropped and never applied later. | `grapple signal off`, which needs only local API access (FR-GC-6) | `grapple signal on` with administrator authentication |
| Paused | Nothing | Nothing | The approver's identity key changes | `grapple signal setup` with administrator authentication, which re-pins |

- Turning the channel off sends no last message. Off is the lost-phone switch, so it takes effect at once.
- Turning it on sends `Signal channel on`, which lists pending gates, live goals, and how many replies Grapple dropped while it was off. Codes sent before the channel went off still work if their target is still open (open question 2).
- A gate or goal that started while the channel was off or paused gets its message when the channel comes back on.

## Data added for these mockups

The canned data in [../README.md](../README.md#canned-data) covers the main flows. These mockups add the following for their own steps and error cases. None reuses a canned ID or code.

| Item | Value | Where |
| --- | --- | --- |
| Gate expiry | 60 minutes, set by policy (FR-GT-6). `gate_k3r8vb` expires at 10:33 and `gate_m6t2xh` at 11:07. | 03, 04 |
| Agent text cut | 200 characters | All |
| Setup times | Sunday 2026-12-20, 18:00 to 18:14 | 01 |
| Setup pairing code | `T9BKVE`, shown on the Mac, sent from the phone | 01 |
| Setup test code | `R4JWNH` | 01 |
| Key change and re-pin | Tuesday 2026-12-22, 08:10 to 08:24. Pairing code `C8MFSY`, test code `G2PTXA`. | 01 |
| Signal Desktop | Linked to the approver's account as device 2. The phone is device 1. | 01, 06 |
| Goal 3 interrupted notice | 14:26, when the daemon is back after the 14:22 restart | 02 |
| Deadlines for goals 3 and 4 | 21:02 and 23:10, the default 8 hours after each start | 02, 05 |
| Variant and error-case times | 09:34 to 09:41, 10:09, 10:11, 10:24, 10:35, 11:05, 13:45, and 15:42. Each belongs to a variant or an extra reply, never to the main flow. | 03 to 06 |
| Another number | +1 555 0177, a stranger | 06 |
| Stale gate variant | The person narrows `node_p7xk3r`'s scope at the Mac at 09:35. Grapple asks again with code `V6NRDB`. | 03 |
| Typo code | `HX7PDQ`, never issued | 06 |
| Agent-invented code | `K7M2RW`, never issued | 06 |
| Gate reasons | Each gate request carries a short reason the node wrote (conflict C4) | 03, 04, 06 |

## Open questions

These are choices for the Phase 2 tests to confirm or change.

1. **Deny-only on high-risk gates.** The canned data gives `gate_m6t2xh` a code that accepts only `deny`. Denying fails closed, so it can't widen any scope, and it lets the person stop a request they know is wrong without walking to the Mac. It also lets someone holding the unlocked phone deny a grant the person wanted, which costs a retry, as a stop does (TM-23). The test question is whether the person reaches for `deny` from the phone, or would rather the high-risk message take no reply at all.
2. **Codes across off and on.** Codes sent before the channel went off keep working after it comes back on. Voiding them would add little, since a code still needs the pinned primary device, but it would also force Grapple to resend every open gate and start notice. Test whether the person expects the old messages to work.
3. **Stop only from the start notice.** FR-RN-6 puts the stop on the start notice, so later notices for a live goal quote it instead of carrying their own stop code. On a busy day the start notice may be far up the chat. Test whether tapping the quote is enough, or whether each notice for a live goal needs its own stop code.
4. **Strict grammar.** Autocorrect or a trailing period turns a valid reply into a refused one. Test how often that happens on the person's phone before loosening the grammar.
5. **The cut length and the agent block's place.** 200 characters wraps to six lines at the mockups' 36-character width. The agent block comes last, so the notification preview never shows it. Test whether gate reasons are useful at that length.
6. **Wrapped agent text.** The phone wraps agent text where it likes, so a fake `Grant:` or `Grapple:` can land at the start of a visual line (06, case 8, does this). The defense is the grant on line 2, the label, the quotes, and the block's place at the end. Test whether the person reads it as agent text.
7. **Links in agent text.** Signal makes URLs tappable. Grapple could break them, e.g. `https[:]//`, but FR-GC-5 doesn't ask for it. Decide before Phase 3.
8. **Silence after a key change.** A person who reinstalls Signal and messages the bot gets no answer. Grapple could send one fixed message with no goal, gate, or code in it, telling them to rerun setup on the Mac. That means trusting an unverified key enough to send to it. Test whether silence plus `grapple signal status` is clear enough.
9. **Asking again on a scope change.** ADR-022 asks again once a stale decision arrives. Grapple could instead resend the gate as soon as the scope changes, so the person never answers a stale message. 03 shows the ADR's order.
10. **The pairing code.** Setup asks the phone to send a code the Mac shows, so a message from someone else at the same moment can't get pinned. The checklist asks only for "a message". Test whether it adds friction.
11. **Long goal titles.** The title is the person's own text, so Grapple doesn't cut it, and a long prompt makes every notice long. Decide whether the title is the prompt's first line, capped when the person types it.
12. **The answer cap.** Decide the number in Phase 3.

## Conflicts found

The requirements win where they disagree with an ADR, the threat model, or the canned data. None of these blocks the mockups.

- **C1. Notices per run or per goal.** Resolved on 2026-12-22 in the requirements. FR-RN-6 says Signal reports when a run starts, ends, fails, or hits a usage limit, and stops a run from its start message. Read strictly, goal 1 alone would send a start and an end notice for each of its 7 runs, since every wait ends a run and every resume starts one. The canned data sends one start notice per goal, and `stop WN3JRA` kills a whole goal. These mockups read FR-RN-6 as covering the run `grapple run` starts, which is the goal's root, for start, end, and stop, and every run in the goal for failures and usage limits. FR-RN-6 needs its wording changed to match.
- **C2. The approver's registration lock.** Resolved on 2026-12-22 in the requirements. FR-GC-4 says setup requires a registration lock on the approver's account. Signal doesn't show another account's lock to the bot, so Grapple can only ask the person to confirm it at the Mac. 01 shows that.
- **C3. "Asks again" for every stale decision.** ADR-022 records a decision as stale and asks again when the request closed, the node ended, or the scope version changed. Asking again fits only a scope change. These mockups refuse the other two cases without asking again.
- **C4. Gate reasons.** Resolved on 2026-12-22 in the requirements. No document gives `request_capability` a reason field. The mockups assume one, as agent text, since a gate with only a node ID gives the person little to decide on.
- **C5. Quote characters.** Resolved on 2026-12-22 in the requirements. FR-GC-5 doesn't mention quote characters. Without replacing them, agent text could close Grapple's quotes and appear to end the agent block. FR-GC-5 should add that rule.
- **C6. High-risk deny.** FR-GT-7 says Signal can't approve a high-risk gate and says nothing about deny. FR-GT-2 covers approve and deny from any channel for low-risk gates only. The canned data's deny-only code fills the gap (open question 1).
- **C7. CLI targets.** FR-CLI-4 and FR-CLI-8 name `grapple kill <run>` and `grapple import <run>`, and no requirement names `grapple retry`. The canned data uses `grapple kill node_y7d3ka`, `grapple import goal_q4m8tz`, and `grapple retry node_b6q2zs`, and the Signal messages follow the canned data.
- **C8. A superseded reference.** Resolved on 2026-12-22. TM-26 cited ADR-017 for decisions binding to the scope version. ADR-022 superseded ADR-017.
