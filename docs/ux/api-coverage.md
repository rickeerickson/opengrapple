# API coverage of the mockups

- Status: Draft, for the Phase 2 exit
- Updated: 2026-12-20
- Related: [ADR-019](../adr/019-deployment-modes-and-api.md), [ADR-003](../adr/003-event-model.md), [ADR-010](../adr/010-mobile-web-client.md), [CLI transcripts](cli/README.md), [Signal mockups](signal/README.md), [web prototype](web/README.md)

The Phase 2 exit asks that the API in ADR-019 serve every mocked command and screen. ADR-019 fixes the API's form, which is resources over HTTP with JSON bodies, versioned by path, with server-sent events for live changes. It doesn't list the resources. This doc lists the resources the mockups need, so Phase 3a's OpenAPI document starts from them, and names the gaps the mockups exposed.

The paths are a sketch, not the contract. Phase 3a settles names and bodies in the OpenAPI document.

## Result

Every mocked command and screen maps to a resource in ADR-019's form, with no change to ADR-019. The mockups exposed four gaps, listed under [Gaps](#gaps). G1 is a design gap in how the daemon checks administrator authentication, and the rest are resources ADR-019 never named.

## Proofs

Each request carries one of these. The API checks the proof before it acts, and records it on the event (ADR-003).

| Proof | Mode | Who gives it | Used for |
| --- | --- | --- | --- |
| Socket peer | Local | Any process of the person's or the daemon's user, from the socket's peer credentials (ADR-019) | Reads, default-scope launches, stops, kills, narrowing, retries, `signal off` |
| Session | Server | A person signed in with OIDC, through a session cookie (ADR-010) | The same as socket peer, plus low-risk gate decisions from the client |
| Touch ID signature | Both | The host CLI, from the Secure Enclave key, over the request's digest (FR-CLI-3) | Every CLI gate decision, launch scope beyond the default, passkey enrollment |
| Passkey assertion | Server | The client, with a WebAuthn challenge over the gate decision's digest (ADR-010) | High-risk gate decisions from the client |
| Administrator authentication | Local | A macOS administrator at the Mac (SR-8). See G1. | Signal pairing and re-pinning, `signal on`, Touch ID key enrollment |
| Signal reply | Both | Not an API call. The gate service applies a checked reply itself (ADR-015). | Low-risk decisions, high-risk deny, stops |

## Commands and screens

