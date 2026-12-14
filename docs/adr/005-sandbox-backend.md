# ADR-005: Sandbox backend

- Status: Accepted. The maintainer made this decision before the ADR was written, and this file records it. ADR-020 proposes to supersede this ADR.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-EX-1 to FR-EX-3, FR-RN-1, FR-RN-5, SR-4, SR-9, ADR-018, [Workcell](https://github.com/omkhar/workcell)

## Context

Grapple enforces each node's boundary outside the harness ([vision principle 2](../vision.md#principles)). Every run needs a sandbox that mounts only its clone and staged inputs, limits egress to allowlisted hosts by network enforcement rather than a proxy setting (FR-EX-2), runs the harness as a non-root user (SR-4), and reports its settings so Grapple can check them before and during launch (FR-RN-5).

## Decision

On the Mac, Grapple runs every harness in Workcell strict mode with a read-only container, in a Colima profile only Grapple uses. Grapple calls Workcell through a sandbox backend interface (FR-EX-3), so Phase 4 can add a Linux sandbox for runners (ADR-018) behind the same interface. Changes Grapple needs in Workcell are made in the Workcell repo.

## Alternatives considered

- **The harnesses' own sandboxes.** Claude Code and Codex each have one. They lost because each is configured per vendor and enforced by the harness it is meant to contain, which breaks principle 2.
- **Grapple's own containers on Colima or Docker.** This lost because Grapple would have to rebuild Workcell's hardened container, egress firewall, per-session proxy, DNS through the proxy, and API-key broker.
- **macOS `sandbox-exec` profiles.** These lost because the tool is deprecated and limits files per process, with no egress allowlist by host.
- **A VM per run.** This lost because it is heavier to start and still needs an egress proxy and firewall of its own.

## Consequences

- **Mac only for now.** Local mode runs only on Apple Silicon macOS, the only host Workcell launches on.
- **Workcell's policy applies.** It blocks plugins, hooks, settings files, and permission-prompt tools, and admits MCP configuration only through its reviewed `claude_mcp` input. The Phase 1 fit questions test what Grapple needs from those inputs.
- **One allowlist per Colima profile.** A launch replaces the allowlist for every container in the profile. Grapple therefore runs one sandbox at a time unless fit question 3 finds a way to give each run its own (FR-RN-1).
- **Accepted risks.** Workcell's residual risks, such as login copying, data leaving through the provider API, and CDN domain fronting, are accepted with limits until Phase 4 (SR-9).

## Open questions

- Fit questions 3, 5, 6, and 8 in plan Phase 1.
