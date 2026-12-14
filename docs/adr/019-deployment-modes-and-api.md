# ADR-019: Deployment modes and API

- Status: Accepted by the maintainer on 2026-12-11. Wording updated for Workcell v2 by ADR-021 on 2026-12-14.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-DP-1 to FR-DP-4, FR-EX-4, FR-TN-2, FR-OB-3, FR-MB-8, FR-CLI-3, FR-CLI-7, NFR-5, NFR-9, ADR-003, ADR-004, [architecture.md](../architecture.md)

## Context

Grapple ships two modes, and every release supports both (FR-DP-1). The CLI, the Phase 5 mobile/web client, and runners all reach the control plane. If the two modes had different interfaces, server work would drift away from local mode, and the CLI would carry two code paths. Phase 3 builds only local mode, so the API it builds has to serve server mode later without a redesign (FR-DP-2).

## Decision

- **One binary.** The `grapple` binary holds the CLI and every server role, and subcommands pick the role.
  - `grapple serve` runs the control plane and the Mac runner in one process. This is local mode's daemon (ADR-004).
  - From Phase 4, `grapple serve --role control-plane` runs only the control plane. `grapple serve --role runner` runs only a runner that connects out to a control plane. The container images run these.
- **One API.** Resources over HTTP with JSON bodies, versioned by path (`/v1/...`). The contract is an OpenAPI document in the repo. Contract tests run the CLI suite against the local daemon, and from Phase 4 against a server-mode control plane (FR-DP-2).
  - Live events stream as server-sent events (FR-OB-3).
  - A CLI command's `--json` output is the API's own JSON for that resource (FR-CLI-7).
- **Transport.**
  - **Local mode.** HTTP over a Unix domain socket, in a directory owned by the daemon's user. Only the daemon's user and the person's user can connect, through a shared group. Grapple opens no TCP listener, since nodes reach their MCP endpoints over their runs' stdin and stdout (FR-DP-1, ADR-021). The daemon reads the caller's user ID from the socket's peer credentials and records it on each event.
  - **Server mode.** HTTPS on the tailnet only, with a Tailscale certificate and no public address (FR-MB-8).
- **Authentication.**
  - **Local mode.** Socket permissions admit the person. Gate decisions and launch scope beyond the default need the Touch ID signature (FR-CLI-3), so any other process running as the person gets no more than the default scope (ADR-004).
  - **Server mode.** People authenticate with OIDC, and runners with a credential issued at enrollment (FR-TN-2). High-risk grants still need the CLI's Touch ID signature or the client's passkey step-up (FR-GT-7).
- **Runner protocol.** A runner holds one outbound connection to the control plane. It receives start and stop instructions on that connection and streams events back (FR-EX-4). In local mode, the Mac runner talks to the control plane through an in-process implementation of the same interface, so the runner code is the same in both modes.
- **Moving between modes.** `grapple log export` writes the event log as JSON Lines in sequence order, and `grapple log import` loads it into an empty control plane. Every view rebuilds from the log (ADR-003).

## Alternatives considered

- **gRPC.** It lost because browsers need gRPC-web and a proxy for it, and the mobile/web client is a first-class client. It is also harder to inspect by hand than HTTP and JSON.
- **Connect RPC with protobuf schemas.** It generates typed Go and TypeScript clients and works from browsers. It lost narrowly, because it adds the protobuf toolchain for one maintainer, and OpenAPI also generates clients for both sides. It's worth revisiting if the schema changes often.
- **Separate binaries, e.g. `grapple` and `grappld`.** They lost for now. One binary keeps the Mac install to one file (NFR-5), keeps the CLI and the daemon on the same version, and roles fit in subcommands. Revisit if the control plane image should drop the CLI or the Mac-only code.
- **A localhost TCP port in local mode.** It lost because any process of any user on the Mac could connect. A socket gets access control from the file system and gives the caller's identity through peer credentials.
- **A different API per mode.** FR-DP-2 rules it out.

## Consequences

- Phase 3a builds the socket server, the OpenAPI document, and the contract tests. The runner interface exists from 3a, so Phase 4 can move it out of process.
- Setup creates the shared group for the socket, which needs administrator authentication, like the rest of ADR-004's setup.
- Breaking API changes need a new version path. In local mode the CLI and the daemon always match. In server mode the control plane serves each version its runners and clients still use.
- Browsers' `EventSource` can't set request headers, so the Phase 5 client authenticates its event stream with a session cookie.

## Open questions

- The runner connection's transport, decided in Phase 4: a WebSocket, an HTTP/2 stream, or server-sent events with POSTs back.
- Whether the Mac in server mode runs only a runner or also a local control plane for offline use, decided in Phase 4.
