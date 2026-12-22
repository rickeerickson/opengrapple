# Phase 2 UX tests

- Status: Ready to run. No flow has a test note yet.
- Updated: 2026-12-20
- Related: [plan.md](../../plan.md#phase-2-ux-mockup-and-testing), [mockup index](../README.md)

The person walks through every flow in the [flow list](../README.md#flows), in both modes where the flow has both, with a task taken from their own recent agent work. Each walk-through produces one note from [template.md](template.md). Phase 2 exits when every flow has a note and every finding is fixed in the mockups and docs or deferred with a reason.

## Before the tests

- Pick 3 to 5 tasks from your own agent work in the last month, where at least one used both Claude Code and Codex. Write each down in one line. Reuse them across flows, so the notes compare like with like.
- Open the web prototype on the phone and on a desktop browser. See [web/README.md](../web/README.md) for how to open it.
- For the Signal mockups, paste each bot message into Signal's "Note to Self" on the phone, so it shows at real size and wraps as it would.
- Read the [design questions from drafting](../README.md#design-questions-from-drafting). Accept or change [ADR-023](../../adr/023-trust-labels-and-declared-hosts.md) before you test F6, since it decides whether the canned high-risk gate is allowed at all (D2). The tests can settle D6 and the questions each mockup index lists.

## How to run a flow

1. Copy [template.md](template.md) to `NN-<flow>.md` in this folder, e.g. `05-low-risk-gate.md`.
2. Say which of your tasks you're using, and how you handled the same step without Grapple.
3. Read the mockup one step at a time, as if it were happening. Before each step, write what you expect to see or do. After it, write what surprised you.
4. Answer the flow's questions below.
5. Record each finding in the note's table. Give each one an ID, `UX-<flow>-<n>`, e.g. `UX-F5-2`.
6. For each finding, change the mockup and any doc it touches, or defer it with a reason. Link the change from the note.

## Questions for every flow

- Could you tell what state the work was in at each step, without reading a log?
- Did you know what to do next, and was the command or button where you looked for it?
- Did any message or screen make you want to approve or stop without reading it?
- Was Grapple's own text clearly apart from text an agent wrote?
- Was anything missing that you would have gone to another tool for?

## Questions by flow

| Flow | Questions |
| --- | --- |
| F1 Setup | Which step would you skip or get wrong? Is the administrator prompt clear about why it appears? Would you know how to turn Signal off in a hurry? |
| F2 Single run | Did the held prompt and the `workcell verify` step read as safety or as delay? Is `status` enough to know whether to look closer? |
| F3 Import | Would you review every flagged file before pushing? Is it clear where the work landed in the host-owned repo? |
| F4 Wait and resume | Could you tell why a node was waiting and what it was waiting on? Did native resume and handoff resume need to look different to you? |
| F5 Low-risk gate | Did the gate message say enough to decide from the phone? When would you narrow a grant instead of approving it? |
| F6 High-risk gate | Was it clear why the phone could not approve? Did the Touch ID or passkey prompt show the same grant as the message? Was it clear that declaring a host as trusted and granting egress to it are two decisions? |
| F7 Stop and kill | Did you know exactly which nodes would stop? Would you trust a stop sent from the phone? |
| F8 Usage limit | Did you know when work would resume, and on which account? Would you want to switch accounts instead of waiting? |
| F9 Restart and retry | Did `interrupted` make sense? Would you retry with the same scope or a narrower one? |
| F10 Errors | For each refusal, did you know why it happened and what to do next? Did any error read as Grapple's fault when it was a safety check? |
| F11 Web client | Did the inbox show what needed you first? Did offline mode make clear that nothing could change? Did the graph view help on the phone, or only on a large screen? |

## Notes

| Flow | Note | Findings | Open findings |
| --- | --- | --- | --- |
| F1 Setup | Not run | | |
| F2 Single run | Not run | | |
| F3 Import | Not run | | |
| F4 Wait and resume | Not run | | |
| F5 Low-risk gate | Not run | | |
| F6 High-risk gate | Not run | | |
| F7 Stop and kill | Not run | | |
| F8 Usage limit | Not run | | |
| F9 Restart and retry | Not run | | |
| F10 Errors | Not run | | |
| F11 Web client | Not run | | |
