# ADR-009: Trust labels and the trifecta rule

- Status: Accepted by the maintainer on 2026-12-11. Wording updated for Workcell v2 by ADR-020 on 2026-12-14. ADR-023 proposes to supersede this ADR.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: SR-1, SR-9, FR-GT-7, FR-RN-3, FR-KG-3, ADR-002, [vision safety model](../vision.md#safety-model)

## Context

Simon Willison's [lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) is access to private data, exposure to untrusted content, and a way to send data out. Every coding node already holds a form of all three. Its repo is private data, and the provider connection is a way out, which it uses with its account's credential until Phase 4 (SR-9). That leaves untrusted content as the leg Grapple can still control. SR-1 needs a definition of what counts as untrusted and which grants are high-risk, and the default scope needs to be written down.

## Decision

- **Default scope.** Every run starts with:
  - its clone, read-write;
  - its harness credential, which the guest holds only as a Workcell placeholder;
  - Workcell's provider endpoints for that harness;
  - for a node, Grapple's MCP endpoint.

  Nothing else is in it: no web, no package registries, and no other repos. The credential, the provider endpoints, and the MCP endpoint form the harness base, which comes from policy for the node's harness, not from its parent (ADR-002).
- **Trusted sources.** These are the person's prompts, Grapple's own messages, and the repos the person lists as their own in Grapple's config.
- **Untrusted sources.**
  - Web content, from fetch, search, or a browser.
  - Issue, pull request, and comment text written by anyone other than the person.
  - Package registries and the packages in them.
  - Any MCP server that Grapple doesn't run.
  - The output of any node that read one of these. This label passes to every result that node reports.
- **High-risk grants.** A grant is high-risk when it adds any of the following:
  - an untrusted source;
  - a secret beyond the harness credential;
  - egress beyond the default scope;
  - push or publish rights;
  - write access outside the node's clone.

  Only the host CLI with Touch ID approves one, or in server mode the client with passkey step-up (FR-GT-7).
- **Low-risk grants.** Read access to another repo the person lists as their own is low-risk. It adds no egress and no untrusted content, so Signal can approve it.
- **Until Phase 4, untrusted sources aren't granted at all.** SR-9 keeps untrusted input out of Grapple while a node can use its account's credential and send workspace data through the provider API. So Grapple refuses a grant that adds an untrusted source, even with Touch ID, and a task that needs one doesn't run under Grapple.

## Alternatives considered

- **Treat everything as untrusted and ask every time.** This lost because approval fatigue leads to approving everything (see the plan's risks).
- **Detect prompt injection by scanning content.** This lost because a classifier is a mitigation, not a boundary, and attackers write around it.
- **Trust whatever the person can read.** This lost because that includes text other people wrote, such as issues and pull requests.

## Consequences

- The person's own repos are trusted by declaration, though they can hold text other people wrote, e.g. merged pull requests and vendored code. The threat model records this gap.
- ADR-002's `HighRisk` function applies these rules, and property tests cover each one.
- The knowledge graph's taint rules (FR-KG-3), if it gets built, extend the same labels.
- After Phase 4, untrusted sources can be granted as high-risk grants. Whether to allow that is a separate decision, made in Phase 4.

## Open questions

- Whether a repo's own CI output or test logs count as trusted. They can contain text from dependencies. Phase 3 decides with the threat model.
