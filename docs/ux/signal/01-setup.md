# 01. Setup, the channel off and on, and re-pinning

- Flow: F1 Setup
- Requirements: FR-GC-4, FR-GC-6, SR-8, the [Signal setup checklist](../../threat-model.md#signal-setup-checklist)
- Host side: the CLI mockups in [../cli/](../cli/) show `grapple signal setup`, `grapple signal off`, `grapple signal on`, and `grapple signal status`

This file shows the phone's side. Setup runs on Sunday 2026-12-20, and the key change on Tuesday 2026-12-22.

## 1. Before the first message

At 18:00 the person runs `grapple signal setup` on the Mac and passes the macOS administrator prompt. Setup registers signal-cli as +1 555 0100 under `_grapple`, sets the bot's registration lock with a random PIN, takes the approver's number, +1 555 0142, and shows the pairing code `T9BKVE`.

The person does these steps on the phone before sending anything (checklist steps 3 and 7).

1. Set a device passcode.
2. In Signal, turn on Settings > Account > Registration Lock.
3. In Signal, turn on Settings > Privacy > Screen Lock.
4. In Signal, open Settings > Linked Devices and remove any device you don't know.

Signal doesn't show the bot whether the approver's account has a registration lock or a screen lock, so the Mac asks the person to confirm steps 2 and 3 (conflict C2 in the [README](README.md#conflicts-found)).

## 2. Pairing

The person starts a new chat with +1 555 0100 and sends the code the Mac shows.

```text
You, 18:02, a new chat with +1 555 0100, not a quote-reply
pair T9BKVE
```

This is the one message Grapple takes without a quote. It counts only while setup runs at the Mac, only from +1 555 0142, and only with the code the Mac shows.

```text
Grapple bot, 18:02, quote-replying to You 18:02
Pairing started
Grapple got this phone's message.
Next, check the safety number.

In this chat, tap the name or number
at the top, then View Safety Number.
Compare it with the number on the
Mac, or scan the code the Mac shows.
If they match, tap Mark as Verified,
then confirm on the Mac.
```

The person compares the numbers, marks the bot verified on the phone, and confirms on the Mac. Setup pins the approver's identity key and the primary device, device 1. If the numbers don't match, the person says so on the Mac, setup stops, and the bot sends nothing more.

## 3. The setup test

```text
Grapple bot, 18:05
Signal setup test
Grapple pinned this phone's key and
its primary device at 18:05.

To finish setup, quote-reply:
test R4JWNH
```

```text
You, 18:06, quote-replying to Grapple bot 18:05
test R4JWNH
```

```text
Grapple bot, 18:06, quote-replying to You 18:06
Test passed
Grapple took a quote-reply from this
phone.

Next, the Mac asks you to send three
replies that Grapple must refuse.
```

The Mac walks the person through checklist step 6. Each refusal uses the answer text from [06-rejected-replies.md](06-rejected-replies.md).

First, the person sends the same reply without the quote.

```text
You, 18:07, not a quote-reply
test R4JWNH
```

```text
Grapple bot, 18:07, quote-replying to You 18:07
Not accepted. Nothing changed.
Your message isn't a quote-reply.
Swipe right on the message you're
answering, or press and hold it and
tap Reply. Then send it again.
```

Second, the person quotes the test message again with the same code.

```text
You, 18:08, quote-replying to Grapple bot 18:05
test R4JWNH
```

```text
Grapple bot, 18:08, quote-replying to You 18:08
Not accepted. Nothing changed.
That code was used at 18:06, and a
code works once.
```

Third, the person quote-replies from Signal Desktop, linked to the account as device 2.

```text
You on Signal Desktop (device 2), 18:09, quote-replying to Grapple bot 18:05
test R4JWNH
```

```text
Grapple bot, 18:09, quote-replying to You 18:09
Not accepted. Nothing changed.
This reply came from a linked device
(device 2), such as Signal Desktop.
Only your phone can decide.

If you didn't send it, open Signal on
your phone, go to Settings > Linked
Devices, and remove any device you
don't know.
```

A person with no linked device skips the third check, and the Mac marks it skipped. The Phase 3 tests against a fake signal-cli cover it either way.

```text
Grapple bot, 18:10
Signal setup complete
Grapple refused all three test
replies.

Grapple sends notices and gates to
this phone and takes replies from it
alone. Approve high-risk grants at
the Mac. If you lose this phone, run
grapple signal off on the Mac.
```

## 4. Turning the channel off and on

At 18:12 the person runs `grapple signal off` on the Mac. It needs only local API access (FR-GC-6). Grapple sends no message about it, since off is the lost-phone switch and takes effect at once. While the channel is off, Grapple sends nothing and drops every reply. [06-rejected-replies.md](06-rejected-replies.md#7-a-reply-while-the-channel-is-off) shows a reply sent while it is off.

At 18:14 the person runs `grapple signal on` and passes the administrator prompt.

```text
Grapple bot, 18:14
Signal channel on
Grapple sends and takes messages on
this channel again.

Pending gates: none
Live goals: none
Dropped while off: none
```

## 5. A key change and re-pinning

On Tuesday 2026-12-22 at 08:10, the person sets up a new phone and registers Signal on it with +1 555 0142. The new install has a new identity key. The chat history didn't move, so there is nothing to quote.

```text
You, 08:12, on the new phone, a new chat with +1 555 0100, not a quote-reply
hello
```

Grapple sees +1 555 0142 under a key that doesn't match the pin. It drops the message, pauses the channel, and answers nothing (see [Answers to replies](README.md#answers-to-replies)). Until setup reruns, it sends nothing either. A notice or gate for a live goal waits, a gate still expires on time, and the host CLI still decides. At the Mac, `grapple signal status` shows the channel paused since 08:12 because the approver's key changed.

At 08:15 the person runs `grapple signal setup` on the Mac and passes the administrator prompt. Setup keeps the bot's registration and shows the pairing code `C8MFSY`.

```text
You, 08:16, on the new phone, not a quote-reply
pair C8MFSY
```

```text
Grapple bot, 08:16, quote-replying to You 08:16
Pairing started
Grapple got this phone's message.
Next, check the safety number.

In this chat, tap the name or number
at the top, then View Safety Number.
Compare it with the number on the
Mac, or scan the code the Mac shows.
If they match, tap Mark as Verified,
then confirm on the Mac.
```

The person compares the numbers on the new phone and confirms on the Mac. Setup replaces the pin from 2026-12-20.

```text
Grapple bot, 08:19
Signal setup test
Grapple pinned this phone's key and
its primary device at 08:19. The key
pinned on 2026-12-20 no longer works.

To finish setup, quote-reply:
test G2PTXA
```

```text
You, 08:20, quote-replying to Grapple bot 08:19
test G2PTXA
```

```text
Grapple bot, 08:20, quote-replying to You 08:20
Test passed
Grapple took a quote-reply from this
phone.

Next, the Mac asks you to send three
replies that Grapple must refuse.
```

From 08:21 to 08:23 the three refusals run as in section 3, with `G2PTXA` in place of `R4JWNH`. They aren't repeated here.

```text
Grapple bot, 08:24
Signal setup complete
Grapple refused all three test
replies. The channel is on again.

Pending gates: none
Live goals: none
Dropped while paused: 1 message

Grapple sends notices and gates to
this phone and takes replies from it
alone. Approve high-risk grants at
the Mac. If you lose this phone, run
grapple signal off on the Mac.
```

The dropped message is the 08:12 `hello`. Grapple never applies a message it dropped, even after the pause ends.
