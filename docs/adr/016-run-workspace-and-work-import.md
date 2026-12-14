# ADR-016: Run workspace and work import

- Status: Accepted. The maintainer made this decision before the ADR was written, and this file records it. Wording updated for Workcell v2 by ADR-020 on 2026-12-14.
- Date: 2026-12-11
- Needed by: Phase 3
- Related: FR-EX-7, FR-EX-8, FR-CLI-8, ADR-004, fit question 5 in [plan Phase 1](../plan.md#phase-1-design)

## Context

A node edits a repo inside its sandbox, and that work has to reach the host. A git repo can carry code that runs on whoever uses it next: hooks, `core.fsmonitor` and other config, `.gitattributes` filters, CI workflows, build scripts, and agent instruction files. If the host ran git in a repo a node had written, a planted hook or config setting would run on the host with the host's credentials.

## Decision

- **Workspace.** Each run works on its own clone of a host-owned repo, on a new branch, never on the person's working checkout. The sandbox holds no push credentials.
- **Export.** Work leaves the sandbox only as a git bundle made inside it.
- **Import.** `grapple import` fetches the bundle into the host-owned repo, with object checks on, into a ref namespace for that run. It lists changed files that run code or steer agents.
- **No git in node-written repos.** Grapple runs no git command on the host against a repo a node wrote.
- **Next run.** The next run clones from the host-owned repo.

## Alternatives considered

- **Mount the person's working checkout.** This lost because a node could write `.git/hooks` and config that run the next time the person uses git.
- **A git worktree of the person's repo.** This lost because worktrees share the repo's `.git` directory, so it has the same problem.
- **Push from the sandbox to a remote.** This lost because it needs push credentials inside the sandbox (FR-EX-7).
- **Copy files out.** This lost because it drops history and still carries planted files, with no review step.

## Consequences

- **Host-owned repos are separate from the person's checkouts.** If the daemon's user runs Workcell (ADR-004), it owns them, and the person's work comes in as a git bundle too.
- **Flagged-file list.** The import lists CI workflows, build and package scripts, git hooks and config, `.gitmodules`, `.gitattributes`, `.envrc`, and agent instruction and settings files for the person to review (FR-EX-8).
- **The person pushes from the host** after review.
- **Fit question 5.** Under Workcell v2 the guest makes the bundle with git from a read-only tools cache, and `workcell pull` brings it to an empty staging directory the host reads (ADR-020).

## Open questions

- None. Fit question 5 is answered in [workcell-fit.md](../workcell-fit.md#5-writing-a-git-bundle-the-host-reads).
