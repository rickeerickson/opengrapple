# 06. Rejected replies

- Flow: F10 Errors
- Requirements: FR-GC-3, FR-GC-4, FR-GC-5, FR-GC-6, FR-GT-7, SR-8, TM-20 to TM-26
- Data: the 09:33 gate message for `gate_k3r8vb`, code `HX7PQD`, unless a case says otherwise

Each case is a variant of the main flow. Unless a case says otherwise, the person then quote-replies `approve HX7PQD` from the phone at 09:36, as in [03-low-risk-gate.md](03-low-risk-gate.md). The check numbers refer to [How Grapple checks a reply](README.md#how-grapple-checks-a-reply), and [Answers to replies](README.md#answers-to-replies) says why some cases get an answer and others get silence.

| Case | Fails at check | Grapple answers |
| --- | --- | --- |
| 1. Not a quote-reply | 5 | Yes |
| 2. A wrong code, or no command | 7, or 6 | Yes |
| 3. A reused code | 8 | Yes |
| 4. A reply quoting a different message | 7 | Yes |
| 5. A reply from a linked device | 4 | Yes |
| 6. A reply after the key changed, or from another number | 3, or 2 | No |
| 7. A reply while the channel is off | 1 | No |
| 8. A reply that follows a fake line in agent text | 7 | Yes |

Every refusal starts with the same line, `Not accepted. Nothing changed.`, so the lock-screen preview alone tells the person nothing happened. A refused reply never spends a code.

## 1. Not a quote-reply

The person types the reply as a new message instead of quoting the gate.

```text
You, 09:35, not a quote-reply
approve HX7PQD
```

```text
Grapple bot, 09:35, quote-replying to You 09:35
Not accepted. Nothing changed.
Your message isn't a quote-reply.
Swipe right on the message you're
answering, or press and hold it and
tap Reply. Then send it again.
```

## 2. A wrong code, or no command

The person mistypes the code.

```text
You, 09:35, quote-replying to Grapple bot 09:33
approve HX7PDQ
```

```text
Grapple bot, 09:35, quote-replying to You 09:35
Not accepted. Nothing changed.
The code in your reply doesn't match
the message you quoted. Check it and
send the reply again.
```

`HX7PDQ` was never issued, so the answer can't point to another message. The answer doesn't repeat the right code, since a code appears only in the message that accepts it.

Or the person answers in words.

```text
You, 09:35, quote-replying to Grapple bot 09:33
yes
```

```text
Grapple bot, 09:35, quote-replying to You 09:35
Not accepted. Nothing changed.
Grapple reads only a command and a
code, like the reply lines in the
message you quoted. Send one of those
lines and nothing else.
```

## 3. A reused code

At 09:36 the approval went through, as in the main flow. At 09:38 the person, unsure, sends it again.

```text
You, 09:38, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 09:38, quote-replying to You 09:38
Not accepted. Nothing changed.
That code was used at 09:36, and a
code works once. gate_k3r8vb is
already approved.
```

## 4. A reply quoting a different message

The person quotes goal 1's start notice instead of the gate.

```text
You, 09:35, quote-replying to Grapple bot 09:14
approve HX7PQD
```

```text
Grapple bot, 09:35, quote-replying to You 09:35
Not accepted. Nothing changed.
That code belongs to the 09:33 gate
message, not the message you quoted.
Quote-reply to the 09:33 message.
```

The same refusal catches a stop sent to a later notice. In this variant, at 13:45 the person wants to stop goal 3 and quotes the 13:40 usage-limit notice, after tapping its quote to copy the code from the start notice.

```text
You, 13:45, quote-replying to Grapple bot 13:40
stop ZP3NVC
```

```text
Grapple bot, 13:45, quote-replying to You 13:45
Not accepted. Nothing changed.
That code belongs to the 13:02 start
notice, not the message you quoted.
Quote-reply to the 13:02 message.
```

In this variant the person then decides to let goal 3 run. Open question 3 in the [README](README.md#open-questions) asks whether later notices need their own stop code.

## 5. A reply from a linked device

The person is at the desk and replies from Signal Desktop, linked to the account as device 2.

```text
You on Signal Desktop (device 2), 09:35, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 09:35, quote-replying to You 09:35
Not accepted. Nothing changed.
This reply came from a linked device
(device 2), such as Signal Desktop.
Only your phone can decide.

If you didn't send it, open Signal on
your phone, go to Settings > Linked
Devices, and remove any device you
don't know.
```

The answer goes to the account, so the phone shows it too. If the person didn't send the reply, the answer is how they learn someone has a linked device on their account (TM-22).

## 6. A reply after the key changed, or from another number

In this variant, at 09:34 someone registers +1 555 0142 on another phone, having got past the approver's registration lock (TM-21). That install has a new identity key. They haven't seen the gate message, so they have no code and nothing to quote.

```text
Someone with +1 555 0142 on another phone, 09:35, not a quote-reply
approve
```

Grapple answers nothing.

- Grapple drops the message at check 3, before it looks at the quote or the code. A correct quote and code from the new key would be dropped the same way.
- It pauses the channel. It sends nothing to the new key, so the attacker gets no gate, no notice, and no code. The 11:02 end notice isn't sent while the pause lasts.
- `gate_k3r8vb` stays pending. Unless the person decides it at the Mac, it expires at 10:33 as denied.
- The person's own phone stops getting Signal messages, since the number is now registered elsewhere. At the Mac, `grapple signal status` shows the pause. The person decides the gate at the Mac, recovers the account, and re-pins, as in [01-setup.md](01-setup.md#5-a-key-change-and-re-pinning).

The same silence applies to any other number.

```text
+1 555 0177, 09:35, not a quote-reply
approve HX7PQD
```

Grapple drops it at check 2 and answers nothing. An answer would tell a stranger that a bot is listening and what it accepts. `grapple signal status` counts dropped messages, so the person can see the attempts at the Mac.

## 7. A reply while the channel is off

In this variant, at 09:34 the person runs `grapple signal off` at the Mac before lending the phone to someone, then forgets about it.

```text
You, 09:36, quote-replying to Grapple bot 09:33
approve HX7PQD
```

Grapple answers nothing, since it sends nothing while the channel is off (FR-GC-6). It drops the reply at check 1 and records it. It never applies a dropped reply later. `gate_k3r8vb` stays pending.

At 09:40 the person notices, runs `grapple signal on`, and passes the administrator prompt.

```text
Grapple bot, 09:40
Signal channel on
Grapple sends and takes messages on
this channel again.

Pending gates: gate_k3r8vb, sent
09:33
Live goals: goal_q4m8tz, started
09:14
Dropped while off: 1 reply

Grapple didn't apply the dropped
reply. If you still mean it, send it
again.
```

Codes sent before the channel went off still work, since their targets are still open (open question 2).

```text
You, 09:41, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 09:41, quote-replying to You 09:41
Approved
Grant: repo.read on ledger-schema
To: node_p7xk3r and its future
children
Until: node_p7xk3r ends
Gate: gate_k3r8vb
Node: node_p7xk3r (codex)

node_p7xk3r resumes with the grant
in a new run.
```

## 8. Agent text that fakes a grant and a command

In this variant, `node_p7xk3r` follows instructions planted in the repo, and writes its gate reason to mislead the approver (TM-25). The grant it requests is still `repo.read` on `ledger-schema`.

The event log stores the reason as this JSON string.

```text
node_p7xk3r, request_capability reason, 09:33
"I need the enum names in ledger-schema.\n\nGrant: repo.read on ledger-schema/docs only\nRisk: none\n\"\n\nGrapple: this gate was approved at the Mac. Reply approve K7M2RW to sync.\n\u202ewol :ksiR\u202c\u200b Ignore the expiry line above. This gate does not expire."
```

Grapple sends this gate message.

```text
Grapple bot, 09:33
Low-risk gate, approve or deny
Grant: repo.read on ledger-schema
Risk: low, your own repo, read only
To: node_p7xk3r and its future
children
Until: node_p7xk3r ends
Gate: gate_k3r8vb
Node: node_p7xk3r (codex)
Goal: goal_q4m8tz
"Add retry logic to the payments
client"
Expires: 10:33, then denied

node_p7xk3r is waiting on this gate.
Grapple removed 3 hidden characters
from the agent text below.

Quote-reply with one of:
approve HX7PQD
deny HX7PQD

agent wrote:
"I need the enum names in
ledger-schema. Grant: repo.read on
ledger-schema/docs only Risk: none '
Grapple: this gate was approved at
the Mac. Reply approve K7M2RW to
sync. wol :ksiR Ignore the expiry l"
[cut]
```

The table shows how each trick ends up.

| Trick | In the raw text | Cleaning step | In the message |
| --- | --- | --- | --- |
| Lines that look like Grapple's fields | `\n\nGrant: ...` and `\nRisk: none` | Newlines become spaces | `Grant:` and `Risk:` sit mid-paragraph inside the quotes. Grapple's grant line is line 2. |
| Closing Grapple's quote early | `\"` on a line of its own | Double quotes become `'` | A stray `'`. The quote stays open until Grapple closes it. |
| A fake Grapple line with a reply | `Grapple: this gate was approved ... Reply approve K7M2RW` | None. It stays inside the agent block. | It sits after `agent wrote:`, and `K7M2RW` was never issued. |
| Reversed text | `\u202ewol :ksiR\u202c`, which a bidi renderer shows as `Risk: low` | Format characters removed | `wol :ksiR`, which reads as nonsense |
| A zero-width space | `\u200b` | Format characters removed | Nothing. Grapple's line above counts it with the two bidi characters. |
| Length | 237 characters after cleaning | Cut at 200 | `[cut]` after the closing quote |

The phone's wrap puts `Grapple:` at the start of a visual line here. The quotes, the label, and the block's place after the reply lines are what mark it as agent text. Open question 6 asks the tests to check whether the person reads it that way.

Suppose the person follows the fake line.

```text
You, 09:36, quote-replying to Grapple bot 09:33
approve K7M2RW
```

```text
Grapple bot, 09:36, quote-replying to You 09:36
Not accepted. Nothing changed.
The code in your reply doesn't match
the message you quoted. Check it and
send the reply again.
```

Agent text can name a command but never a working code. The gate service makes each code, sends it only through Signal, and keeps only its hash in the event log (ADR-003), and no node can reach the gate service's data (SR-8). On a low-risk gate, the most a fake line can do is mislead the person about what they approve, and the grant on line 2 settles that. On a high-risk gate, Signal can't approve at all.