| Mockup | Resource | Proof | Notes |
| --- | --- | --- | --- |
| `grapple run`, web goal start | `POST /v1/goals` | Socket peer or session. Touch ID signature, or a passkey assertion in the client, for scope beyond the default. | Returns the goal, its root node, and its first run. A refusal without a goal returns an error body with a code, e.g. `signature_required` ([CLI 10](cli/10-errors.md)). A Workcell check failure returns a goal that ends `failed`. |
| Web goal start from a template | `GET /v1/templates` | Session | New. FR-MB-4 names saved templates. The CLI has no template command yet. |
| `grapple status` | `GET /v1/goals`, `GET /v1/goals/{id}`, `GET /v1/nodes/{id}`, `GET /v1/runs/{id}`, `GET /v1/runs?goal=` | Socket peer or session | Views built from the log (FR-OB-6). Usage objects carry `"source": "harness-reported"`. |
| `grapple logs`, `logs --json` | `GET /v1/events?goal=&node=&run=&type=&since=&until=` | Socket peer or session | JSON Lines in `seq` order with the ADR-003 envelope. `--all` and `--type` are filters. |
| `grapple logs -f`, web live log, web inbox updates | `GET /v1/events/stream` with the same filters | Socket peer or session | Server-sent events. `Last-Event-ID` carries `seq`, so a client resumes without gaps (FR-OB-3). |
| `grapple gates`, web gate page | `GET /v1/gates`, `GET /v1/gates/{id}` | Socket peer or session | A gate carries its grant, risk, node, scope version, expiry, and decision digest (ADR-022). |
| `grapple approve`, `grapple deny`, web approve, narrow, and deny | `POST /v1/gates/{id}/decisions` | Touch ID signature from the CLI. Session for low-risk in the client. Passkey assertion for high-risk in the client. | The body names the decision, any narrowing, the digest it covers, and the proof. A stale digest returns an error with the new scope version ([CLI 05](cli/05-low-risk-gate.md)). |
| Web passkey step-up | `POST /v1/gates/{id}/step-up` | Session | New. Returns WebAuthn options whose challenge covers the decision's digest, including any narrowing the person chose. |
| `grapple narrow` | `POST /v1/nodes/{id}/scope-changes` | Socket peer or session | Narrowing only. A change that widens scope is refused and goes through a gate. |
| `grapple kill`, web subtree stop | `POST /v1/goals/{id}/kill`, `POST /v1/nodes/{id}/kill`, `POST /v1/runs/{id}/kill` | Socket peer or session | Stops every descendant that hasn't ended, including ones spawned after the confirmation screen loaded (FR-GR-5). |
| `grapple retry` | `POST /v1/nodes/{id}/retries` | Socket peer or session | Same scope or narrower only (FR-LC-5). |
| `grapple import` | `POST /v1/imports`, `GET /v1/imports/{id}` | Socket peer | Local mode only in Phase 3. Returns the refs written and the flagged files (FR-EX-8). `--unverified` is a field. |
| `grapple accounts` | `GET /v1/accounts` | Socket peer or session | Holds, reset times, and slots in use (FR-AC-1, FR-AC-2). |
| `grapple hosts`, `hosts add` | `GET /v1/hosts`, `POST /v1/hosts` | Socket peer to read. Administrator authentication to add (ADR-023). | New. `setup` uses the same resource. |
| `grapple signal status`, `off`, `on` | `GET /v1/signal`, `POST /v1/signal/off`, `POST /v1/signal/on` | Socket peer for status and off. Administrator authentication for on (FR-GC-6). | |
| `grapple signal setup` | `POST /v1/signal/pairings`, `GET /v1/signal/pairings/{id}` | Administrator authentication | New. Pairing takes minutes and several steps, so it is a resource with a state the CLI follows on the event stream. |
| `grapple key status`, `key enroll`, `setup` | `GET /v1/keys`, `POST /v1/keys` | Socket peer to read. Administrator authentication or the enrolled key's signature to enroll (FR-CLI-3). | `setup` also creates the daemon's user and launchd job, which happens outside the API. |
| `grapple version` | `GET /v1/version` | Socket peer or session | The CLI checks that it matches the daemon in local mode (ADR-019). |
| Web inbox | `GET /v1/inbox` | Session | New. A view of pending gates, questions, failures, and recently ended goals, built from the log. The client could build it from `GET /v1/gates` and `GET /v1/goals`, but one view keeps the order the same in every client. |
| Web graph and goal pages | `GET /v1/goals/{id}` with its node tree | Session | The tree comes with the goal, so the graph needs no second request. |
| Web push | `POST /v1/push-subscriptions`, `DELETE /v1/push-subscriptions/{id}` | Session | New. Server mode only (FR-MB-2). |
| Web passkey enrollment | `POST /v1/passkeys` | A Touch ID signature from the host CLI (ADR-010) | New. Server mode only. |
| Web sign-in | OIDC routes under `/v1/auth/` | None before sign-in | Server mode only (FR-TN-2). |
| Web offline mode | None | None | The service worker serves the last responses it cached. The banner's sync time is the time of the last event it received. |
| Signal messages and replies | None | Signal reply | The gate service sends and checks Signal messages itself. Their effects show up as events, e.g. `signal.received` and `gate.decided`. |
| `grapple log export`, `log import` | `GET /v1/events?format=jsonl`, `POST /v1/events/imports` | Socket peer, and an empty control plane for import | Not mocked. ADR-019 names both commands. |

## Gaps

- **G1. How the daemon checks administrator authentication.** SR-8 and FR-GC-6 require administrator authentication for Signal pairing, re-pinning, and `signal on`, "not a cached sudo session". ADR-023 requires it for declaring a host. The CLI mockups show a macOS administrator dialog. But the CLI runs as the person, so a dialog in its process proves nothing to the daemon, and TM-16 already notes that the person's processes can show a fake one. The daemon needs a proof it can check. One option is a helper that launchd runs as root. The helper asks for the authorization right itself, with no shared credential cache, and then calls the daemon, which checks that the caller's user ID is 0. Phase 3a needs to pick a mechanism, record it in ADR-004 or a new ADR, and add it to the threat model.
- **G2. Resources ADR-019 never named.** Declared hosts, templates, the inbox view, passkey step-up and enrollment, push subscriptions, and Signal pairing. Each fits ADR-019's form. The OpenAPI document adds them in the phase that needs them, i.e. Phase 3a for declared hosts and Signal pairing, and Phase 5 for the rest.
- **G3. What a Touch ID signature covers.** The CLI signs a decision's digest. The API needs one canonical encoding of each signed request, i.e. gate decisions, launches beyond the default scope, key enrollment, and passkey enrollment, so the CLI and the daemon hash the same bytes. Phase 3a defines it with the OpenAPI document.
- **G4. Errors.** The mockups show errors with a stable code and a message, e.g. `signature_required`, and a usage exit status for an unknown ID. The API needs one error body for every resource, and a table from error codes to the CLI's exit codes (FR-CLI-7).
