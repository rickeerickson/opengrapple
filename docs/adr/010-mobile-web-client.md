# ADR-010: Mobile/web client

- Status: Proposed. The Phase 2 tests confirm or change it, and the maintainer accepts it before Phase 5 starts.
- Date: 2026-12-20
- Needed by: Phase 5
- Related: FR-MB-1 to FR-MB-8, FR-OB-3, FR-GT-7, FR-TN-2, SR-5, ADR-015, ADR-019, [web prototype](../ux/web/README.md)

## Context

Server mode needs a client for the phone and the browser (FR-MB-1 to FR-MB-8). It shows the inbox, the focused node view, and the graph, starts goals, and approves gates. It is the only server-mode channel that can approve a high-risk grant away from the Mac, so it needs a presence check that Signal can't give (FR-GT-7). One maintainer builds and runs it, and it must reach the control plane only over Tailscale (FR-MB-8). Local mode doesn't use it (FR-DP-1).

Phase 2 mocks the client up as static pages in [docs/ux/web/](../ux/web/README.md) and tests it on the person's own tasks. This ADR records the default form now, so the tests have something concrete to confirm or change.

## Decision

- **A progressive web app.** The control plane serves the client's static files and the API from the same origin, on HTTPS over the tailnet with a Tailscale certificate and no public address (FR-MB-8, ADR-019). The person adds it to the phone's Home Screen.
- **Sign-in.** The person signs in with OIDC (FR-TN-2). The client then holds a session cookie marked `Secure`, `HttpOnly`, and `SameSite=Strict`, which also authenticates the event stream, since `EventSource` can't set headers (ADR-019).
- **Live state.** The client reads views through the API and follows the event stream for changes (FR-OB-3). It shows harness-reported numbers with a "reported" tag, and agent text apart from Grapple's own text (FR-GC-5).
- **Passkey step-up for high-risk grants.** The client shows the full grant in Grapple's own text, then asks for a WebAuthn assertion with user verification required. The challenge covers the gate decision's digest, i.e. the grant, the node, and the scope version (ADR-022), so the assertion approves only the grant on screen. The control plane checks the assertion before it records the decision. Low-risk decisions need only the session.
- **Passkey enrollment.** A passkey is enrolled only through a request the host CLI signs with the Touch ID key (FR-CLI-3). A stolen session or OIDC login alone can't add a passkey.
- **Push.** The client subscribes to Web Push for gates and failures (FR-MB-2). A notification carries Grapple's own text only, never agent text, and opening it loads the details over the API.
- **Offline.** A service worker keeps the app shell and the last state it read. Offline, or with the event stream disconnected, the client shows that state with the time of the last sync and disables every change (FR-MB-7). It never queues a decision or command to send later.

## Alternatives considered

- **A native iOS app.** It would get platform push and passkeys with no Home Screen step, and a better offline store. It lost for now, because it adds a second codebase, a second language, and App Store or TestFlight distribution for one maintainer, and the PWA covers FR-MB-1 to FR-MB-8. Revisit if the Phase 2 tests or Phase 5 show that Web Push or passkeys in an installed web app fall short on the person's phone.
- **Signal alone.** It lost because Signal can't give the presence check a high-risk grant needs (ADR-015), and a chat can't show a graph or a live log.
- **A passkey page served from the Mac.** This was FR-MB-9, withdrawn on 2026-12-11. ADR-015 rejected it because it needs a web server and an always-on address, which server mode provides.
- **A terminal client over SSH from the phone.** It lost because it can't receive push notifications, and it puts a shell on the phone one step from the host.

## Consequences

- FR-MB-1 to FR-MB-8 already describe a PWA, so no requirement changes.
- The control plane serves static files beside the API in server mode. Local mode serves neither.
- Phase 5 updates the threat model for the client, the session cookie, passkey enrollment, and the push service, which sees each notification's metadata (SR-5).
- On iPhone, Web Push reaches only a web app the person added to the Home Screen, so setup includes that step.

## Phase 2 test results

Pending. The [Phase 2 tests](../ux/tests/README.md) fill this in, flow F11 first.

## Open questions

- The client's framework and build, decided in Phase 5.
- Whether the graph view earns its place on a phone, or only on a tablet and desktop (FR-MB-6). The Phase 2 tests answer it.
- How much a notification shows on the lock screen, e.g. whether it names the node and the host. The Phase 2 tests answer it.
- How the person removes a lost phone's passkey from the host, decided with the Phase 5 threat model update.
