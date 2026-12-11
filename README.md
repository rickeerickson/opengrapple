# OpenGrapple

Grapple is a graph-based agent harness. Model agent workflows as nodes and edges, then run them with the `grapple` CLI.

## Status

Early development. The CLI has `version` and `help` only, and interfaces will change without notice.

## Install

Requires Go 1.27 or later.

```bash
go install github.com/rickeerickson/opengrapple/cmd/grapple@latest
grapple version
```

## Build and test

```bash
./build_and_test.sh                 # gofmt, go vet, golangci-lint, go test -race, gate tests, shellcheck, markdownlint
./build_and_test.sh --no-auto-fix   # same gate without the markdownlint --fix pass
go run ./cmd/grapple version
```

The gate needs these tools:

```bash
brew install go golangci-lint shellcheck
npm install -g markdownlint-cli2
```

## Names

- Grapple is the product and the CLI command.
- OpenGrapple is the repository name and the namespace for the future GitHub org, packages, and domain.

## License

MIT. See [LICENSE](LICENSE).
