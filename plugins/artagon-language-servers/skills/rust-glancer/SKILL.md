---
name: rust-glancer
description: Evaluates Rust Glancer for definition lookup, references, and hover in Cargo workspaces with a disk-backed index. Use when testing an alternate Rust language server for restart latency or idle memory. Do not use for authoritative proc-macro navigation.
compatibility: Requires the rust-glancer binary and a stdio LSP client. Use the project's existing Cargo toolchain and matching rust-src.
---

# Rust Glancer

Skill marker: `artagon-language-servers/rust-glancer/v1`.

## Setup

Use the active project client by default. Install, configure, or start a
server only when requested.

```sh
brew install artagon/aitools/rust-glancer
"$(brew --prefix artagon/aitools/rust-glancer)/bin/rust-glancer" --version
```

For stdio LSP, run `rust-glancer lsp` using the resolved tap executable.
Verify that the Cargo workspace has its toolchain and `rust-src`.
Try Rust Glancer as the active Rust server in a project-scoped session, so
definition and diagnostics results can be attributed to it.

## Navigate

1. Open the Cargo workspace root and wait for project readiness. Run Go to
   Definition and hover on a known cross-crate call. Check Find References
   against a known usage and open the reported file.
2. For a startup comparison, measure first launch and launch with an
   existing index on the same checkout. Rust Glancer reuses data from a
   disk cache. Results depend on the workspace and cache state.
3. For missing results, check workspace state and try the client's reindex
   operation if a refresh was requested. Use Rust Analyzer for a
   proc-macro-generated symbol or whenever Rust Glancer misses a known
   reference. Confirm the location before treating it as an edit target.

[Rust Glancer installation](https://rust-glancer.github.io/docs/usage/INSTALL.html),
[index and navigation changes](https://rust-glancer.github.io/changelog/0-5-0/),
[project limitations](https://rust-glancer.github.io/docs/usage/LIMITATIONS.html).

## Harmless invocation

Example: `rust-glancer show the installed version and stdio launch command`.

Inspect the installed tap binary with `--version` and `lsp --help`. Report
`mutations=none`.

## Output contract

Return the version, workspace root when applicable, and evidence from the
requested query. If comparing startup, state the cache condition and what
was measured. Identify any location verified with Rust Analyzer.
