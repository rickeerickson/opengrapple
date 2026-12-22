# 06. A high-risk gate, approved or denied at the host with Touch ID

- Flow: F6 High-risk gate
- Requirements: FR-GT-7, FR-CLI-3, FR-CLI-7, SR-1, FR-RN-3, FR-RN-5, FR-GC-3, ADR-009, ADR-023, TM-16
- Phone side: [../signal/04-high-risk-gate.md](../signal/04-high-risk-gate.md)

At 10:07 `node_v5bn6e` requests egress to `sandbox.paylink.test:443` and waits. Egress beyond the default scope is high risk, so in local mode only this Mac approves it, with a Touch ID signature (FR-GT-7). The person declared this host as trusted at setup. Without that, Grapple would refuse the request outright (ADR-023, see [10-errors.md](10-errors.md#15-an-undeclared-host-refused-even-with-touch-id-1631)). Signal shows the gate and accepts only `deny`. The person approves at 10:21. A separate session shows the deny path instead.

Before every Touch ID prompt, the CLI prints the grant in Grapple's own text, and the dialog's reason names the same gate and grant (TM-16).

## 1. See the gate, 10:21

```text
$ grapple gates
GATE         RISK  GRANT                            NODE         GOAL         REQUESTED  EXPIRES  DECIDE WITH
gate_m6t2xh  high  egress sandbox.paylink.test:443  node_v5bn6e  goal_q4m8tz  10:07      11:07    this Mac with Touch ID. Signal can only deny.

1 pending gate. Details: grapple gates gate_m6t2xh
```

```text
$ grapple gates gate_m6t2xh
gate_m6t2xh  pending  high risk
Grant          egress sandbox.paylink.test:443
Goes to        node_v5bn6e and its future children, until node_v5bn6e ends
Why high risk  egress beyond the default scope. The node could send workspace data to this host.
Host trust     declared trusted by you on 2026-12-20
Node           node_v5bn6e, claude on claude-main, waiting since 10:07
Goal           goal_q4m8tz  "Add retry logic to the payments client"
Scope          asked against v1. Approving makes v2.
Requested      10:07
Expires        11:07, then it resolves as denied
Decide here    grapple approve gate_m6t2xh, or grapple deny gate_m6t2xh. Both need Touch ID.
               Approve a narrower grant with --node-only or --for.
Signal         sent to +1 555 0142 at 10:07. It accepts deny only. A reply "approve" at 10:09 was refused.

reason, agent wrote:
"The retry tests call the PayLink sandbox API at sandbox.paylink.test. Without egress to it they cannot run, and the change ships untested against PayLink."
```

```text
$ grapple gates --json
{
  "gates": [
    {
      "id": "gate_m6t2xh",
      "goal": "goal_q4m8tz",
      "node": "node_v5bn6e",
      "state": "pending",
      "kind": "capability",
      "grant": {"egress": {"host": "sandbox.paylink.test", "port": 443}},
      "attaches_to": "node_and_future_children",
      "risk": "high",
      "risk_reasons": ["egress beyond the default scope"],
      "host_trust": {"declared": true, "declared_at": "2026-12-20T17:52:40-08:00"},
      "decide_with": ["cli-touch-id"],
      "signal": {"sent_at": "2026-12-21T10:07:33-08:00", "accepts": ["deny"]},
      "scope_version": 1,
      "requested_at": "2026-12-21T10:07:31-08:00",
      "expires_at": "2026-12-21T11:07:31-08:00",
      "reason": {
        "text": "The retry tests call the PayLink sandbox API at sandbox.paylink.test. Without egress to it they cannot run, and the change ships untested against PayLink.",
        "untrusted": true
      },
      "decision": null
    }
  ],
  "next_cursor": null
}
```

In server mode the same resource lists `"web-passkey"` in `decide_with` as well (FR-MB-5).

## 2. Approve with Touch ID

```text
$ grapple approve gate_m6t2xh
You are approving a high-risk grant.

Grant          egress sandbox.paylink.test:443
Goes to        node_v5bn6e and its future children, until node_v5bn6e ends
Why high risk  egress beyond the default scope. The node could send workspace data to this host.
Host trust     declared trusted by you on 2026-12-20
Node           node_v5bn6e, claude on claude-main, waiting since 10:07
Goal           goal_q4m8tz  "Add retry logic to the payments client"
Scope          v1 becomes v2

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to approve gate_m6t2xh: egress sandbox.paylink.test:443 for node_v5bn6e and its future children." You touch the sensor.]
Approved gate_m6t2xh at 10:21. Signed with your Touch ID key.
node_v5bn6e is at scope v2. Resume queued as run_h6k2r9, with egress to sandbox.paylink.test:443.
Signal: sent "Gate approved at the Mac" to +1 555 0142. The gate's deny code no longer works.
Follow it: grapple logs -f node_v5bn6e
```

Exit status 0. The new run's launch scope goes beyond the default scope, which FR-RN-3 allows only with a signed host approval. This signature is that approval, and the run's `explain` check names it.

```text
$ grapple logs node_v5bn6e --since 10:07 --until 10:25 --type egress,gate,scope,signal,resume,run,node
TIME      SOURCE    NODE         EVENT               DETAIL
10:07:12  workcell  node_v5bn6e  egress.denied       run_g3w6y1 tried sandbox.paylink.test:443. It isn't in the run's allowlist.
10:07:31  grapple   node_v5bn6e  gate.requested      gate_m6t2xh. Egress sandbox.paylink.test:443. High risk, egress beyond the default scope. Against scope v1. Expires 11:07.
                                                     reason, agent wrote:
                                                     "The retry tests call the PayLink sandbox API at sandbox.paylink.test. Without egress to it they cannot run, and the change ships untested against PayLink."
10:07:33  grapple   node_v5bn6e  signal.sent         High-risk gate message for gate_m6t2xh to +1 555 0142. Accepts deny only. Reply code stored as a hash.
10:07:35  grapple   node_v5bn6e  node.waiting        On gate_m6t2xh. Checkpoint recorded. Grapple told the agent to end its turn.
                                                     checkpoint, agent wrote:
                                                     "Retry tests are ready in client/paylink_sandbox_test.go. Waiting on egress to sandbox.paylink.test:443 to run them."
10:07:49  grapple   node_v5bn6e  run.exited          run_g3w6y1, exit status 0 after its turn ended. Bundle and transcript pulled. claude-main has 0 of 2 in use.
10:07:50  grapple   node_v5bn6e  run.checked         workcell verify after the run stopped passed. Audit log intact.
10:09:02  grapple   node_v5bn6e  signal.received     Quote-reply "approve" from +1 555 0142, device 1, pinned key. Refused, since Signal can't approve a high-risk grant. Code not spent.
10:09:03  grapple   node_v5bn6e  signal.sent         "Not accepted" answer to +1 555 0142.
10:21:14  grapple   node_v5bn6e  gate.decided        gate_m6t2xh approved by you (uid 501) at the CLI. Touch ID signature verified. Scope v1 still current.
10:21:14  grapple   node_v5bn6e  scope.changed       v1 becomes v2. Adds egress sandbox.paylink.test:443, for node_v5bn6e and its future children.
10:21:14  grapple   node_v5bn6e  node.pending        Every blocker resolved. Resume queued as run_h6k2r9.
10:21:15  grapple   node_v5bn6e  resume.planned      Native resume of the session from run_g3w6y1. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_g3w6y1 wrote a bundle. gate_m6t2xh's decision goes in as a new message.
10:21:15  grapple   node_v5bn6e  signal.sent         "Gate approved at the Mac" to +1 555 0142.
10:21:16  grapple   node_v5bn6e  run.launching       run_h6k2r9. Clone of payments with node_v5bn6e's bundle from run_g3w6y1. Scope v2.
10:21:17  grapple   node_v5bn6e  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.anthropic.com:443 and sandbox.paylink.test:443, one secret binding (anthropic), the run's own policy file. sandbox.paylink.test:443 is in scope v2, approved by you at 10:21 with Touch ID.
10:21:18  grapple   node_v5bn6e  run.started         Session running. Account claude-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
10:21:19  grapple   node_v5bn6e  node.running        run_h6k2r9 on mac, with egress to sandbox.paylink.test:443. claude-main has 1 of 2 in use.
10:21:19  grapple   node_v5bn6e  run.checked         workcell verify passed on the live session. Audit log intact.
10:21:20  grapple   node_v5bn6e  run.prompt_sent     Resume message sent on stdin, with gate_m6t2xh approved.
10:24:10  grapple   node_v5bn6e  signal.received     Quote-reply "deny" from +1 555 0142, device 1, pinned key. Refused, since gate_m6t2xh closed at 10:21.
10:24:11  grapple   node_v5bn6e  signal.sent         "Not accepted" answer to +1 555 0142.
```

The 10:24 reply is the late deny in the Signal mockup. A decision applies only while its gate is pending (FR-GC-3).

## 3. Alternate path: deny with Touch ID, 10:21

Instead of approving, the person denies and tells the node what to use instead. A deny at the CLI needs Touch ID too (FR-CLI-3). The reason is the person's own text, so Grapple shows it plainly and passes it to the node.

```text
$ grapple deny gate_m6t2xh --reason "Use the recorded PayLink responses in testdata/paylink instead."
You are denying a high-risk grant.

Grant          egress sandbox.paylink.test:443
Goes to        node_v5bn6e and its future children, until node_v5bn6e ends
Node           node_v5bn6e, claude on claude-main, waiting since 10:07
Goal           goal_q4m8tz  "Add retry logic to the payments client"
Scope          stays at v1
Your reason    "Use the recorded PayLink responses in testdata/paylink instead."

Touch ID signs this decision and nothing else.
[Touch ID dialog: "grapple is trying to deny gate_m6t2xh: egress sandbox.paylink.test:443 for node_v5bn6e." You touch the sensor.]
Denied gate_m6t2xh at 10:21. Signed with your Touch ID key.
node_v5bn6e stays at scope v1. Resume queued as run_z3n6hc, with the denial and your reason.
Signal: sent "Gate denied at the Mac" to +1 555 0142. The gate's deny code no longer works.
Follow it: grapple logs -f node_v5bn6e
```

Exit status 0. The node resumes with its default scope, so its new run needs no signed approval.

```text
$ grapple logs node_v5bn6e --since 10:21 --until 10:22
TIME      SOURCE    NODE         EVENT               DETAIL
10:21:14  grapple   node_v5bn6e  gate.decided        gate_m6t2xh denied by you (uid 501) at the CLI. Touch ID signature verified. Reason: "Use the recorded PayLink responses in testdata/paylink instead."
10:21:14  grapple   node_v5bn6e  node.pending        Every blocker resolved. Resume queued as run_z3n6hc.
10:21:15  grapple   node_v5bn6e  resume.planned      Native resume of the session from run_g3w6y1. Its transcript matches the recorded stream, the node has no untrusted label, claude 2.1.318 wrote it, and run_g3w6y1 wrote a bundle. The denial and your reason go in as a new message.
10:21:15  grapple   node_v5bn6e  signal.sent         "Gate denied at the Mac" to +1 555 0142.
10:21:16  grapple   node_v5bn6e  run.launching       run_z3n6hc. Clone of payments with node_v5bn6e's bundle from run_g3w6y1. Scope v1.
10:21:17  grapple   node_v5bn6e  run.checked         workcell explain passed. Copy workspace, cache grapple-tools read-only, egress api.anthropic.com:443, one secret binding (anthropic), the run's own policy file.
10:21:18  grapple   node_v5bn6e  run.started         Session running. Account claude-main, API key through one [[secret]] binding. The guest holds a placeholder. Scope as started is unconfirmed, since Workcell records no launch summary.
10:21:19  grapple   node_v5bn6e  node.running        run_z3n6hc on mac. claude-main has 1 of 2 in use.
10:21:19  grapple   node_v5bn6e  run.checked         workcell verify passed on the live session. Audit log intact.
10:21:20  grapple   node_v5bn6e  run.prompt_sent     Resume message sent on stdin, with gate_m6t2xh denied and your reason.

Hidden: 2 tool.called and 1 usage.reported events. Show them with --all.
```
