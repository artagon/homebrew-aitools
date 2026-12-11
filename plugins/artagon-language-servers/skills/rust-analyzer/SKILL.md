---
name: rust-analyzer
description: Uses rust-analyzer for Rust definition lookup, references, type information, and trait implementations in Cargo workspaces. Use when resolving feature-gated or macro-heavy Rust code. Do not use for Rust Glancer cache diagnostics.
compatibility: Requires the rust-analyzer binary and a stdio LSP client. Cargo projects need their existing toolchain and matching rust-src.
---

# Rust Analyzer

Skill marker: `artagon-language-servers/rust-analyzer/v1`.

## Setup

Use the active project client by default. Install, configure, or start a
server only when requested. Use the tap binary to avoid picking up a
different rustup or editor-managed build.

```sh
brew install artagon/aitools/rust-analyzer
"$(brew --prefix artagon/aitools/rust-analyzer)/bin/rust-analyzer" --version
```

For stdio LSP, run `rust-analyzer` with no arguments. Resolve its absolute
path before giving it to the client. Open the Cargo workspace root and use its
intended toolchain, target, and feature set. Confirm that the toolchain and
`rust-src` are available before starting a new session. The upstream binary
can invoke rustup if sources are missing, and Cargo may fetch dependencies.

## Navigate

1. Open a Rust file in the workspace. Run Go to Definition on an imported
   symbol, then Find References on a known declaration. Confirm a known
   cross-file usage resolves.
2. Use hover to check the resolved type. Use Go to Implementation for a trait
   or a trait method. Open the reported source before drawing conclusions.
3. If results are missing, check the Cargo root, features, target, and
   indexing status. Rust Analyzer is the first choice for Cargo and macro
   awareness, but initialization can take time in a large workspace. When
   LSP is unavailable, use source search to collect candidates and label
   them as unconfirmed references.

[Rust Analyzer manual](https://rust-analyzer.github.io/book/),
[configuration](https://rust-analyzer.github.io/book/configuration.html),
[upstream sysroot behavior](https://github.com/rust-lang/rust-analyzer/blob/2026-12-07/crates/project-model/src/sysroot.rs#L467-L489).

## Harmless invocation

Example: `rust-analyzer find the definition of Config::load in the active Rust workspace`.

Use the active client and read the reported source. If no client is
available, use source search. Report `mutations=none`.

## Output contract

Return the workspace root, symbol, resolved file and line, and the relevant
target or feature limits. Identify any result that comes from source search.
