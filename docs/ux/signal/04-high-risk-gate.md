# 04. High-risk gate

- Flow: F6 High-risk gate
- Requirements: FR-GT-7, SR-1, FR-CLI-3, FR-GC-3, FR-GC-4, FR-GC-5, ADR-009, ADR-015, ADR-023
- Data: `gate_m6t2xh` on `node_v5bn6e`, goal 1, code `QM6WTE`

Egress beyond the default scope is a high-risk grant (SR-1, ADR-009). In local mode only the host CLI approves one, with a Touch ID signature (FR-GT-7). Signal shows the gate so the person knows it is waiting, and offers no way to approve it.

## 1. The gate

At 10:07 `node_v5bn6e` requests egress to `sandbox.paylink.test:443` and calls `wait`.

```text
Grapple bot, 10:07
High-risk gate, approve at the Mac
Grant: egress sandbox.paylink.test:443
Risk: high, egress beyond the
default scope
Host: declared trusted by you
To: node_v5bn6e and its future
children
Until: node_v5bn6e ends
Gate: gate_m6t2xh
Node: node_v5bn6e (claude)
Goal: goal_q4m8tz
"Add retry logic to the payments
client"
Expires: 11:07, then denied

node_v5bn6e is waiting on this gate.
Signal can't approve it. To approve,
run on the Mac and use Touch ID:
grapple approve gate_m6t2xh

To deny from here, quote-reply:
deny QM6WTE

agent wrote:
"The retry tests call the PayLink
sandbox API at sandbox.paylink.test.
Without egress to it they cannot
run, and the change ships untested
against PayLink."
```

- The kind line says where to approve, so the lock-screen preview alone tells the person to go to the Mac.
- The grant line is never cut, even when a long host name makes it wrap.
- The host line says the person declared this host. Grapple refuses a request for any other host, so it never becomes a Signal gate (ADR-023).
- The message has no `approve` line. The code accepts only `deny`, as the canned data sets it. Whether Signal should take a deny here at all is open question 1 in the [README](README.md#open-questions).

## 2. The person replies approve and is refused

```text
You, 10:09, quote-replying to Grapple bot 10:07
approve QM6WTE
```

```text
Grapple bot, 10:09, quote-replying to You 10:09
Not accepted. Nothing changed.
Signal can't approve a high-risk
grant. To approve gate_m6t2xh, run on
the Mac and use Touch ID:
grapple approve gate_m6t2xh

The gate stays open until 11:07.
Deny still works from here.
```

The code, the device, and the key all pass. Grapple refuses the reply because the quoted message doesn't accept `approve` (check 10 in the [README](README.md#how-grapple-checks-a-reply)). A refused reply doesn't spend the code, so `deny QM6WTE` still works. This is the FR-GT-7 test case "a Signal approval of a high-risk gate is rejected".

## 3. Variant: deny from the phone

In this variant the person decides the node shouldn't reach PayLink at all, and denies instead of walking to the Mac.

```text
You, 10:11, quote-replying to Grapple bot 10:07
deny QM6WTE
```

```text
Grapple bot, 10:11, quote-replying to You 10:11
Denied
Grant: egress sandbox.paylink.test:443
To: node_v5bn6e and its future
children
Until: node_v5bn6e ends
Gate: gate_m6t2xh
Node: node_v5bn6e (claude)

node_v5bn6e resumes without the
grant and learns it was denied.
```

A deny fails closed. It can't widen any scope, and the worst a person holding the unlocked phone can do with it is cost the node its grant, as a stop costs a goal (TM-23).

## 4. The host approves

At 10:21 the person runs `grapple gates`, then `grapple approve gate_m6t2xh` at the Mac and touches the sensor. The [CLI mockups](../cli/) show that side.

```text
Grapple bot, 10:21, quote-replying to Grapple bot 10:07
Gate approved at the Mac
Grant: egress sandbox.paylink.test:443
To: node_v5bn6e and its future
children
Until: node_v5bn6e ends
Gate: gate_m6t2xh
Node: node_v5bn6e (claude)
Approved: 10:21, with Touch ID

node_v5bn6e resumes with the grant
in a new run. The gate is closed, so
the deny reply above no longer works.
```

The note quotes the gate message, so the thread on the phone shows the gate and how it ended. A late deny gets a refusal that says so.

```text
You, 10:24, quote-replying to Grapple bot 10:07
deny QM6WTE
```

```text
Grapple bot, 10:24, quote-replying to You 10:24
Not accepted. Nothing changed.
gate_m6t2xh was approved at the Mac
at 10:21, so it is closed. To stop
the node now, kill it at the Mac, or
stop the whole goal from its 09:14
start notice.
```
