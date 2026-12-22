# Grapple CLI transcripts

- Status: Draft, for the Phase 2 tests
- Updated: 2026-12-20
- Related: [UX conventions and canned data](../README.md), [plan Phase 2](../../plan.md#phase-2-ux-mockup-and-testing), [requirements](../../requirements.md), [ADR-019](../../adr/019-deployment-modes-and-api.md), [ADR-003](../../adr/003-event-model.md), [Signal mockups](../signal/README.md)

Each transcript is a scripted terminal session in local mode, with every line the `grapple` CLI prints. The CLI runs as the macOS user `you` and talks to the daemon, `grapple serve`, which runs as `_grapple`, over a local socket (ADR-004, ADR-019). These are design documents, not specs. Where a transcript and a requirement disagree, the requirement wins.

## Index

| File | Flow | Shows |
| --- | --- | --- |
| [01-setup.md](01-setup.md) | F1 | `setup`, `key status`, `signal setup` with pairing and the three refusal checks, `signal off` and `on`, a cancelled administrator prompt, a key change and re-pin |
| [02-single-run.md](02-single-run.md) | F2 | Goal 1's launch with its Workcell checks, `logs -f`, `status` and `--json`, `logs --all` and `--json`, and goal 2 from start to end with `status --runs` |
| [03-import.md](03-import.md) | F3 | `import` of goal 1, flagged files, review in the person's checkout, and `import` of one run |
| [04-wait-and-resume.md](04-wait-and-resume.md) | F4 | `status` at three points, node detail, the graph's lifecycle in `logs`, native and handoff resumes |
| [05-low-risk-gate.md](05-low-risk-gate.md) | F5 | `gates`, gate detail and `--json`, the Signal approval in `logs` and `--json`, `approve` narrowed with Touch ID, `narrow` and a stale Signal approval |
| [06-high-risk-gate.md](06-high-risk-gate.md) | F6 | `gates --json`, `approve` with Touch ID and the run it starts, and the deny path with `deny --reason` |
| [07-stop-and-kill.md](07-stop-and-kill.md) | F7 | `kill` of a subtree, the goal stopped from the phone, and `kill` by run ID |
| [08-usage-limit.md](08-usage-limit.md) | F8 | The account hold in `status`, `accounts`, and `logs`, and the handoff with a digest |
| [09-restart-and-retry.md](09-restart-and-retry.md) | F9 | The daemon recovering, an `interrupted` node, `retry`, and the node's runs |
| [10-errors.md](10-errors.md) | F10 | Usage errors, daemon down, `explain` and `verify` refusals, launches beyond the default scope, cancelled Touch ID, stale, resolved, and expired gates, an unverified import, the Signal channel off, refused Signal replies, and an undeclared host |

## How to read a transcript

- `$` starts a line the person types. Every other line in the block is output.
- A bracketed line is a macOS system dialog and what the person did in it, e.g. `[Touch ID dialog: "..." You touch the sensor.]`. Grapple doesn't print it.
- Input the terminal hides is shown as `(input hidden)` on the prompt, or `[typed, not shown]` after it.
- A note between blocks gives the exit status when a block doesn't end the story, and says what happened off screen.
- `^C` is the person pressing Ctrl-C.

## Command reference

Every command that takes an ID accepts the full ID or a unique prefix of at least 4 characters after the underscore. Every read command takes `--json`. So do `run`, `approve`, `deny`, `narrow`, `kill`, `retry`, and `import`, where it prints the API's response.

| Command | Flags | Exit codes | Flows |
| --- | --- | --- | --- |
| `grapple setup` | none, interactive | 0 done; 1 a step failed or administrator authentication was cancelled | F1 |
| `grapple key status` | `--json` | 0; 1 daemon unreachable | F1 |
| `grapple key enroll` | none. Replaces the key with the old key's signature or administrator authentication (FR-CLI-3). | 0; 1 not authorized | not shown |
| `grapple signal setup` | none, interactive | 0 paired; 1 a check failed or authentication was cancelled | F1 |
| `grapple signal status` | `--json` | 0; 1 | F1 |
| `grapple signal off` | none. Needs only local API access (FR-GC-6). | 0; 1 | F1, F10 |
| `grapple signal on` | none. Needs administrator authentication (FR-GC-6). | 0; 1 cancelled or key changed | F1, F10 |
| `grapple run "<task>"` | `--agent claude\|codex` (required), `--repo <path or name>` (required), `--branch <branch or ref>` (defaults to the repo's default branch), `--scope <file>` (Touch ID if beyond the default scope), `--deadline <time or duration>` (default 8h), `--json` | 0 started; 1 refused by a check, Touch ID unavailable or cancelled, untrusted source; 2 usage | F2, F3, F10 |
| `grapple status [<goal\|node\|run>]` | `--runs`, `--all`, `--since <time>`, `--json` | 0; 1 daemon unreachable or recovering; 2 usage or unknown ID | F2, F4, F7, F8, F9 |
| `grapple logs [<goal\|node\|run>]` | `-f`, `--all`, `--type <prefix,...>`, `--since <time>`, `--until <time>`, `--json` | 0, also after Ctrl-C; 1; 2 | F2 to F10 |
| `grapple gates [<gate>]` | `--all`, `--since <time>`, `--json` | 0; 1; 2 | F5, F6, F10 |
| `grapple approve <gate>` | `--path <prefix>` (repo grants), `--node-only`, `--for <duration>`, `--json`. Always Touch ID (FR-CLI-3). | 0 approved; 1 not applied, e.g. Touch ID cancelled or unavailable, stale, already resolved, expired, untrusted source; 2 usage, unknown ID, or a flag that would widen the grant | F5, F6, F10 |
| `grapple deny <gate>` | `--reason "<text>"`, `--json`. Always Touch ID (FR-CLI-3). | as `approve` | F6 |
| `grapple narrow <node>` | `--deadline <time>`, `--json`. No Touch ID. | 0; 1 node ended; 2 | F5 |
| `grapple kill <goal\|node\|run>` | `--yes`, `--json`. No Touch ID (ADR-004). | 0 every sandbox stopped; 1 already ended; 2 | F7, F10 |
| `grapple retry <node>` | `--scope <file>` (same or narrower only), `--json` | 0 started; 1 not `failed` or `interrupted`, or a check refused; 2 | F9 |
| `grapple import <goal\|node\|run>` | `--unverified` (run IDs only), `--json` | 0 imported; 1 unverified run, nothing to import; 2 | F3, F10 |
| `grapple accounts` | `--json` | 0; 1 | F8 |
| `grapple hosts` | `--json` | 0; 1 | F10 |
| `grapple hosts add <host:port>` | none. Needs administrator authentication (ADR-023). | 0 declared; 1 cancelled, or a package registry; 2 usage | F10 |
| `grapple version`, `grapple help [<command>]` | none | 0 | F1 |
| `grapple serve` | the daemon. launchd starts it as `_grapple`. | not for the person | none |

Time flags take `HH:MM` or `HH:MM:SS` for today, or `"YYYY-MM-DD HH:MM"`.

## Output conventions

- **Streams.** Results go to stdout. Errors go to stderr with a `grapple:` prefix. Exit codes are 0 for success, 1 for a runtime failure or a refusal, and 2 for a usage error, including an unknown ID (FR-CLI-7).
- **Times.** `HH:MM` in tables and `HH:MM:SS` in logs and check lines, local time. JSON uses RFC 3339 with the Mac's offset, `-08:00` here.
- **States.** A goal's state is its root node's state. Run states are `launching`, `running`, `exited`, `refused`, and `lost`.
- **Usage.** Every view puts harness numbers under a `USAGE (reported)` or `Budget (reported)` label, and JSON usage objects carry `"source": "harness-reported"`. A cost the harness didn't report shows `not reported`, or `null` in JSON. A total says how many nodes reported a cost (FR-OB-2).
- **Log columns.** `TIME`, `SOURCE`, `NODE`, `EVENT`, `DETAIL`, at fixed widths so `-f` can stream. `SOURCE` is `grapple`, `workcell` for Workcell's audit records, or `reported` for harness reports (ADR-003). By default `logs` hides `tool.called` and `usage.reported` and says how many it hid. `--all` shows them, and `--type` picks types by prefix.
- **Agent text.** Text an agent wrote, such as a gate reason, a checkpoint, a result, a resume digest, or a child's task, appears only under a label that ends `agent wrote:`, on its own line in double quotes. Grapple cleans it as the Signal mockups do. Whitespace runs become one space, control and format characters go, double quotes become single quotes, and the text is cut at 200 characters with `[cut]` after the closing quote (FR-GC-5). Grapple never cuts its own text. Tool inputs appear only in `--json`.
- **Touch ID.** Before every Touch ID prompt, the CLI prints the decision in full in Grapple's own text, and the dialog's reason names the same gate and grant (TM-16). The CLI never prompts for a decision the daemon would refuse, e.g. on a resolved gate or an untrusted source.
- **Signal.** The CLI never shows a reply code. Logs say `Reply code stored as a hash`. The pairing code is the one code the CLI shows, since the person types it on the phone.
- **JSON.** `--json` prints the API's own JSON for the resource (ADR-019). `logs --json` prints JSON Lines in `seq` order. Each line carries the ADR-003 envelope fields `seq`, `id`, `time`, `observed_at` (harness and runner events only), `tenant`, `workspace`, `goal`, `node`, `run`, `actor`, `source`, `type`, `schema`, `data`. Agent text comes back raw with `"untrusted": true`.

### Event types in these transcripts

- Goal: `goal.created`, `goal.completed`, `goal.failed`, `goal.killed`
- Node: `node.created`, `node.spawned`, `node.pending`, `node.running`, `node.waiting`, `node.result`, `node.completed`, `node.failed`, `node.killed`, `node.interrupted`, `node.child_ended`
- Run: `run.launching`, `run.checked`, `run.started`, `run.prompt_sent`, `run.refused`, `run.stopping`, `run.exited`
- Resume and scope: `resume.planned`, `scope.changed`
- Gates: `gate.requested`, `gate.decided`, `gate.stale`, `gate.expired`
- Harness-reported: `harness.init`, `usage.reported`, `tool.called`, `turn.ended`, `account.limit`
- Workcell audit: `egress.denied`
- Accounts: `account.held`, `account.released`
- Signal: `signal.sent`, `signal.received`, `signal.not_sent`, `signal.channel_off`, `signal.channel_on`
- Import: `import.started`, `import.fetched`, `import.skipped`, `import.completed`
- Daemon: `daemon.started`, `recovery.fenced`, `recovery.done`

## Data added in these transcripts

The canned data in [../README.md](../README.md#canned-data) is used as given. These transcripts add the following. None reuses a canned ID or an ID the web and Signal mockups added.

| Item | Value | Where |
| --- | --- | --- |
| Tenant and workspace | `tenant_a2e7kw`, `workspace_b5n8qd` | JSON |
| Event IDs and `seq` | `event_` plus six characters. Goal 1 starts at seq 188. | JSON |
| Setup times | `grapple setup` 17:20 to 17:58 on 2026-12-20. Signal times follow the Signal mockups. | 01 |
| Paths and names | `/Library/Grapple/` for the daemon's files, socket `/Library/Grapple/run/grapple.sock`, group `_grappleapi`, launchd job `org.opengrapple.serve` | 01, 03, 10 |
| Harness version | Claude Code 2.1.318, the version in ADR-021's fit check | 02, 04 |
| Branches | `grapple/<goal suffix>/<node>` in each run's clone | 02 |
| Gate expiry | 60 minutes, as the Signal mockups set it | 05, 06, 10 |
| Scope versions | Each node starts at v1. Each grant or narrowing adds one. | 04, 05, 06, 10 |
| Goal 1 per-run usage | `run_a1f3k9` 11, 58, 980,000, 24,100, $1.67. `run_c8d2m4` 7, 38, 640,000, 14,800, $1.04. `run_d5h8p6` 9, 47, 790,000, 19,400, $1.41. `run_e4j7q2` 2, 8, 96,000, 1,600. `run_f9n5t8` 7, 53, 716,000, 12,600. `run_g3w6y1` 3, 9, 118,000, 2,400, $0.24. `run_h6k2r9` 3, 13, 183,000, 3,700, $0.37. They sum to the canned totals and match the web mockup at 10:12. | 02, 04 |
| Goal 1 at 09:20 | 4 turns, 21 tool calls, 356,000 in, 8,400 out, $0.61. Model turn 1: 61,000 in, 1,700 out, $0.10. | 02 |
| Goal 2 usage | 7 turns, 44 tool calls, 655,000 in, 11,800 out, cost not reported | 02, 09 |
| Goal 3 per-run usage | `run_j2k7v4` 14, 88, 1,180,000, 27,400, $2.02. `run_m3t8w2` 5, 31, 402,000, 9,100, $0.68. `run_p4x6z9` 9, 52, 618,000, 15,800, $1.12. | 08, 09 |
| Goal 4 usage | `node_s4m1qf` 12, 71, 1,040,000, 22,600, $1.79. `node_y7d3ka` 3, 14, 236,000, 4,800, $0.40. `node_x2r9pb` 4, 19, 288,000, 5,300, not reported. | 07 |
| Goal 4 spawn times | `node_y7d3ka` 15:13, `node_x2r9pb` 15:17. `node_y7d3ka` waits on its child from 15:17. | 07 |
| Daemon restart | Starts 14:25:40, recovers by 14:26:10 | 09 |
| Deny path | `node_v5bn6e` resumes in `run_z3n6hc` | 06 |
| Explain refusal, live workspace | `goal_c7f2ha`, `node_d4k8sm`, `run_t6b3zq`, 16:02 | 10 |
| Explain refusal, extra host | `goal_e5n9xd`, `node_f8r2wa`, `run_w3h7cv`, 16:06 | 10 |
| Verify failure | `goal_g6p4ty`, `node_k9v3eb`, `run_x5m2nf`, 16:10 | 10 |
| Registry and expiry | `goal_k4c9rv`, `node_n6w3fa`, `run_b8e5sk`, `run_v2g7ma`, `gate_p5d2yq` (denied at 16:27), `gate_r7h4mc` (expired at 17:28). The goal completes at 17:52. | 10 |
| Cancel and stale | `goal_h3x8ke`, `node_m5t9qc`, `run_y4d6pa`, `run_z7k2gw`, `gate_s8w3fn`, `gate_t2k6pb`, 16:38 to 17:05 | 10 |
| Unverified import | `goal_n5r3cw`, `node_q6f9tk`, `run_s9c4ne`, 17:02 to 17:34 | 10 |
| Unknown ID | `node_k2w8rx`, which matches nothing | 10 |
| Signal off | 16:50 to 17:20, one dropped reply at 16:55 | 10 |
| Agent text | Gate reasons follow the Signal mockups. `node_p7xk3r`'s result follows the web mockup, cut at 200 characters. The rest is new. | 02 to 10 |

## Open questions

Design choices for the person to test or decide.

1. **No confirm before Touch ID.** `approve` and `deny` print the decision and go straight to the Touch ID dialog, which is the confirmation. `kill` asks `[y/N]` when more than one node stops. Test whether either feels wrong.
2. **A quiet `logs -f`.** The default view hides tool calls and per-turn usage, so a working node prints nothing between lifecycle events. Test whether `usage.reported` belongs in the default view.
3. **Two tables in `status`.** State and usage sit in separate tables so the usage label reads `reported`. Test whether the split is readable.
4. **Refusals with and without a goal.** A launch the daemon refuses on its face, e.g. without a needed signature, creates no goal. A launch that fails a Workcell check creates a goal that ends `failed`, so the log keeps the check. Test whether the difference is clear.
5. **Untrusted requests as gates.** A node's request for an untrusted source becomes a gate that Grapple denies at once, with `RISK` `untrusted`. The alternative is to refuse the MCP call with no gate.
6. **`import --unverified` without Touch ID.** It moves no scope, but it brings in work from a run whose audit log failed. Decide whether it needs a signature.
7. **`narrow` and `retry` without Touch ID.** Both only take scope away, like `kill`. Any process running as the person can still use `narrow` to make a pending decision stale.
8. **Touch ID key bound to the fingerprint set.** Adding or removing a fingerprint disables the key, and enrolling a new one needs administrator authentication. The other choice binds to any enrolled finger.
9. **Three administrator prompts.** `setup` asks twice and `signal setup` once. Test whether that is too many.
10. **Children start from the parent's bundle.** A child's clone holds the parent's latest bundle, so a child starts only after the parent's run exits. Decide whether a parent that spawns and keeps working should pass its work some other way.
11. **Reading host-owned repos.** The review step fetches from `/Library/Grapple/repos/payments.git`, so the person needs read access to it, e.g. through `_grappleapi`. That `git fetch` runs `git upload-pack` against a repo the daemon wrote and no node wrote. Decide the access, or add a `grapple export` that writes a bundle the person fetches instead.
12. **No automatic retry after a stale decision.** The CLI makes the person run `approve` again and read the new scope version.
13. **`run` while Signal is off.** It runs and says no notice went out. The host CLI is a channel of its own, so refusing seemed wrong.
14. **Two kinds of trust.** JSON marks every agent text `"untrusted": true` (ADR-003), while a result's trust label can be `trusted` (ADR-023). Decide whether the field needs another name, e.g. `"author": "agent"`.
15. **Registry list.** Grapple needs a list of package-registry hosts, so nobody declares one as trusted and a refusal can name it (ADR-023). Decide who maintains it.
16. **Child tasks as agent text.** The parent's agent writes a child's task, so the CLI shows it under `agent wrote:`. The web mockup shows child tasks as plain titles. Decide one rule for every client.
17. **Signal captcha.** signal-cli registration asks for a captcha in a browser. Confirm in Phase 3 whether it does, and whether setup should open the page itself.

## Conflicts found

The transcripts follow the requirements where these disagree, except where noted.

- **C1. What a turn is.** Resolved on 2026-12-22 in FR-GR-9 and FR-AC-2, which now count model turns and hold runs. ADR-021 counts a turn end at Claude Code's result event, one per prompt. The canned usage counts 27 turns over three runs of `node_h2c9wd`, so it counts model turns. FR-GR-9 says Grapple starts a turn only while under the caps, which it can't do for model turns inside one `claude -p` session. It can only stop the run. The transcripts use `turn.ended` for the result event, `usage.reported` for each model turn, and count model turns in `TURNS`. FR-GR-9 and FR-AC-2 need the word settled.
- **C2. Command targets and ref names.** Resolved on 2026-12-22 in the requirements. FR-CLI-4 and FR-CLI-8 name `<run>`, and FR-EX-8 imports into "a ref namespace for that run". The canned data uses `grapple kill node_y7d3ka`, `grapple import goal_q4m8tz`, and `refs/grapple/q4m8tz/<node>`. The CLI takes goal, node, and run IDs, writes node refs for a goal or node import, and writes `refs/grapple/<goal>/runs/<run>` for a run import. The requirements need the wider targets.
- **C3. Is an approved API host an untrusted source?** Answered on 2026-12-22 by ADR-023. A response is untrusted unless the person declares the host as trusted. The canned data declares `sandbox.paylink.test:443`, so `gate_m6t2xh` can be approved, `node_v5bn6e`'s result is trusted, and `node_h2c9wd`'s 10:48 resume is native. [10-errors.md](10-errors.md) shows an undeclared host.
- **C4. Deny is easier from the phone.** FR-CLI-3 puts Touch ID on every CLI decision, deny included. The canned Signal code denies `gate_m6t2xh` with no presence check. Both follow their sources. Decide whether a CLI deny needs Touch ID.
- **C5. Commands no requirement names.** `retry` (FR-LC-5 implies it), `signal on`, `off`, `setup`, and `status` (FR-GC-6 and FR-GC-4 imply them), `key`, `accounts`, `hosts` (ADR-023 implies it), and `narrow`. FR-EX-9's test narrows a waiting node's scope, and the Signal mockup's stale variant narrows at the Mac, but no requirement names the command. FR-CLI should list them.
- **C6. The ID alphabet.** Resolved on 2026-12-20. The canned data now names Crockford's base32 alphabet, and `node_j8f4hu` became `node_j8f4hv`.
- **C7. Notices per goal.** Resolved on 2026-12-22 in the requirements. FR-RN-6 speaks of runs. The canned data sends one start notice per goal, and the transcripts follow it, as the Signal mockups do (their C1).
- **C8. "Asks again".** ADR-022 asks again after any stale decision. The CLI asks again only after a scope change, and refuses a decision on a closed or expired gate outright, as the Signal mockups do (their C3).
- **C9. Codex in Phase 3.** ADR-024, proposed on 2026-12-22, answers this with Workcell\'s own Codex layer in place of the copy in `grapple-tools`. ADR-021 leaves open how Codex runs. The canned `codex-main` account is an API key, so setup puts a pinned Codex CLI in `grapple-tools`, ADR-021's first option. The Codex adapter declares no session resume, so `node_p7xk3r` resumes from a handoff.
