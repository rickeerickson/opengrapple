# AGENTS.md

Shared guidance for Codex and Claude Code in this repository. `CLAUDE.md`
imports this file. Edit this file, not `CLAUDE.md`, when the shared guidance
changes.

## What this repo is

Grapple is a graph-based agent harness. Agent workflows are modeled as nodes
and edges and run with the `grapple` CLI. The repo holds only the CLI skeleton
so far; the graph model, node types, and model-provider integration are not
written yet.

## Names

- Grapple is the product name and the CLI binary (`cmd/grapple`).
- OpenGrapple is the repo name and the namespace for the future GitHub org,
  package names, and domain.
- The module path is `github.com/rickeerickson/opengrapple`. The repo will
  move to an `opengrapple` GitHub org later. Change the module path before
  the first tagged release, either to the org path or to a vanity path on an
  owned domain, so importers never see a path change.

## Commands

```bash
./build_and_test.sh                         # full gate: gofmt, go vet, golangci-lint, go test -race, gate tests, shellcheck, markdownlint
./build_and_test.sh --no-auto-fix           # skip the markdownlint --fix pass
./build_and_test.sh --list                  # list the files the gate checks
go test -race -run TestRun ./cmd/grapple    # single test
bash tests/gate_test.sh                     # tests for the gate's file discovery
go run ./cmd/grapple version
```

## Layout

- `cmd/grapple`: the CLI entry point. `run(args, stdout, stderr)` returns the
  exit code, so tests call it directly without a subprocess. Exit codes are 0
  for success and 2 for usage errors.
- Library code goes under `internal/` until a package is meant for outside
  importers.
- `tests/gate_test.sh`: tests for `build_and_test.sh`. They source the gate
  in scratch git repos and run one check at a time. The gate must refuse to
  run outside a git work tree, since it finds files with `git ls-files`.

## Conventions

- Run `./build_and_test.sh` before every commit; it must pass.
- Tests are table-driven and call functions directly. `go test` makes no
  network calls and no real model-provider calls; use fakes.
- Commits use Risk-Aware Commit Notation. Load the `commit` skill before
  writing a commit message.
- Prose is flat and direct: active voice, no em dashes, no emoji, bullets over
  paragraphs for details.
