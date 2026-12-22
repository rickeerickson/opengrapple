# Grapple UX mockups

- Status: Draft, for the Phase 2 tests
- Updated: 2026-12-22
- Related: [plan.md](../plan.md#phase-2-ux-mockup-and-testing), [requirements.md](../requirements.md), [ADR-019](../adr/019-deployment-modes-and-api.md), [ADR-015](../adr/015-phone-gate-channel.md)

These mockups show how the person starts, watches, steers, and stops work before any engine code exists. They are design documents, not specs. Where a mockup and a requirement disagree, the requirement wins until a test note changes it.

## Layout

| Folder | Holds | Mode |
| --- | --- | --- |
| [cli/](cli/) | Scripted CLI sessions with exact output | Local mode, and server mode through the same API |
| [signal/](signal/) | Signal messages from the bot and the person's replies | Both modes |
| [web/](web/) | A clickable mobile/web prototype, as static pages with canned data | Server mode (Phase 5) |
| [tests/](tests/) | The test protocol, the note template, and one note per flow once the person runs it | Both modes |
| [api-coverage.md](api-coverage.md) | The API resources each mocked command and screen needs | Both modes |

## Conventions

- **Exact text.** A mockup shows every line Grapple prints or sends. Nothing is elided with "..." unless the line says what was cut and why.
- **Grapple's text and agent text.** Grapple's own text is plain. Text an agent wrote appears only inside a block labeled `agent wrote:`, cleaned and cut per FR-GC-5, and a cut ends with `[cut]`. Grapple never cuts its own text, such as a grant or a command.
- **Harness-reported numbers.** Usage, cost, and tool calls come from the harness, so every view marks them as reported (FR-OB-2, ADR-003). The CLI uses the column or field label `reported`, and the web client uses a "reported" tag.
- **Times.** Local time on the Mac, 24-hour clock. The scenario runs on Monday 2026-12-21.
- **IDs.** A type prefix and six lowercase characters from Crockford's base32 alphabet, which has the digits and the letters without `i`, `l`, `o`, and `u`, e.g. `goal_q4m8tz`. Views show the full ID, and any unique prefix of at least 4 characters after the underscore works as input.
- **Signal reply codes.** Six characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`, with no `0`, `O`, `1`, `I`, or `L`. Replies are case-insensitive. The event log stores only a code's hash (ADR-003), so CLI and web views never show a code.
- **Exit codes.** 0 for success, 1 for a runtime failure, and 2 for a usage error (FR-CLI-7).
- **Product text style.** No em dashes, no emoji, straight quotes, and short sentences, in the product's own text as in these docs.
- **People.** Mockups name no real person. The person's macOS user is `you`, and the daemon's user is `_grapple`.

## Canned data

Every mockup uses this data, so the CLI, Signal, and web views of one moment agree. A mockup may add IDs for its own error cases, as long as they don't reuse an ID below.

### Setup

| Item | Value |
| --- | --- |
| Workcell | v2.0.0, built from source (ADR-020) |
| Repos the person declares as their own | `~/src/payments` and `~/src/ledger-schema`. Grapple's host-owned copies are named `payments` and `ledger-schema`. |
| Hosts the person declares as trusted | `sandbox.paylink.test:443` (ADR-023) |
| Accounts | `claude-main` (harness `claude`, API key, concurrency cap 2) and `codex-main` (harness `codex`, API key, concurrency cap 1) |
| Signal bot number | +1 555 0100 |
| Approver's Signal number | +1 555 0142, primary device pinned at setup on 2026-12-20 |
| Touch ID key | Enrolled at setup on 2026-12-20 |
| Runners | `mac` in local mode. In server mode, `mac` and `linux-1`, a Linux runner with labels `linux`, `codex`. |
| Default budget per goal | 120 turns, 8,000,000 tokens, 600 tool calls, with a cap per node of 40 turns, 3,000,000 tokens, and 250 tool calls |
| Default deadline | 8 hours after the goal starts |

### Goal 1: retry logic (the main flow)

`goal_q4m8tz`, "Add retry logic to the payments client", on repo `payments` from `main`, deadline 17:14.

| Node | Parent | Harness and account | Task | Runs |
| --- | --- | --- | --- | --- |
| `node_h2c9wd` | none (root) | claude, `claude-main` | Add retry logic to the payments client | `run_a1f3k9`, `run_c8d2m4`, `run_d5h8p6` |
| `node_p7xk3r` | `node_h2c9wd` | codex, `codex-main` | Review the retry change for correctness and missing tests | `run_e4j7q2`, `run_f9n5t8` |
| `node_v5bn6e` | `node_h2c9wd` | claude, `claude-main` | Run the retry tests against the PayLink sandbox API | `run_g3w6y1`, `run_h6k2r9` |

| Gate | Node | Grant | Risk | Resolved |
| --- | --- | --- | --- | --- |
| `gate_k3r8vb` | `node_p7xk3r` | `repo.read` on `ledger-schema` | Low | Approved over Signal at 09:36 |
| `gate_m6t2xh` | `node_v5bn6e` | egress `sandbox.paylink.test:443` | High (egress beyond the default scope, to a declared host) | Approved at the host CLI with Touch ID at 10:21. One CLI transcript shows the deny path instead. |

| Time | Event |
| --- | --- |
| 09:14 | `grapple run --agent claude --repo ~/src/payments "Add retry logic to the payments client"`. Grapple checks `workcell explain`, starts `run_a1f3k9`, holds the prompt until `workcell verify` passes, then sends it. Signal sends the start notice with code `KTR4MW`. |
| 09:31 | `node_h2c9wd` spawns `node_p7xk3r` and calls `wait`. Its run exits and `node_h2c9wd` is `waiting` on one child. |
| 09:32 | `node_p7xk3r` starts in `run_e4j7q2`. |
| 09:33 | `node_p7xk3r` requests `repo.read` on `ledger-schema` and calls `wait`. Signal sends the low-risk gate with code `HX7PQD`. |
| 09:36 | The person quote-replies `approve HX7PQD` from the phone. `node_p7xk3r` resumes in `run_f9n5t8` with the grant. |
| 09:52 | `node_p7xk3r` reports its result (two findings) and completes. `node_h2c9wd` resumes natively in `run_c8d2m4`. |
| 10:05 | `node_h2c9wd` spawns `node_v5bn6e` and calls `wait`. `node_v5bn6e` starts in `run_g3w6y1`. |
| 10:07 | `node_v5bn6e` requests egress `sandbox.paylink.test:443` and calls `wait`. Signal shows the high-risk gate with code `QM6WTE`, which accepts only `deny`. |
| 10:21 | At the Mac, `grapple gates`, then `grapple approve gate_m6t2xh` with Touch ID. `node_v5bn6e` resumes in `run_h6k2r9` with the new egress host. |
| 10:48 | `node_v5bn6e` completes. `node_h2c9wd` resumes in `run_d5h8p6`. |
| 11:02 | `node_h2c9wd` completes, and the goal completes. Signal sends the end notice. |
| 11:10 | `grapple import goal_q4m8tz` fetches each node's latest bundle into `refs/grapple/q4m8tz/<node>` in `payments` and flags `.github/workflows/ci.yml` and `CLAUDE.md`. |

Final usage, all harness-reported:

| Node | Turns | Tool calls | Tokens in | Tokens out | Cost |
| --- | --- | --- | --- | --- | --- |
| `node_h2c9wd` | 27 | 143 | 2,410,000 | 58,300 | $4.12 |
| `node_p7xk3r` | 9 | 61 | 812,000 | 14,200 | not reported |
| `node_v5bn6e` | 6 | 22 | 301,000 | 6,100 | $0.61 |
| Goal total | 42 | 226 | 3,523,000 | 78,600 | $4.73 for the nodes that reported one |

### Goal 2: a review run

`goal_w2z5ra`, "Review refs/grapple/q4m8tz/node_h2c9wd for correctness", one Codex node `node_j8f4hv` in `run_k7s3d5`, 11:20 to 11:41, repo `payments` from that ref. It shows a second harness on the imported work.

### Goal 3: a usage limit and a restart

`goal_r8y4nc`, "Rename the ledger enum values to past tense", on `ledger-schema`, one Claude node `node_b6q2zs`.

| Time | Event |
| --- | --- |
| 13:02 | Starts in `run_j2k7v4`. Signal start notice with code `ZP3NVC`. |
| 13:40 | `claude-main` reports a usage limit that resets at 14:05. Grapple stops the run, holds every new run on `claude-main`, and moves `node_b6q2zs` to `waiting` on the account hold. Signal sends a usage-limit notice. |
| 14:05 | The hold lifts. `node_b6q2zs` resumes from a handoff with a digest in `run_m3t8w2`, because it wrote no checkpoint. |
| 14:22 | The Mac restarts while `run_m3t8w2` runs. After the restart, `node_b6q2zs` is `interrupted`. |
| 14:30 | `grapple retry node_b6q2zs` starts `run_p4x6z9`. |
| 14:51 | `node_b6q2zs` completes. |

### Goal 4: stops and a subtree kill

`goal_t3v7hb`, "Split the webhook verifier into its own package", on `payments`.

| Node | Parent | Harness | Run |
| --- | --- | --- | --- |
| `node_s4m1qf` | none (root) | claude | `run_n2c5j8` |
| `node_y7d3ka` | `node_s4m1qf` | claude | `run_q8v1m4` |
| `node_x2r9pb` | `node_y7d3ka` | codex | `run_r5w7e3` |

- 15:10. Starts. Signal start notice with code `WN3JRA`.
- 15:24. The person runs `grapple kill node_y7d3ka`, which kills `node_y7d3ka` and `node_x2r9pb`. `node_s4m1qf` keeps running and gets each child's result as `killed`.
- 15:40. The person quote-replies `stop WN3JRA` from the phone, which kills the goal's root and so the whole goal.

### Server mode moment

The web prototype shows goal 1 at 10:12 in server mode. `node_h2c9wd` is `waiting`, `node_p7xk3r` is `completed`, and `node_v5bn6e` is `waiting` on `gate_m6t2xh`. Goal 3 completed the day before at 14:51, and goal 4 ended `killed` at 15:40 the day before. In server mode, `node_p7xk3r` ran on `linux-1`, and the other nodes ran on `mac`.

## Flows

Each flow has a CLI, Signal, or web mockup, or several, and a test note once the person walks through it.

| Flow | What the person does | Mockups | Requirements |
| --- | --- | --- | --- |
| F1 Setup | Installs Grapple, builds Workcell, pairs Signal, enrolls the Touch ID key, turns the Signal channel off and on | CLI, Signal | FR-GC-4, FR-GC-6, FR-CLI-3, SR-8, NFR-5 |
| F2 Single run | Starts a run, watches it, reads its log, and gets notices | CLI, Signal | FR-RN-1 to FR-RN-6, FR-CLI-1, FR-CLI-2, FR-CLI-5, FR-CLI-7, FR-GR-1 |
| F3 Import | Imports a goal's work and reviews flagged files | CLI | FR-EX-8, FR-CLI-8 |
| F4 Wait and resume | Watches a node spawn a child, wait, and resume | CLI, web | FR-GR-2, FR-GR-10, FR-GR-11, FR-GR-13, FR-EX-9, FR-OB-6 |
| F5 Low-risk gate | Approves a repo read from the phone, or narrows it at the host | CLI, Signal, web | FR-GT-1, FR-GT-2, FR-GT-3, FR-GC-3 |
| F6 High-risk gate | Sees a high-risk gate on the phone, approves or denies it at the host with Touch ID, or with passkey step-up in the web client | CLI, Signal, web | FR-GT-7, FR-CLI-3, SR-1, FR-MB-5 |
| F7 Stop and kill | Stops a goal from the phone, kills a subtree at the host or from the web client | CLI, Signal, web | FR-LC-2, FR-CLI-4, FR-RN-6, FR-GR-5, FR-MB-5 |
| F8 Usage limit | Gets a usage-limit notice and sees the node resume after the reset | CLI, Signal | FR-AC-1, FR-AC-2, FR-GR-13 |
| F9 Restart and retry | Finds an interrupted node after a restart and retries it | CLI | FR-LC-3, FR-LC-5, FR-LC-6 |
| F10 Errors | Hits each refusal and rejection a P0 requirement names | CLI, Signal | FR-RN-3, FR-RN-5, FR-GC-3, FR-GC-4, FR-GC-5, FR-GT-6, SR-9, NFR-1 |
| F11 Web client | Uses the inbox, the focused node view, the graph view, goal start, and offline mode | Web | FR-MB-1 to FR-MB-8, FR-OB-3 |

## Design questions from drafting

Writing the mockups turned up these questions before any test ran. Each one needs the maintainer's decision, a requirement or ADR change, or a test. A row marked resolved has changed the documents it names. The rest haven't changed a requirement or an ADR yet. The [CLI](cli/README.md#conflicts-found) and [Signal](signal/README.md#conflicts-found) indexes give the detail.

| ID | Question | Raised in | Recommendation |
| --- | --- | --- | --- |
| D1 | What counts as a turn? ADR-021 ends a turn at each result event, one per prompt, but budgets and the canned data count model turns, which Grapple can't stop one at a time inside a session. | CLI C1 | Resolved on 2026-12-22. FR-GR-9 counts model turns as the harness reports them, and FR-AC-2 holds runs. A turn end in ADR-013 and ADR-021 still means the end of a prompt. |
| D2 | Is a response from an approved egress host an untrusted source? ADR-009 doesn't say. | CLI C3 | Answered in [ADR-023](../adr/023-trust-labels-and-declared-hosts.md), accepted on 2026-12-22. It is untrusted unless the person declares the host as trusted. The canned data declares `sandbox.paylink.test:443`, so `gate_m6t2xh` stays a high-risk gate the person can approve. |
| D3 | Notices per run or per goal? FR-RN-6 says runs, and goal 1 alone has 7 runs. | Signal C1, CLI C7 | Resolved on 2026-12-22. FR-RN-6 now sends start and end notices per goal, and failure and usage-limit notices for any run in it. |
| D4 | What do `kill` and `import` take? FR-CLI-4, FR-CLI-8, and FR-EX-8 name runs, and the mockups take goals, nodes, and runs, with refs per node. | Signal C7, CLI C2 | Resolved on 2026-12-22. FR-CLI-4 and FR-CLI-8 take a goal, node, or run, and FR-EX-8 names a ref namespace per goal. |
| D5 | Six commands appear in no requirement: `retry`, `signal`, `key`, `accounts`, `hosts`, and `narrow`. | CLI C5 | List them in the CLI requirements after the tests confirm them. |
| D6 | How strong must a deny be? A CLI deny needs Touch ID (FR-CLI-3), while the phone denies a high-risk gate with only a code. | CLI C4, Signal C6 | Decide after the F6 test. A deny fails closed, like a stop, so the lean is to need no presence check on either channel. |
| D7 | When does a stale decision get asked again? ADR-022 asks again in every stale case. | Signal C3, CLI C8 | Ask again only after a scope change. Refuse a decision on a closed or expired gate. Record it when ADR-022 next changes. |
| D8 | Does `request_capability` carry a reason? No document gives it one, and every mockup shows one. | Signal C4 | Resolved on 2026-12-22. FR-MCP-1 and FR-GT-1 require a reason, shown as agent text. |
| D9 | Should cleaning cover quote characters? Without it, agent text can close Grapple's quotes. | Signal C5 | Resolved on 2026-12-22. FR-GC-5 replaces double quotes in agent text with single quotes. |
| D10 | How does setup check the approver's registration lock? The bot can't see it. | Signal C2 | Resolved on 2026-12-22. FR-GC-4 has setup ask the person to confirm the lock. |
| D11 | How does Codex run in Phase 3? ADR-021 leaves it open. | CLI C9 | [ADR-024](../adr/024-codex-on-workcell-v2.md), proposed, runs it on an API key from Workcell's own Codex layer, after a pin move. The mockups show the Codex CLI in the tools cache and change if it is accepted. |
| D12 | How does the person read a host-owned repo after an import? | CLI open question 11 | Decide in Phase 3a, e.g. a `grapple export` that writes a bundle the person fetches. |
| D13 | How does the daemon check administrator authentication? | [API coverage](api-coverage.md#gaps) G1 | Pick a mechanism in a Phase 3a ADR, e.g. a root helper the daemon can identify by its user ID. |
| D14 | Is a child's task agent text? | CLI open question 16 | Resolved. Every client labels it as agent text, since the parent's agent wrote it. |
| D15 | Which ID alphabet? | CLI C6 | Resolved. Crockford's base32, see [Conventions](#conventions). |
| D16 | TM-8, TM-26, and TM-33 cite ADR-017, which ADR-022 superseded. | Signal C8 | Resolved on 2026-12-22. The three threats cite ADR-022. |
