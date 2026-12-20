# Grapple web prototype

- Status: Draft, for the Phase 2 tests
- Updated: 2026-12-20
- Related: [UX mockups](../README.md), [plan.md](../../plan.md#phase-2-ux-mockup-and-testing), [requirements.md](../../requirements.md)

A clickable prototype of the server-mode client, built as static pages with canned data. It tests the client's UX before anything is built, and it feeds ADR-010, which picks the client's form (a PWA by default). It is a design document, not a spec.

## How to open it

- Open `index.html` from disk in a desktop browser. No server, build step, or network is needed.
- For a phone, serve the folder from the Mac on its Tailscale address only, e.g. `python3 -m http.server 8000 --bind "$(tailscale ip -4)"` in this folder, and open that address and port on the phone. Stop the server when the test ends. The pages hold only canned data.
- Use Chrome or Safari. Firefox treats each `file://` page as its own origin, so the offline setting does not carry between pages there. The prototype also passes the offline flag in each link, so it works, but test offline in Chrome or Safari first.
- The inbox, node, and gate pages are built for 390 px wide. The graph pages work from tablet to desktop width.

## The moment it shows

Goal 1, `goal_q4m8tz`, at 10:12 on Monday 2026-12-21, in server mode (see [canned data](../README.md#canned-data)).

- `node_h2c9wd` is waiting on a child.
- `node_p7xk3r` completed on `linux-1`.
- `node_v5bn6e` is waiting on `gate_m6t2xh`, a high-risk gate for egress to `sandbox.paylink.test:443`.
- Goal 3 completed and goal 4 ended `killed` the day before.

The clock stays at 10:12. Actions lead to result pages timed 10:13. Those pages do not change the other pages.

### Data added for this moment

The canned data gives final usage only. These values at 10:12 are new, and they sum to the goal's totals shown on the goal page.

| Node | Turns | Tool calls | Tokens in | Tokens out | Cost |
| --- | --- | --- | --- | --- | --- |
| `node_h2c9wd` | 18 | 96 | 1,620,000 | 38,900 | $2.71 |
| `node_p7xk3r` | 9 | 61 | 812,000 | 14,200 | not reported |
| `node_v5bn6e` | 3 | 9 | 118,000 | 2,400 | $0.24 |

Other additions:

- Log lines and the text in each "agent wrote" block.
- The IDs `goal_d6n3pv`, `node_f3x6bt`, and `run_s2h4n7` on the goal-started page.
- A 10:13 time on result pages.

## Pages

| Page | Shows | Covers |
| --- | --- | --- |
| `index.html` | Inbox: gates, questions, failures, running and ended goals | FR-MB-1 |
| `notification.html` | A mock Web Push on a lock screen, linked to the gate | FR-MB-2 |
| `goal.html` | Goal summary, graph, node list, budget, goal stop | FR-MB-6, FR-GR-9, FR-OB-2 |
| `graph.html` | Full graph, wide layout | FR-MB-6 |
| `node-h2c9wd.html`, `node-p7xk3r.html`, `node-v5bn6e.html` | Focused node: state, parent, children, log, usage, caps, stop | FR-MB-3, FR-OB-2, FR-GC-5, FR-GR-9 |
| `gate-m6t2xh.html` | High-risk gate: full grant, approve with passkey, approve narrower, deny | FR-MB-5, FR-GT-7, FR-GT-3 |
| `gate-k3r8vb.html` | The approved low-risk gate, read-only | FR-GT-2 |
| `gate-k3r8vb-replay.html` | The same gate as it looked at 09:33, with one-tap approval | FR-GT-2 |
| `start.html`, `started.html` | Goal start from free text or a saved template | FR-MB-4 |
| `result-approved*.html`, `result-denied.html` | Outcomes of gate decisions | FR-MB-5 |
| `stop-*.html`, `stopped-*.html` | Subtree stop confirmation and outcome | FR-MB-5, FR-GR-5, FR-LC-1 |
| `goal-r8y4nc.html`, `goal-t3v7hb.html` | Ended goals | FR-MB-1, FR-LC-1 |

Every page has a "Simulate offline" toggle in the footer, which covers FR-MB-7. FR-MB-8 (Tailscale and HTTPS) is a network property, so no page shows it.

## Click paths

### Inbox

1. Open `index.html`.
2. Read the gate card under "Needs you", the running goal, and the ended goals.

### Node view

1. From the inbox, open the goal card, then a node in the node list.
2. Read the parent, children, log, usage, and caps. Open `node_v5bn6e` to see the waiting gate.

### Graph view

1. From the goal page, open "Open the full graph", or use "Graph" in the header.
2. Open it at tablet and desktop width. Select a node box to open that node.

### Goal start

1. From the inbox, select "Start a goal".
2. Type a task, or pick a saved template to fill the box.
3. Select "Start goal" to reach the started page.

### High-risk approval

1. Open `notification.html` and tap the notification, or select the gate card in the inbox.
2. Read the grant and the agent's reason.
3. Select "Approve with passkey", then "Use passkey" in the simulated sheet. This reaches the approved page.
4. For a narrower scope, select "Approve with narrower scope", choose a scope, continue to the passkey sheet, and confirm.
5. To deny, select "Deny". No passkey is needed.
6. For a low-risk approval, open `gate-k3r8vb.html`, then the replay link. "Approve" needs no passkey.

### Subtree stop

1. Open `node_h2c9wd` and select "Stop this node and its subtree", or select "Stop the goal" on the goal page.
2. Read the list of nodes that will stop, and the nodes not affected.
3. Select "Stop 2 nodes".
4. For a smaller subtree, repeat from `node_v5bn6e`.

### Offline

1. On any page, tick "Simulate offline" in the footer.
2. Walk the inbox, a node, the graph, and the gate. A banner shows the last sync time (10:12). Stop, approve, deny, and start controls are disabled.
3. Untick the box to return online.

## Rules the prototype follows

- Usage, cost, and budget numbers carry a "reported" tag.
- Agent text appears only in a dashed block labeled "agent wrote". One block ends with `[cut]`, as FR-GC-5 requires.
- Grapple's own text, such as a grant, is never cut.
- Signal reply codes never appear.
- High-risk gates show the full grant before the passkey step. The passkey sheet is a styled dialog and makes no WebAuthn call.
- The prototype loads no network resource, font, or image.

## What it does not show

- Question gates. The canned moment has none, so the inbox shows an empty list.
- Failures. The canned moment has none either, so the inbox shows an empty list.
- A live stream. The log is canned, and the stream status line says so.
- A real passkey prompt, Web Push delivery, or service worker caching. Those depend on ADR-010.

## Open questions

- Does the inbox order help? It lists gates first, then running goals, then ended goals, then resolved gates.
- Is the gate page's order right? It shows the grant in full, then the agent's reason. Does the reason help or tempt a quick approval?
- Do the two narrowing options (this node only, 30 minutes) match how you would narrow a grant?
- Does the stop confirmation show enough? It lists nodes that stop and nodes not affected, but not the work they did.
- Is the graph enough on a phone with sideways scrolling, or does the phone need the node list alone?
- Does the offline banner make clear that no approvals or stops are possible, and when the data was last synced?
- Should the push text name the node and host, or only say that a gate needs you?
