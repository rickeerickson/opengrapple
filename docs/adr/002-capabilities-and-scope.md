# ADR-002: How to represent capabilities and scope

- Status: Accepted by the maintainer on 2026-12-11
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-GR-1 to FR-GR-3, FR-GR-5, FR-GT-3, FR-RN-3, FR-MCP-2, SR-1, SR-2, ADR-009

## Context

Every run and node has a scope: mounts, egress hosts, staged inputs, capabilities, budget caps, and a deadline. Children get a subset of their parent's scope (FR-GR-3), a grant attaches only to the node that asked and its future children (FR-GT-3), and some grants are high-risk (SR-1). The check that one scope is a subset of another has to be exact, because it is what keeps an agent from escalating.

## Decision

- **Grapple's own Go types for Phase 3.** A scope has two parts.
- **The harness base comes from policy, not from the parent.** For the harness a node runs (ADR-008), Grapple adds that harness's login, its provider endpoints, and the node's MCP endpoint. The base is set by policy for each allowed harness. That's how a Claude parent can spawn a Codex child it holds no Codex login for, and it gives no node a way to choose another harness's access for itself.
- **The delegated part is what a parent can pass on.** It has these fields:
  - **Mounts:** a repo or path, each read-only or read-write. This includes the repo a node's clone comes from.
  - **Egress:** a set of `host:port` entries.
  - **Staged inputs:** named files.
  - **Capabilities:** a set of permissions, each a name plus a resource, e.g. `repo.read` on a repo, `git.push` on a remote, or `secret.read` on a secret name.
  - **Budget caps** and a **deadline**.
- **Narrowing is a pure function over the delegated part.** `Covers(parent, child Scope) bool` holds when every delegated field of the child is within the parent's. The harness base is outside the check. A read-only mount is within a read-write one, a later deadline is never within an earlier one, and a resource matches exactly or through a path prefix that ends at a segment boundary. Property tests over random scopes and spawn chains check it (FR-GR-3).
- **The control plane holds scopes, and nodes don't.** A node's token only names the node (SR-2, FR-MCP-2). The control plane looks up the scope for every call. No node ever carries a capability token it could pass on or replay.
- **Risk is a function of the grant.** `HighRisk(current, grant Scope) bool` applies the rules in ADR-009, so FR-GT-7 has one place to ask.
- **Before Phase 4, evaluate bearer capability formats** (Biscuit, UCAN, macaroons) for runners that may need to check a scope without asking the control plane. Record the result in a superseding ADR or as an amendment here.

## Alternatives considered

- **Biscuit, UCAN, or macaroons now.** They let a holder delegate and verify capabilities offline across hosts. This lost for Phase 3, because local mode has one control plane that checks every call. They would add cryptography and a policy language before the scope model is proven.
- **A policy engine such as OPA, with Rego rules.** This lost because a subset check and a short list of risk rules don't need a general policy language. It's worth revisiting for workspace policy (FR-TN-5).
- **Free-form strings for capabilities.** These lost because subset checks on strings invite mistakes with wildcards and prefixes.

## Consequences

- Policy decides which harnesses exist and what each one's base holds, so adding a harness to the allowed list is itself a scope decision. Changes to that list are events (ADR-003).
- Scope comparison and risk checks live in one package with property tests, and the MCP server, the gate service, and launch all call it.
- Every scope change is an event (ADR-003), so a node's scope at any time can be rebuilt from the log.
- Phase 4 starts with the bearer-format evaluation, so remote runners don't get a design they haven't checked.

## Open questions

- The exact capability names, settled as Phase 3b builds the MCP tools that need them.
