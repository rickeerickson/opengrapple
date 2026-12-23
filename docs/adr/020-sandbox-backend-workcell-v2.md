# ADR-020: Sandbox backend on Workcell v2

- Status: Accepted by the maintainer on 2026-12-14. ADR-024 updated its Codex note on 2026-12-23.
- Date: 2026-12-14
- Needed by: Phase 3
- Supersedes: ADR-005, once accepted
- Related: FR-EX-1 to FR-EX-3, FR-EX-7, FR-EX-8, FR-RN-1, FR-RN-5, FR-DP-1, SR-4, SR-7, SR-8, SR-9, ADR-004, ADR-005, ADR-009, ADR-016, ADR-018, ADR-021, ADR-022, [workcell-fit.md](../workcell-fit.md), [Workcell `v2.0.0`](https://github.com/omkhar/workcell/tree/5a0008ef93b5f3dcd78ca7bf151a38f06e406115)

## Context

ADR-005 runs every harness in Workcell v1 strict mode, with a read-only container in a Colima profile only Grapple uses. On 2026-12-12 Workcell's maintainer replaced v1 with v2 (`omkhar/workcell` PR #1173, tag `v2.0.0`, commit `5a0008ef`). v2 removes the v1 tree, so every v1 path that ADR-005 and the earlier fit answers cite is gone. So are strict mode, Colima profiles, the per-session proxy container, and Docker.

v2 is one binary with no daemon.

- Each `workcell run` is its own supervisor process. It owns one microVM, and vsock is the only channel between host and guest.
- The proxy, resolver, and secret broker run inside the supervisor and are always on.
- Policy lives in TOML, and the guest holds only placeholder secrets.
- The guest works on a copy of the directory, and `workcell pull` brings the work back.
- `explain`, `verify`, `log`, `ls`, `stop`, and `rm` inspect and manage sessions.
- Workcell assumes root in the guest and trusts nothing there (`docs/threat-model.md:19`).

On 2026-12-12 a fit check re-answered every fit question against v2, with live runs on the maintainer's Mac ([workcell-fit.md](../workcell-fit.md)). On 2026-12-14 the maintainer chose to adopt v2, pinned at `v2.0.0` and built from source, with a stdio relay for MCP (ADR-021).

This ADR covers the sandbox: how Grapple installs and calls Workcell, what each run's guest gets, how work leaves it, and what Workcell proves on macOS. ADR-021 covers how Claude Code runs inside it, and ADR-022 covers how runs stop and resume. A citation in the form `path:line` is in Workcell's tree at `5a0008ef`.

## Decision

### One microVM per run

- Each run is one `workcell run` process, started by the Mac runner, with its own VM, proxy, resolver, and broker (`cmd/workcell/run_vm.go:42-66`). Grapple calls it through the sandbox backend interface (FR-EX-3), so Phase 4 can add ADR-018's Linux sandbox behind the same interface.
- `--allow` applies to one run, and a repository can't add an entry (`docs/policy.md:90-91`). Runs at once each get their own allowlist, so FR-RN-1's condition holds.
- Each run gets its own run directory, owned by the daemon's user, holding the run's clone. `workcell run` starts there, so `workcell ls` maps each session to its run by that directory.
- The guest's only channel to the host is the run's stdin, stdout, and stderr, which `workcell run` relays over vsock (`cmd/workcell/run_vm.go:141-185`). The guest reaches nothing on the host over the network (I4). ADR-021 carries the harness's output and the node's MCP calls on this channel.

### Pin and build

- Grapple pins Workcell at tag `v2.0.0`, commit `5a0008ef`, and builds it from source. The release ships `workcell-darwin-arm64` and `guest-arm64.img` but no kernel, and `pins/` has no kernel row. A session needs `vmlinux`, `initrd.cpio`, and `root.ext4` in the data directory (`cmd/workcell/data.go:131-138`).
- Setup builds the darwin arm64 binary with cgo and signs it ad hoc with the `com.apple.security.virtualization` entitlement, as Workcell's escape adapter does (`escape/sandbox/workcell_darwin.go:121-136`).
  - It builds the guest init and image tools, and fills the data directory the way that adapter does (`escape/sandbox/workcell_vm.go:128-180`).
  - The kernel comes from the adapter's pinned URL and SHA-256 (`escape/sandbox/workcell_darwin.go:20`), and the root image from `pins/debian.json`.
  - Setup installs the binary where only the daemon's user or root can write, since v2 makes no ownership check of its own.
- Claude Code arrives as a read-only layer. Workcell installs a layer only from a signed channel manifest, checked by SHA-256 (I14, `docs/providers.md:60-66`).
  - After setup installs the layer, every config Grapple writes sets the `[update]` channel to `"hold"`, so a session start fetches and applies nothing new (`cmd/workcell/update.go:96-125,247-251`).
  - The maintainer moves the pin or a layer as a reviewed change. Each run records the harness version from its first event (SR-7).
- Codex has no release in `pins/` at this commit (`pins/codex.json:27`). ADR-024 moves the pin in Phase 3a to a commit that has one.

### What the guest gets

- **A copy of the run directory.** The guest gets an ext4 copy at `/workspace`, `.git` included (`internal/workspace/workspace.go:4-11`). Grapple never passes `--mount`. It isn't available on macOS (`cmd/workcell/mount_darwin.go:10-12`), and under it a hook or git config the guest writes runs at the host's next git command (`docs/policy.md:54-56`).
- **A read-only tools cache.** The Debian slim guest has no `git`, `curl`, or `python3` ([workcell-fit.md](../workcell-fit.md#5-writing-a-git-bundle-the-host-reads)).
  - Setup fills a named cache, `grapple-tools`, in one session with `--cache grapple-tools:rw` and the Debian archive allowed. The cache holds git and what it needs, Grapple's launch wrapper, and ADR-021's relay.
  - Every run attaches it read-only with `--cache grapple-tools`. The drive's read-only flag enforces that (`cmd/workcell/cache.go:17-19`).
  - Any later session that names a cache can read it (I7), so the cache holds no secret. Refreshing it is a setup step the maintainer runs.
- **A non-root harness.** Workcell runs the guest command as uid 0 (`README.md:33-36`), and Claude Code refuses its no-prompt modes as root. Grapple's launch wrapper starts as the guest command, creates an unprivileged user, gives it the workspace copy, and runs the harness as that user (SR-4). Guest root isn't a boundary Grapple relies on, since Workcell assumes an attacker holds it.
- **Placeholder credentials.** The guest holds only a placeholder, `wcph-` and 32 hex digits, in the variable a `[[secret]]` row names. The proxy swaps in the real value only on a connection it terminates, to the bound host and header (`docs/policy.md:134-139`, I5, I6).
  - Grapple writes each run's bindings in a `config.toml` in a config directory per run, which only the daemon's user can write, and passes it with `XDG_CONFIG_HOME`.
  - The real value comes from a `keychain:` or `file:` source under the daemon's user (`docs/policy.md:118-124`). Phase 3a picks one after the fit question 8 spike, since a launchd job with no GUI session may not reach the login keychain.
  - ADR-021 decides which credential Claude Code gets.
- **The run's hosts.** Grapple passes each host in the run's scope with `--allow`, and the run's config has no `[network]` table. A bare name allows port 443, and the proxy terminates it (`docs/policy.md:21-22`). A repository's `workcell.toml` can only narrow the list (I13).

### How work leaves the guest

- Nothing the guest writes changes the run directory on the host.
- After the run stops, Grapple runs `workcell pull` from the run directory into a new, empty staging directory owned by the daemon's user. Pull writes the work tree, leaves out every `.git` component, and runs nothing from the guest (I8, `cmd/workcell/pull.go:55-79`, `cmd/workcell/pull_vm.go:32-44`).
- From the staging directory, Grapple takes only files at fixed paths: the git bundle (ADR-016) and, for native resume, the transcript (ADR-022). It opens each one relative to the staging directory's handle without following links, and accepts only a regular file under a size limit (TM-3).
- Grapple then runs `workcell rm` on the session. `workcell stop` and a killed supervisor each leave a temporary directory, and `rm` removes it (`cmd/workcell/session.go:22-24`).

### What Workcell proves on macOS

- Workcell's macOS gate enforces I2 (egress), I3 (DNS), I4 (private addresses), I6 (TLS termination), I7 (session isolation), I8 (safe pull), I11 (fail closed), I12 (hostile channel), and P1 (`docs/threat-model.md:47-48`, `escape/enforced-macos.txt`).
- It has no passing macOS test for I1 (host files), I5 (secrets), I9 (audit), I10 (resource caps), I13 (policy only narrows), or I14 (signed updates). The Linux gate enforces all fourteen.
- Workcell's contributing guide says the macOS gate path wasn't run when the guide was written (`CONTRIBUTING.md:28-29`). Its README says the macOS network path isn't there yet (`README.md:96-97`), but networking worked in every live run of the fit check.
- Grapple relies on I1, I5, and I9. Phase 3a's sandbox tests run on the Mac against the pinned build and check them as Grapple uses them.
  - A read outside the workspace copy fails (FR-EX-1).
  - A connection outside the allowlist fails (FR-EX-2).
  - The guest's environment, arguments, and files hold no credential bytes (SR-9).
  - `workcell verify` reports an edited log.
- These are Grapple's checks, not Workcell's escape suite. ADR-021's `explain` check also reads the clone's `workcell.toml`, so it shows a policy the repository widened, whether or not I13 holds.

### Upstream changes

- Workcell's product code is at its budget of 15000 lines, and its test code at 28495 of 28500, as `scripts/check.sh` printed in the fit check (`scripts/check.sh:116-117`). A new check, rule, or option must replace an old one or cite a defect that reached a user (`CLAUDE.md:21-23`).
- Grapple therefore designs around v2 as it is, and Phase 3 needs no Workcell change.
- A change Grapple proposes upstream, such as ADR-021's host service, goes to the Workcell repo under its rules, and names the lines it deletes.

## Alternatives considered

- **Pin Workcell v1 at `d52dc8f8`.** This lost because v2 replaced the whole v1 tree upstream, so a v1 pin gets no fixes. It keeps every v1 gap in the [v1 fit answers](https://github.com/rickeerickson/opengrapple/blob/449f6af8127e7dc375e80cf127d396e0d9a8f3ea/docs/workcell-fit.md).
  - MCP can't reach the host.
  - A session can't resume in a new sandbox.
  - A launch replaces the allowlist for every container in its Colima profile.
  - A new profile's first launch took 126 seconds.

  The Workcell changes Grapple proposed for v1, for MCP and for transcript export, no longer apply.
- **Adopt v2, but hold Phase 3b for an upstream host service.** A declared host service over vsock, option B2 in ADR-021, is cleaner than a relay. It lost because it waits on another maintainer and on a product budget that is already full. ADR-021 names it as the preferred later path.
- **The harnesses' own sandboxes.** As in ADR-005, these lost because each is configured per vendor and enforced by the harness it is meant to contain, which breaks [vision principle 2](../vision.md#principles).
- **Grapple's own VMs or containers.** These lost because Grapple would have to rebuild Workcell's host-side proxy, resolver, broker, and escape suite.
- **macOS `sandbox-exec` profiles.** As in ADR-005, these lost because the tool is deprecated and limits files per process, with no egress allowlist by host.
- **`IS_SANDBOX=1` instead of a non-root user.** With it set, Claude Code accepts its no-prompt mode as root, as the fit check showed. It lost because SR-4 asks for a non-root harness, and the user switch is one step in the wrapper.

## Consequences

- **Runs at once.** Each run has its own VM and allowlist, so FR-RN-1's one-sandbox fallback and the per-profile limits go away. An idle session used 50 MB of supervisor memory and 121 MB of VM process memory at the 1 GiB default, and a session started in 0.36 seconds ([workcell-fit.md](../workcell-fit.md#3-two-runs-with-different-allowlists)). Phase 3a sets a cap on runs at once from memory under real load.
- **Work comes back by pull.** The run directory on the host never changes during a run. Work reaches the host only through `workcell pull` and the bundle (ADR-016), and a node's work reaches its next session the same way (ADR-022).
- **Workcell's policy no longer shapes the harness.** v2 has no modes, no argument policy, and no reviewed inputs, and it doesn't block plugins, hooks, or settings files. Grapple sets the harness's flags and config itself (ADR-021). Settings and hooks a repository defines run inside the guest, within the sandbox's limits.
- **Credentials.** No Phase 3 sandbox holds a portable credential. A node can still use its credential through the proxy while it runs, so SR-9's limits still apply.
- **Not Mac-only.** v2 also runs sessions on Linux amd64 with KVM (`README.md:96`). Local mode stays on the Mac, and ADR-018 can weigh v2 for Linux runners.
- **Setup grows.** It needs Go and a C toolchain to build Workcell. It fetches the kernel and root image by pinned digest, fills the tools cache, and installs the harness layer.
- **A separate macOS user.** v2 has no Docker socket.
  - The supervisor's attach socket sits in a 0700 temporary directory under the invoking user's `TMPDIR` (`cmd/workcell/run_vm.go:142,244`).
  - Data and config live under that user's home (`cmd/workcell/data.go:19-32`).
  - Whether Apple's Virtualization framework starts a VM for a user with no GUI session, e.g. from launchd, is still fit question 8 (ADR-004).

## Changes to other documents

These go in with this proposal, because the maintainer chose v2 on 2026-12-14.

- **ADR index.** A narrow exception to the Changes rule, for wording that names an outside tool when the decision holds. ADR-004, ADR-009, and ADR-016 get their Workcell wording updated under it, each with a status note.
- **[workcell-fit.md](../workcell-fit.md).** Rewritten as the v2 answers, with v2 citations.
- **Plan.** The proof-of-concept environment, the fit questions and their answers, what follows from each "no", the 3a deliverables and fault list, the risks, and decisions 020 to 022.
- **Architecture.** The sandbox row, the local-mode diagram, the trust boundaries, and the wait and resume note.
- **Threat model.** TM-1, TM-9, TM-10, TM-11, TM-13, TM-18, TM-28, TM-29, and TM-30.
- **Requirements.** FR-RN-5, FR-DP-1, FR-DP-3, FR-EX-7, FR-EX-8, SR-4, SR-8, SR-9, and the credentials note.
- **Vision.** Workcell's row in the vendor table, the sandbox and egress bullets, the accepted risks, and the proof of concept.

## Open questions

- **Fit question 8.** Whether Workcell runs under the daemon's macOS user from launchd, with no GUI session, and reaches that user's keychain. It needs the maintainer's administrator authentication.
- **Workcell's macOS escape suite.** Whether the maintainer runs it once on the pinned build. It needs root-made `lo0` aliases, `pf` rules, and a root-owned helper (`escape/sandbox/workcell_darwin.go:35`), so it needs administrator authentication.
- **The cap on runs at once.** Phase 3a sets it from measured memory.
- **Linux runners.** Whether ADR-018 uses Workcell v2. Phase 4 decides.
