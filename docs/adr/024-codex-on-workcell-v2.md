# ADR-024: Codex on Workcell v2

- Status: Proposed
- Date: 2026-12-22
- Needed by: Phase 3
- Related: FR-RN-1, FR-RN-2, FR-HA-5, FR-CR-2, SR-7, SR-9, ADR-013, ADR-020, ADR-021, ADR-022, [workcell-fit.md](../workcell-fit.md#other-findings), [design question D11](../ux/README.md#design-questions-from-drafting)

## Context

Phase 3a's demo has a Codex run review a Claude run's branch. ADR-021 leaves open how Codex runs, because Workcell `v2.0.0` pins no Codex release and supports no ChatGPT sign-in.

Upstream has moved since. A check on 2026-12-22 against `main` at `b5ba9e60` found:

- Workcell pins a signed Codex release, v0.179.0. `workcell update codex` installs it, and `v2.0.0` still refuses.
- `codex exec --json` runs in the guest with only `api.openai.com` allowed, and the proxy swaps an API key in for the placeholder. The check used a dummy key, so no model turn ran.
- Workcell still supports no subscription sign-in for any provider.

This ADR covers the Codex binary, its credential, and its egress. FR-HA-5 covers the adapter, and ADR-022 covers resume.

## Decision

- **Binary.** Codex comes from Workcell's own provider layer, as Claude Code does (ADR-020). Setup installs it, and every run's config sets the `[update]` channel to `"hold"`.
- **Pin.** Phase 3a moves the Workcell pin from `v2.0.0` to a release or commit that pins Codex, `b5ba9e60` or later. ADR-020 makes a pin move a reviewed change. The review repeats the live fit checks on the new commit. A tagged release is preferred if one exists by then.
- **Credential.** Each Codex run has one `[[secret]]` row, Workcell's `openai` row, on an OpenAI API key. The guest holds only the placeholder (FR-RN-2).
- **Egress.** Codex's harness base is `api.openai.com` alone. Workcell's provider file also names `auth.openai.com` and `chatgpt.com`, which serve a sign-in Grapple doesn't use.
- **ChatGPT subscription.** It waits until Workcell supports a sign-in. Moving to it is a later ADR.

## Alternatives considered

- **Keep `v2.0.0` and put Codex in the tools cache.** This was the only option on 2026-12-14. It lost because Grapple would have to fetch, check, and update the binary itself, and Workcell now does that from a signed manifest. It stays the fallback if the new pin fails a fit check.
- **Wait for a ChatGPT sign-in.** This lost because upstream gives no date, and Phase 3a's Codex demo would wait with it.
- **Leave Codex out of Phase 3.** This lost because running two vendors under one record is what the proof of concept shows.

## Consequences

- Codex runs bill per token on an API key, apart from any ChatGPT subscription.
- The CLI mockups show the Codex CLI in `grapple-tools`. They change to a Workcell layer once this is accepted.
- ADR-021's open question on Codex closes once this is accepted.
- `v2.0.0` to `b5ba9e60` also changes `workcell pull`, which now refuses every version-control directory, not only `.git`. Grapple's bundle is a plain file, so work import doesn't change.

## Open questions

- Whether a real key completes a model turn. The maintainer's key settles it in Phase 3a.
- How a run turns off Codex's web search, which SR-9 requires. Phase 3a tests it as the fit check did for Claude Code.
- Whether Codex needs `codex-code-mode-host`. The layer doesn't include it, and Codex warned that Code Mode is unavailable and went on.
