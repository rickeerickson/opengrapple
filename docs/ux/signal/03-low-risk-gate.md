# 03. Low-risk gate

- Flow: F5 Low-risk gate
- Requirements: FR-GT-1, FR-GT-2, FR-GT-6, FR-GC-3, FR-GC-4, FR-GC-5, ADR-009, ADR-022
- Data: `gate_k3r8vb` on `node_p7xk3r`, goal 1, code `HX7PQD`

Read access to another repo the person declared as their own is low-risk (ADR-009), so Signal can approve it.

## 1. The gate

At 09:33 `node_p7xk3r` requests `repo.read` on `ledger-schema` and calls `wait`. Grapple records the gate, its digest, and the code's hash, then sends the message.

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

Quote-reply with one of:
approve HX7PQD
deny HX7PQD

agent wrote:
"I need the enum definitions in
ledger-schema to check which payment
states the retry change treats as
retryable."
```

The lock-screen preview shows the kind line and the grant. The node's reason comes last, inside the agent block, because the node wrote it.

## 2. Approve

```text
You, 09:36, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 09:36, quote-replying to You 09:36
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

The new run is `run_f9n5t8`, which the CLI shows. Grapple sends the answer when it records the decision, before the run starts, so the answer doesn't name it.

## 3. Variant: deny

```text
You, 09:36, quote-replying to Grapple bot 09:33
deny HX7PQD
```

```text
Grapple bot, 09:36, quote-replying to You 09:36
Denied
Grant: repo.read on ledger-schema
To: node_p7xk3r and its future
children
Until: node_p7xk3r ends
Gate: gate_k3r8vb
Node: node_p7xk3r (codex)

node_p7xk3r resumes without the
grant and learns it was denied.
```

## 4. Variant: the gate expires

In this variant the person doesn't answer. The gate expires at 10:33 and resolves as denied (FR-GT-6).

```text
Grapple bot, 10:33, quote-replying to Grapple bot 09:33
Gate expired, denied
Grant: repo.read on ledger-schema
To: node_p7xk3r and its future
children
Until: node_p7xk3r ends
Gate: gate_k3r8vb
Node: node_p7xk3r (codex)

No decision came by 10:33, so the
gate resolved as denied. node_p7xk3r
resumes without the grant.
```

Two minutes later the person sees the 09:33 message and approves it anyway.

```text
You, 10:35, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 10:35, quote-replying to You 10:35
Not accepted. Nothing changed.
gate_k3r8vb expired at 10:33 and
resolved as denied. If node_p7xk3r
still needs the grant, it asks again
with a new gate.
```

## 5. Variant: the node's scope changes, and Grapple asks again

A decision binds to a digest of the grant, the node, and the scope version (ADR-022). In this variant, at 09:35 the person narrows `node_p7xk3r`'s scope at the Mac while the gate is pending. That moves the node to a new scope version, so the 09:33 digest no longer matches.

```text
You, 09:36, quote-replying to Grapple bot 09:33
approve HX7PQD
```

```text
Grapple bot, 09:36, quote-replying to You 09:36
Not accepted. Nothing changed.
node_p7xk3r's scope changed at 09:35,
after this gate was sent, so the
approval no longer matches it.
Grapple sent the gate again. Answer
the new message.
```

```text
Grapple bot, 09:36
Low-risk gate, approve or deny
Grant: repo.read on ledger-schema
Risk: low, your own repo, read only
To: node_p7xk3r and its future
children
Until: node_p7xk3r ends
Gate: gate_k3r8vb, asked again
Node: node_p7xk3r (codex)
Goal: goal_q4m8tz
"Add retry logic to the payments
client"
Expires: 10:33, then denied

node_p7xk3r's scope changed at 09:35,
so Grapple asks again. The 09:33
message no longer works.

Quote-reply with one of:
approve V6NRDB
deny V6NRDB

agent wrote:
"I need the enum definitions in
ledger-schema to check which payment
states the retry change treats as
retryable."
```

The gate keeps its 10:33 expiry, so asking again never extends how long a gate stays open.

```text
You, 09:37, quote-replying to Grapple bot 09:36
approve V6NRDB
```

```text
Grapple bot, 09:37, quote-replying to You 09:37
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

## 6. Resolved at the Mac

If the person approves, narrows, or denies `gate_k3r8vb` at the Mac instead (FR-GT-2), Grapple sends a `Gate approved at the Mac` or `Gate denied at the Mac` note that quotes the 09:33 message, in the same form as the note in [04-high-risk-gate.md](04-high-risk-gate.md#4-the-host-approves). A narrowed approval shows the narrowed grant on its `Grant:` line.
