# 05. A low-risk gate, seen and narrowed at the host

- Flow: F5 Low-risk gate
- Requirements: FR-GT-1, FR-GT-2, FR-GT-3, FR-GC-3, FR-CLI-3, FR-CLI-7, ADR-009, ADR-022
- Phone side: [../signal/03-low-risk-gate.md](../signal/03-low-risk-gate.md)

At 09:33 `node_p7xk3r` requests `repo.read` on `ledger-schema` and waits. A read of a repo the person declared as their own is low risk, so Signal can approve it (ADR-009). In the main flow the person approves from the phone at 09:36. Two alternate paths follow. In one the person approves a narrower grant at the Mac. In the other, the Signal mockup's variant, the person narrows the node's scope while the gate is open.

## 1. See the gate at the Mac, 09:34

```text
$ grapple gates
GATE         RISK  GRANT                       NODE         GOAL         REQUESTED  EXPIRES  DECIDE WITH
gate_k3r8vb  low   repo.read on ledger-schema  node_p7xk3r  goal_q4m8tz  09:33      10:33    this Mac or Signal

1 pending gate. Details: grapple gates gate_k3r8vb
```

```text
$ grapple gates gate_k3r8vb
gate_k3r8vb  pending  low risk
Grant         repo.read on ledger-schema
Goes to       node_p7xk3r and its future children, until node_p7xk3r ends
Why low risk  ledger-schema is a repo you declared as your own. Read only. No network and no untrusted content.
Node          node_p7xk3r, codex on codex-main, waiting since 09:33
Goal          goal_q4m8tz  "Add retry logic to the payments client"
Scope         asked against v1. Approving makes v2.
Requested     09:33
Expires       10:33, then it resolves as denied
Decide here   grapple approve gate_k3r8vb, or grapple deny gate_k3r8vb. Both need Touch ID.
              Approve a narrower grant with --path, --node-only, or --for.
Signal        sent to +1 555 0142 at 09:33. It accepts approve or deny.

reason, agent wrote:
"I need the enum definitions in ledger-schema to check which payment states the retry change treats as retryable."
```

`--json` prints the API's gate list. The agent's reason comes back as the harness wrote it, marked untrusted, and every client cleans it before display (FR-GC-5).

```text
$ grapple gates --json
{
  "gates": [
    {
      "id": "gate_k3r8vb",
      "goal": "goal_q4m8tz",
      "node": "node_p7xk3r",
      "state": "pending",
      "kind": "capability",
      "grant": {"capability": "repo.read", "resource": "ledger-schema"},
      "attaches_to": "node_and_future_children",
      "risk": "low",
      "risk_reasons": [],
      "decide_with": ["cli-touch-id", "signal"],
      "signal": {"sent_at": "2026-12-21T09:33:42-08:00", "accepts": ["approve", "deny"]},
      "scope_version": 1,
      "requested_at": "2026-12-21T09:33:40-08:00",
      "expires_at": "2026-12-21T10:33:40-08:00",
      "reason": {
        "text": "I need the enum definitions in ledger-schema to check which payment states the retry change treats as retryable.",
        "untrusted": true
      },
      "decision": null
    }
  ],
  "next_cursor": null
}
```

## 2. Main path: approved from the phone, 09:37

The person quote-replied `approve` at 09:36. At 09:37 the Mac shows the result. The log never shows the reply code.

```text
$ grapple gates --all --since 09:00
GATE         RISK  GRANT                       NODE         STATE     REQUESTED  RESOLVED  BY
gate_k3r8vb  low   repo.read on ledger-schema  node_p7xk3r  approved  09:33      09:36     Signal, +1 555 0142, device 1

0 pending gates.
```

```text
$ grapple logs node_p7xk3r --type gate,scope,signal,resume --until 09:37
TIME      SOURCE    NODE         EVENT               DETAIL
09:33:40  grapple   node_p7xk3r  gate.requested      gate_k3r8vb. repo.read on ledger-schema. Low risk. Against scope v1. Expires 10:33.
                                                     reason, agent wrote:
                                                     "I need the enum definitions in ledger-schema to check which payment states the retry change treats as retryable."
09:33:42  grapple   node_p7xk3r  signal.sent         Low-risk gate message for gate_k3r8vb to +1 555 0142. Accepts approve or deny. Reply code stored as a hash.
09:36:11  grapple   node_p7xk3r  signal.received     Quote-reply "approve" from +1 555 0142, device 1, pinned key. Code matched the gate_k3r8vb message. Accepted.
09:36:12  grapple   node_p7xk3r  gate.decided        gate_k3r8vb approved over Signal. Scope v1 still current.
09:36:12  grapple   node_p7xk3r  scope.changed       v1 becomes v2. Adds repo.read on ledger-schema, for node_p7xk3r and its future children.
09:36:13  grapple   node_p7xk3r  resume.planned      Handoff, because the codex adapter doesn't declare session resume. The handoff holds the task, scope v2, the 09:33 checkpoint, gate_k3r8vb approved, and the work in run_e4j7q2's bundle.
09:36:13  grapple   node_p7xk3r  signal.sent         "Approved" answer to +1 555 0142.
```

