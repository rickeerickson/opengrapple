# ADR-023: Trust labels, the trifecta rule, and declared hosts

- Status: Accepted by the maintainer on 2026-12-22
- Date: 2026-12-22
- Needed by: Phase 3
- Supersedes: ADR-009
- Related: SR-1, SR-9, FR-GT-7, FR-RN-3, FR-KG-3, ADR-002, ADR-009, ADR-020, ADR-022, TM-14, [vision safety model](../vision.md#safety-model), [design question D2](../ux/README.md#design-questions-from-drafting)

## Context

Simon Willison's [lethal trifecta](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/) is access to private data, exposure to untrusted content, and a way to send data out. Every coding node already holds a form of all three. Its repo is private data, and the provider connection is a way out, which it uses with its account's credential until Phase 4 (SR-9). That leaves untrusted content as the leg Grapple can still control.

ADR-009 defines the default scope, which sources count as untrusted, and which grants are high-risk. It marks egress beyond the default scope as high-risk, but doesn't say whether a response from that host is untrusted. The Phase 2 mockups need an answer, because the two readings give different behavior:

- If a response is trusted, any host the person approves can put text it chose in front of a node that holds private data and a provider connection.
- If every response is untrusted, Grapple refuses every new egress host until Phase 4, including a test API the person relies on.

This ADR restates ADR-009 in full and adds the rule for hosts, so it stands alone.

## Decision

- **Default scope.** Every run starts with:
  - its clone, read-write;
  - its harness credential, which the guest holds only as a Workcell placeholder;
  - Workcell's provider endpoints for that harness;
  - for a node, Grapple's MCP endpoint.

  Nothing else is in it: no web, no package registries, no other hosts, and no other repos. The credential, the provider endpoints, and the MCP endpoint form the harness base, which comes from policy for the node's harness, not from its parent (ADR-002).
- **Trusted sources.** These are:
  - the person's prompts;
  - Grapple's own messages;
  - the repos the person lists as their own in Grapple's config;
  - responses from the hosts the person declares as trusted in Grapple's config.
- **Untrusted sources.**
  - Web content, from fetch, search, or a browser.
  - Responses from any egress host outside the harness base that the person hasn't declared.
  - Issue, pull request, and comment text written by anyone other than the person.
  - Package registries and the packages in them.
  - Any MCP server that Grapple doesn't run.
  - The output of any node that read one of these. This label passes to every result that node reports.
- **Declaring a host.**
  - A declaration names one exact host and port. It takes no wildcards.
  - It says the person trusts what the host sends back. It grants no access. Egress to a declared host stays a high-risk grant, and each node still needs a signed approval for it.
  - Adding one needs administrator authentication, during setup or after it, so a process running as the person can't add one.
  - Grapple refuses to declare a host on its package-registry list.
  - The event log records each declaration and removal.
  - Approval screens for egress say that the person declared the host.
- **High-risk grants.** A grant is high-risk when it adds any of the following:
  - an untrusted source;
  - a secret beyond the harness credential;
  - egress beyond the default scope, declared host or not;
  - push or publish rights;
  - write access outside the node's clone.

  Only the host CLI with Touch ID approves one, or in server mode the client with passkey step-up (FR-GT-7).
- **Low-risk grants.** Read access to another repo the person lists as their own is low-risk. It adds no egress and no untrusted content, so Signal can approve it.
- **Until Phase 4, untrusted sources aren't granted at all.** SR-9 keeps untrusted input out of Grapple while a node can use its account's credential and send workspace data through the provider API. So Grapple refuses a grant that adds an untrusted source, even with Touch ID. That includes egress to a host the person hasn't declared. A task that needs one doesn't run under Grapple.

## Alternatives considered

- **Treat an approved host's responses as trusted.** This lost because one Touch ID approval would answer two questions, i.e. whether the node may send data to the host and whether to trust what comes back. The approval screen asks only the first.
- **Treat every host's responses as untrusted.** This lost because no node could reach a test API before Phase 4, and the person could make no exception for a service they know.
- **Ask about trust at the gate.** This lost because the request comes from an agent in the middle of a task, when the person is most likely to say yes. A declaration is a separate step the person starts.
- **Treat everything as untrusted and ask every time.** This lost because approval fatigue leads to approving everything (see the plan's risks).
- **Detect prompt injection by scanning content.** This lost because a classifier is a mitigation, not a boundary, and attackers write around it.
- **Trust whatever the person can read.** This lost because that includes text other people wrote, such as issues and pull requests.

## Consequences

- Trust by declaration has a gap, for repos and hosts alike. The person's own repos can hold text other people wrote, e.g. merged pull requests and vendored code. A declared host can return text other people wrote, or be compromised. TM-14 records both.
- A node that reads from a declared host keeps no untrusted label, so it and its parent can resume natively (ADR-022).
- A node that asks for an undeclared host is denied at once, with no decision for the person to make. The refusal names the command that declares the host, and the person decides whether to run it.
- The CLI needs a command to list and declare hosts, and the API needs a resource for them. The mockups use `grapple hosts`.
- ADR-002's `HighRisk` function applies these rules, and property tests cover each one. Refusing an untrusted source is a separate check that runs first.
- The package-registry list no longer decides whether a host is refused, since every undeclared host is. It blocks declarations and gives the reason in a refusal.
- The knowledge graph's taint rules (FR-KG-3), if it gets built, extend the same labels.
- After Phase 4, untrusted sources can be granted as high-risk grants. Whether to allow that is a separate decision, made in Phase 4.

## Open questions

- Whether a repo's own CI output or test logs count as trusted. They can contain text from dependencies. Phase 3 decides with the threat model.
- What removing a declared host does to a node that already holds egress to it. Phase 3a decides with the config format.
- Who maintains the package-registry list. Phase 3a decides.
