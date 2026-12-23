# 01. Setup, Signal pairing, and the channel off and on

- Flow: F1 Setup
- Requirements: FR-GC-4, FR-GC-6, FR-CLI-3, SR-8, NFR-5, the [Signal setup checklist](../../threat-model.md#signal-setup-checklist)
- Phone side: [../signal/01-setup.md](../signal/01-setup.md)

Setup runs on Sunday 2026-12-20. `grapple setup` creates the daemon's user, builds Workcell, takes the person's repos, trusted hosts, and accounts, and enrolls the Touch ID key. `grapple signal setup` pairs the phone. The key change and re-pin run on Tuesday 2026-12-22.

## 1. Install and set up local mode

The person has copied the single `grapple` binary to `/usr/local/bin` (NFR-5). At 17:20 they run setup.

```text
$ grapple version
grapple 0.1.0 (darwin/arm64)

$ grapple setup
Grapple setup for local mode on this Mac.

Setup asks for administrator authentication to create the daemon's user and
install it, to declare any hosts you trust, and to enroll your Touch ID key.
Signal pairing comes after, with grapple signal setup.

Step 1 of 7. Check this Mac
  Apple Silicon                         ok
  Touch ID                              ok, 2 fingerprints enrolled
  Go toolchain and Xcode command line   ok, needed to build Workcell

Step 2 of 7. Build Workcell
  Workcell at commit b5ba9e60           built from source with cgo
  Entitlement                           signed ad hoc with com.apple.security.virtualization
  Kernel                                fetched from the pinned URL, SHA-256 matches
  Root image                            fetched per pins/debian.json, SHA-256 matches
  Guest init and image tools            built

Step 3 of 7. Create the daemon's user and install it
  Grapple's daemon runs as its own macOS user, _grapple. Your other
  processes, including agents you run outside Grapple, can't read its
  Signal keys, its default scope, or its gate records.
[Administrator dialog: "grapple is trying to create the _grapple user and install its daemon. Enter your password to allow this." You enter your password.]
  User and group                        created _grapple and _grappleapi
  Socket access                         added you to _grappleapi
  Daemon binary                         /Library/Grapple/bin/grapple, owned by root
  Workcell binary                       /Library/Grapple/bin/workcell, owned by root
  launchd job                           org.opengrapple.serve, runs grapple serve as _grapple
  Daemon                                running, socket /Library/Grapple/run/grapple.sock
  Claude Code layer                     2.1.318 from Workcell's signed channel manifest
  Codex layer                           0.179.0 from Workcell's signed channel manifest
  Update channel                        hold, in every run's config
  Cache grapple-tools                   filled with git, the launch wrapper, and the MCP relay

Step 4 of 7. Your repos
  Grapple treats only the repos you list here as your own. Runs clone from
  Grapple's copy of each one, never from your checkout.
  Repo path, or Enter to finish: ~/src/payments
    payments        sent main as a git bundle. Grapple's copy: /Library/Grapple/repos/payments.git
  Repo path, or Enter to finish: ~/src/ledger-schema
    ledger-schema   sent main as a git bundle. Grapple's copy: /Library/Grapple/repos/ledger-schema.git
  Repo path, or Enter to finish:

Step 5 of 7. Hosts you trust
  A run reaches no host but its model provider. A node can ask for one you
  list here, and each request still needs your Touch ID. Nodes treat what a
  listed host sends back like text from your own repos. Grapple refuses
  requests for any other host.
  Host and port, or Enter to finish: sandbox.paylink.test:443
  Host and port, or Enter to finish:
[Administrator dialog: "grapple is trying to declare sandbox.paylink.test:443 as trusted. Enter your password to allow this." You enter your password.]
    sandbox.paylink.test:443   declared as trusted. No node has access to it yet.

Step 6 of 7. Accounts
  Each account is one harness credential. This release takes API keys.
  Account name, or Enter to finish: claude-main
    Harness (claude or codex): claude
    Anthropic API key (input hidden):
    Runs at once on this account [1]: 2
    claude-main     stored for _grapple. A run gets only a Workcell placeholder for it.
  Account name, or Enter to finish: codex-main
    Harness (claude or codex): codex
    OpenAI API key (input hidden):
    Runs at once on this account [1]: 1
    codex-main      stored for _grapple. A run gets only a Workcell placeholder for it.
  Account name, or Enter to finish:

Step 7 of 7. Touch ID key
  Grapple makes a key in this Mac's Secure Enclave that needs Touch ID for
  each use. Every gate decision from this Mac, and every launch with scope
  beyond the default scope, counts only with its signature.
  Key                                   created, P-256, Touch ID for each use
[Administrator dialog: "grapple is trying to enroll a Touch ID key for gate decisions. Enter your password to allow this." You enter your password.]
  Enrollment                            the daemon stored the key's public half
[Touch ID dialog: "grapple is trying to sign a setup test." You touch the sensor.]
  Test signature                        the daemon verified it
  If you add or remove a fingerprint in System Settings, this key stops
  working. Enroll a new one with grapple key enroll.

Setup complete at 17:58.

  Repos            payments, ledger-schema
  Trusted hosts    sandbox.paylink.test:443
  Accounts         claude-main (claude, 2 at once), codex-main (codex, 1 at once)
  Default budget   120 turns, 8,000,000 tokens, 600 tool calls per goal
                   40 turns, 3,000,000 tokens, 250 tool calls per node
  Default deadline 8 hours after a goal starts
  Gate expiry      60 minutes, then the gate resolves as denied
  Signal           not set up. Grapple sends no notices until you run grapple signal setup.
```

Exit status 0. The person checks the key.

```text
$ grapple key status
Touch ID key    enrolled 2026-12-20 17:57
Kind            P-256 in the Secure Enclave, Touch ID for each use
Fingerprints    bound to the set enrolled at 17:57. Adding or removing one disables the key.
Signs           gate decisions, and launches with scope beyond the default scope
Replace it      grapple key enroll, signed by this key or with administrator authentication
```

## 2. Pair Signal

At 18:00 the person runs Signal setup. The phone steps and the bot's messages are in [../signal/01-setup.md](../signal/01-setup.md). The CLI shows the pairing code, since the phone sends it to the bot. It never shows the setup test's reply code.

```text
$ grapple signal setup
Signal setup.

Grapple runs signal-cli as _grapple on a number used only by the bot. Have
that number's SMS and the approver's phone ready.
[Administrator dialog: "grapple is trying to set up the Signal channel and pin the approver's key. Enter your password to allow this." You enter your password.]

Bot number: +1 555 0100
Signal asks for a captcha. Open this page, solve it, and paste the
signalcaptcha:// link it shows:
  https://signalcaptchas.org/registration/generate.html
Captcha link: [pasted, not shown]
Signal sent a verification code by SMS to +1 555 0100.
SMS code: [typed, not shown]
  Registered +1 555 0100 under _grapple.
  Set the bot's registration lock with a random PIN, stored for _grapple.

Approver's number: +1 555 0142

On the approver's phone, do these four things now:
  1. Set a device passcode.
  2. In Signal, turn on Settings > Account > Registration Lock.
  3. In Signal, turn on Settings > Privacy > Screen Lock.
  4. In Signal, open Settings > Linked Devices and remove any device you don't know.
Signal doesn't tell the bot whether steps 2 and 3 are on.
Are all four done? [y/N] y

From the approver's phone, start a chat with +1 555 0100 and send:
  pair T9BKVE
Waiting for the message.
18:02  Got the pairing message from +1 555 0142, device 1, the primary device.

Check the safety number. On the phone, tap the bot's number at the top of
the chat, then View Safety Number. Compare it with this one, or scan the
code below.
  52601 81590 83016 61318 60913 90996
  03082 46281 94821 99351 81909 37865
[QR code of the safety number, 33 lines, left out of this transcript]
Does the phone show the same number? [y/N] y
On the phone, tap Mark as Verified.
18:05  Pinned the identity key of +1 555 0142 and its primary device, device 1.

Setup test. The bot sent a test message. Quote-reply to it from the phone
with the reply it shows.
Waiting for the reply.
18:06  Accepted a quote-reply from device 1. Its code matched.

Now send three replies that Grapple must refuse.
  1. Send the same reply again, without quoting the message.
18:07  Refused: not a quote-reply. Check passed.
  2. Quote the test message again and send the same reply.
18:08  Refused: the code was used at 18:06. Check passed.
  3. From Signal Desktop or another linked device, quote the test message
     and send the same reply. Press s to skip if you have no linked device.
18:09  Refused: sent from device 2, a linked device. Check passed.

18:10  Signal setup complete. The channel is on.
  Notices and low-risk gates go to +1 555 0142. Grapple takes replies only
  from its primary device, under the pinned key.
  High-risk gates show on the phone, but only this Mac approves them, with
  Touch ID.
  If you lose the phone, run grapple signal off.
```

Exit status 0.

```text
$ grapple signal status
Channel          on since 2026-12-20 18:10
Bot              +1 555 0100, registered under _grapple, registration lock on
Approver         +1 555 0142, device 1, key pinned 2026-12-20 18:05
Last sent        18:10  Signal setup complete
Last received    18:09  refused, linked device (device 2)
Dropped          0 while off or paused
```

## 3. Turn the channel off and on

Off needs only the person's local API access (FR-GC-6). It takes effect at once and sends nothing.

```text
$ grapple signal off
Signal channel off at 18:12.
Grapple sends nothing through Signal and drops every reply until you turn
it back on. It sent no message about this.
Turning it back on needs administrator authentication: grapple signal on
```

Exit status 0. At 18:13 the person tries to turn it on and cancels the administrator dialog.

```text
$ grapple signal on
[Administrator dialog: "grapple is trying to turn on the Signal channel. Enter your password to allow this." You click Cancel.]
grapple: administrator authentication was cancelled. The Signal channel stays off.
```

Exit status 1. At 18:14 they try again.

```text
$ grapple signal on
[Administrator dialog: "grapple is trying to turn on the Signal channel. Enter your password to allow this." You enter your password.]
Pinned key for +1 555 0142: unchanged.
Signal channel on at 18:14.
Sent "Signal channel on" to +1 555 0142: 0 pending gates, 0 live goals,
0 replies dropped while off.
```

Exit status 0.

## 4. A key change and re-pinning

On Tuesday 2026-12-22 at 08:10 the person sets up a new phone with the same number, which gives it a new identity key. At 08:12 they message the bot from it. Grapple drops the message and pauses the channel (FR-GC-4). At 08:14 they check at the Mac.

```text
$ grapple signal status
Channel          paused since 2026-12-22 08:12
Why              +1 555 0142 sent a message under an identity key that doesn't
                 match the key pinned 2026-12-20 18:05. Grapple sends nothing
                 and takes nothing until you re-pin.
Re-pin           grapple signal setup, with administrator authentication
Bot              +1 555 0100, registered under _grapple, registration lock on
Approver         +1 555 0142, device 1, key pinned 2026-12-20 18:05
Last sent        2026-12-21 17:52  Goal completed, goal_k4c9rv
Last received    08:12  dropped, identity key changed
Dropped          1 since the pause at 08:12, 2 in all
```

```text
$ grapple signal setup
Signal setup.

The bot stays registered as +1 555 0100. This re-pins the approver's key.
[Administrator dialog: "grapple is trying to set up the Signal channel and pin the approver's key. Enter your password to allow this." You enter your password.]

Approver's number [+1 555 0142]:

On the approver's phone, do these four things now:
  1. Set a device passcode.
  2. In Signal, turn on Settings > Account > Registration Lock.
  3. In Signal, turn on Settings > Privacy > Screen Lock.
  4. In Signal, open Settings > Linked Devices and remove any device you don't know.
Signal doesn't tell the bot whether steps 2 and 3 are on.
Are all four done? [y/N] y

From the approver's phone, start a chat with +1 555 0100 and send:
  pair C8MFSY
Waiting for the message.
08:16  Got the pairing message from +1 555 0142, device 1, the primary device.
       Its identity key differs from the key pinned 2026-12-20 18:05.

Check the safety number. On the phone, tap the bot's number at the top of
the chat, then View Safety Number. Compare it with this one, or scan the
code below.
  79754 32319 48757 49118 62527 60189
  55597 97114 71049 74650 75291 70342
[QR code of the safety number, 33 lines, left out of this transcript]
Does the phone show the same number? [y/N] y
On the phone, tap Mark as Verified.
08:19  Pinned the identity key of +1 555 0142 and its primary device, device 1.
       The key pinned 2026-12-20 18:05 no longer works.

Setup test. The bot sent a test message. Quote-reply to it from the phone
with the reply it shows.
Waiting for the reply.
08:20  Accepted a quote-reply from device 1. Its code matched.

Now send three replies that Grapple must refuse.
  1. Send the same reply again, without quoting the message.
08:21  Refused: not a quote-reply. Check passed.
  2. Quote the test message again and send the same reply.
08:22  Refused: the code was used at 08:20. Check passed.
  3. From Signal Desktop or another linked device, quote the test message
     and send the same reply. Press s to skip if you have no linked device.
08:23  Refused: sent from device 2, a linked device. Check passed.

08:24  Signal setup complete. The channel is on.
  1 message dropped while paused. Grapple never applies a dropped message.
  Notices and low-risk gates go to +1 555 0142. Grapple takes replies only
  from its primary device, under the pinned key.
  High-risk gates show on the phone, but only this Mac approves them, with
  Touch ID.
  If you lose the phone, run grapple signal off.
```

Exit status 0.