```text
$ grapple logs node_p7xk3r --json --type gate,scope --until 09:37
{"seq":309,"id":"event_tcbbg8","time":"2026-12-21T09:33:40-08:00","observed_at":"2026-12-21T09:33:40-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_p7xk3r","run":"run_e4j7q2","actor":{"kind":"node","node":"node_p7xk3r"},"source":"grapple","type":"gate.requested","schema":1,"data":{"gate":"gate_k3r8vb","grant":{"capability":"repo.read","resource":"ledger-schema"},"attaches_to":"node_and_future_children","risk":"low","scope_version":1,"digest":"sha256:8b0e7153bf7c3706d85c524e440066559a6656c90bd5482a90a29b9fa5ff5180","expires_at":"2026-12-21T10:33:40-08:00","reason":{"text":"I need the enum definitions in ledger-schema to check which payment states the retry change treats as retryable.","untrusted":true}}}
{"seq":318,"id":"event_hxa4rm","time":"2026-12-21T09:36:12-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_p7xk3r","actor":{"kind":"person","channel":"signal","number":"+15550142","device":1,"key":"pinned"},"source":"grapple","type":"gate.decided","schema":1,"data":{"gate":"gate_k3r8vb","decision":"approve","narrowed":false,"scope_version":1,"digest":"sha256:8b0e7153bf7c3706d85c524e440066559a6656c90bd5482a90a29b9fa5ff5180","proof":{"kind":"signal-reply","code_hash":"sha256:bc0dbc0e15637ebb8e3b91d26ab4a829a95249f512c17b8ed411fa644d35db41"}}}
{"seq":319,"id":"event_rw6gth","time":"2026-12-21T09:36:12-08:00","tenant":"tenant_a2e7kw","workspace":"workspace_b5n8qd","goal":"goal_q4m8tz","node":"node_p7xk3r","actor":{"kind":"grapple"},"source":"grapple","type":"scope.changed","schema":1,"data":{"from_version":1,"to_version":2,"added":[{"capability":"repo.read","resource":"ledger-schema","attaches_to":"node_and_future_children"}],"removed":[],"cause":{"gate":"gate_k3r8vb"}}}
```

A `gate.requested` event comes from the node's MCP call, so its actor is the node. Grapple records the call itself, so its source is `grapple`. Only what the harness stream reports is `harness-reported`.

## 3. Alternate path: approve a narrower grant at the Mac, 09:36

Instead of the phone, the person approves at the Mac and narrows the grant to the proto files, for this node only (FR-GT-2). Every CLI decision needs Touch ID, low risk included (FR-CLI-3).

```text
$ grapple approve gate_k3r8vb --path proto/ledger/ --node-only
You are approving a low-risk grant, narrowed.

Requested     repo.read on ledger-schema, for node_p7xk3r and its future children
You approve   repo.read on ledger-schema, paths under proto/ledger/ only, for node_p7xk3r only
Why low risk  ledger-schema is a repo you declared as your own. Read only. No network and no untrusted content.
Node          node_p7xk3r, codex on codex-main, waiting since 09:33
Goal          goal_q4m8tz  "Add retry logic to the payments client"
Scope         v1 becomes v2

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to approve gate_k3r8vb, narrowed: repo.read on ledger-schema, proto/ledger/ only, for node_p7xk3r only." You touch the sensor.]
Approved gate_k3r8vb at 09:36, narrowed. Signed with your Touch ID key.
node_p7xk3r is at scope v2. Resume queued as run_f9n5t8.
Signal: sent "Gate approved at the Mac" to +1 555 0142. The gate's reply code no longer works.
Follow it: grapple logs -f node_p7xk3r
```

Exit status 0. `--path` and `--node-only` can only narrow. A flag that would widen the grant, e.g. `--path` on an egress grant, is a usage error with exit status 2.

## 4. Alternate path: the node's scope changes while the gate is open

This is the CLI side of the variant in [../signal/03-low-risk-gate.md](../signal/03-low-risk-gate.md#5-variant-the-nodes-scope-changes-and-grapple-asks-again). At 09:35 the person moves `node_p7xk3r`'s deadline earlier. Narrowing needs no Touch ID, since it can only take scope away, like a kill.

```text
$ grapple narrow node_p7xk3r --deadline 11:30
node_p7xk3r  waiting on gate_k3r8vb
Deadline   17:14 becomes 11:30
Scope      v1 becomes v2
Applies    when node_p7xk3r resumes in its next run
Gates      gate_k3r8vb was asked against v1. A decision on it now is stale, and Grapple asks again.
```

The 09:36 Signal approval arrives against v1, so Grapple records it as stale and asks again. The person approves the new message at 09:37.

```text
$ grapple logs node_p7xk3r --type gate,scope,signal --since 09:35 --until 09:38
TIME      SOURCE    NODE         EVENT               DETAIL
09:35:20  grapple   node_p7xk3r  scope.changed       v1 becomes v2. Narrowed by you (uid 501) at the CLI. Deadline 17:14 becomes 11:30.
09:36:11  grapple   node_p7xk3r  signal.received     Quote-reply "approve" from +1 555 0142, device 1, pinned key. Code matched the gate_k3r8vb message. Refused as stale.
09:36:11  grapple   node_p7xk3r  gate.stale          gate_k3r8vb approval was asked against v1. The node is at v2. Asked again against v2.
09:36:12  grapple   node_p7xk3r  signal.sent         "Not accepted" answer to +1 555 0142.
09:36:12  grapple   node_p7xk3r  signal.sent         Low-risk gate message for gate_k3r8vb, asked again. Accepts approve or deny. Reply code stored as a hash.
09:37:05  grapple   node_p7xk3r  signal.received     Quote-reply "approve" from +1 555 0142, device 1, pinned key. Code matched the second gate_k3r8vb message. Accepted.
09:37:05  grapple   node_p7xk3r  gate.decided        gate_k3r8vb approved over Signal. Scope v2 still current.
09:37:05  grapple   node_p7xk3r  scope.changed       v2 becomes v3. Adds repo.read on ledger-schema, for node_p7xk3r and its future children.
09:37:06  grapple   node_p7xk3r  signal.sent         "Approved" answer to +1 555 0142.
```

The gate keeps its 10:33 expiry when Grapple asks again. A stale decision at the CLI looks like this too, shown in [10-errors.md](10-errors.md#8-a-stale-decision).
