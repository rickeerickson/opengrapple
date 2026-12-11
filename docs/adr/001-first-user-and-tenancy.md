# ADR-001: First user and when tenancy ships

- Status: Accepted. The maintainer made this decision before the ADR was written, and this file records it.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-TN-1, FR-TN-3 to FR-TN-6, NFR-7, [vision.md users](../vision.md#users)

## Context

Grapple could start as a tool for one developer or as a service for teams. The choice decides what Phase 3 builds, which security model it needs, and whether stored records need tenant fields from the start. The event log and storage schema migrate forward only (NFR-7), so a field added later means a migration of every stored record.

## Decision

The first user is a solo developer running Grapple on their own Mac with their own Claude and ChatGPT subscriptions. Multi-tenancy waits until a later phase shows the need. Every stored record carries a tenant ID and a workspace ID from Phase 3, even with one tenant (FR-TN-1).

## Alternatives considered

- **Teams first.** Tenancy, roles, and per-tenant policy from Phase 3. It lost because no team user exists yet, and it would multiply Phase 3's scope before the core idea works for one person. Subscription logins are also limited to the subscriber's own use, so a team product needs API keys and direct-API adapters first.
- **No tenant fields until tenancy ships.** It lost because every stored record would need a migration later, and forward-only migrations make that costly.

## Consequences

- Phase 3 builds one-person flows, with the macOS user split (SR-8) as the main isolation boundary.
- Schema tests check tenant and workspace IDs on every stored record from Phase 3.
- Tenant isolation, roles, policy, vaults, and audit export stay in Later (FR-TN-3 to FR-TN-6, FR-CR-3).
- Hosted or shared use needs API keys and direct-API adapters (FR-HA-4, ADR-014) because of subscription terms.

## Open questions

None.
