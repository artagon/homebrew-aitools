# Tree-sitter Grammars & `ast-grep` Integration for Formal Verification Languages

> **Verified date:** `2026-12-16` against local `ast-grep 0.51.3` (`artagon/aitools/ast-grep-valhalla`), `tree-sitter 0.27.2`, `ast-grep` 0.51.3 upstream source (`crates/dynamic`, `crates/core`, `crates/cli`), GitHub repositories, and `NixOS/nixpkgs` (`pkgs/by-name/tr/tree-sitter/grammars/`).

## 1. Architecture Verdict

- **Do NOT fork or modify `artagon/homebrew-aitools/Formula/ast-grep-valhalla.rb`.** `ast-grep 0.51.3` (`tree-sitter 0.27.2` runtime) supports **ABI 13–15** natively via `sgconfig.yml` `customLanguages` (`libraryPath`, `languageSymbol`, `extensions`, `expandoChar`, `outlineRules`). None of TLA+, Lean 4, Dafny, or Quint are built-in languages in `ast-grep`, so dynamic loading works without patching `ast-grep` and avoids compiling `hath995/tree-sitter-dafny`'s **55.6 MB** `src/parser.c` into `ast-grep-valhalla`.
- **Tap & Flake Placement:** Package all 5 formal grammars in **`artagon/homebrew-formal`** (compiling checked-in `src/parser.c` + `src/scanner.c` directly with `ENV.cc -std=c11 -O2 -fPIC -shared -Isrc` into `lib/libtree-sitter-<lang>.{dylib,so}`, mirroring `Formula/tree-sitter-java-valhalla.rb` without requiring `tree-sitter-cli` at build time) and in **`artagon/formal-nix`** (via `pkgs.tree-sitter.buildGrammar` plus a `formal-ast-grep-config` derivation generating an exact `sgconfig.yml` pointing at `${pkgs.tree-sitter-*}/parser`).
- **Policy Gate:** `ast-grep 0.51.3` defaults `--custom-languages` to `ignore` across `run`, `scan`, `test`, `outline`, and `lsp`. All scripts and skills MUST pass `--custom-languages allow` against an explicit config (never auto-mutating global trust state).

## 2. Verified Grammar Matrix (5 Languages)

| Language | Recommended Repo | Pin (Tag / HEAD SHA, Date) | License | ABI | Build Sources | `nixpkgs` Status & Gap |
| :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| **TLA+ / PlusCal** | [`tlaplus-community/tree-sitter-tlaplus`](https://github.com/tlaplus-community/tree-sitter-tlaplus) | Tag `1.5.0` (`8a8413f1d08e`) + 3 upstream patches (`2d831940` `tree-sitter.json`, `8d749f9a` & `add40814` `scanner.c` UB fixes; `main` `2026-02-17`) | `MIT` | **14** | `src/parser.c` + `src/scanner.c` | Packaged at `1.5.0` + `2d831940`; missing the 2 Jan/Feb 2026 `scanner.c` UB fixes |
| **TLA+ `.cfg`** | [`Akanoa/tree-sitter-tlaplus-cfg`](https://github.com/Akanoa/tree-sitter-tlaplus-cfg) | Commit `afc588ce622a` (`2026-02-15`, no tags yet) | `BSD-3-Clause` | **14** | `src/parser.c` only | Absent from `nixpkgs` |
| **Lean 4** | [`Julian/tree-sitter-lean`](https://github.com/Julian/tree-sitter-lean) | Commit `eb87b4b1387e` (`2026-12-01`, no tags yet; `Cargo.toml` `0.2.0`) | `MIT` | **15** | `src/parser.c` + `src/scanner.c` | **Stale** in `nixpkgs` (`efe6b871`, 2024 pre-rewrite orphan commit, ABI 13) — override in `formal-nix` |
| **Dafny** | [`hath995/tree-sitter-dafny`](https://github.com/hath995/tree-sitter-dafny) | Commit `8085572ab23b` (`2026-06-30`, no tags yet; 98.5%–100% pass across 1,400+ files) | `MIT` | **14** | `src/parser.c` (55.6 MB, `#pragma optimize off`) + `src/scanner.c` | Absent from `nixpkgs` |
| **Quint** | [`LegacyCodeHQ/tree-sitter-quint`](https://github.com/LegacyCodeHQ/tree-sitter-quint) | Tag `v0.34.0` (`99832588947b`, tracks Quint `0.34.0`; `livecheck` regex `/^v?(\d+(?:\.\d+)+)$/` to ignore `zed-v*`) | `Apache-2.0` | **15** | `src/parser.c` + `src/scanner.c` + `src/quint_{034_atn,boundaries,scanner_boundary_state}.h` | **Stale** in `nixpkgs` (uses scannerless `gruhn/tree-sitter-quint`, ABI 14) — override in `formal-nix` |

### Rejected Alternatives (Verified)
- `predictable-machines/lean4-tree-sitter`: Lean 4 FFI bindings to the C `tree-sitter` runtime, not a grammar.
- `exercism/tree-sitter-lean4`: Treats tactic proofs and macros as opaque tokens; `fork-svg/tree-sitter-lean`: no scanner, zero fields, no tests.
- `alschena/tree-sitter-dafny`, `kiryls/tree-sitter-dafny`: Unlicensed and stale; `oscar-bender-stone/tree-sitter-dafny`: no scanner, zero fields; `timothyckl/tree-sitter-dafny`: identical parser without `Cargo.toml`, queries, or tests.
- `gruhn/tree-sitter-quint`: Stale ABI 14 without scanner; `zdavison/tree-sitter-quint`: shallow 14-state grammar; `kajisha/quint-tree-sitter`: older Quint `0.32.0` target without `Cargo.toml`/`outline.scm`.

## 3. `ast-grep` `customLanguages` & `expandoChar` Rules

- **Mandatory `expandoChar: _`** across all 5 languages (none allow `$` in identifiers).
- **Lean 4 warning:** Do **not** use `µ` (`U+00B5`, rejected by `Julian/tree-sitter-lean/src/scanner.c`) and do **not** use `μ` (`U+03BC`, collides with Mathlib measures). Single `_` is `hole`, while 2+ char `_A`, `__`, `___` lex cleanly as `_plain_ident`. Spaced `f $ g x` and lowercase macro `$x` are untouched by `metaVarChar: $`.
- **TLA+ warning:** TLA+ identifiers require at least one ASCII letter (`[0-9_]*[A-Za-z][A-Za-z0-9_]*`). `$A`, `$$A`, `$$$A`, `$_X`, and `$$$_X` parse cleanly, while bare `$_` (`__`) and `$$$` (`___`) fail to parse — **all TLA+ `ast-grep` rules MUST write `$_X` / `$$$_X`**.
- **`.cfg` scoping:** `tlaplus_cfg` targets `.cfg`, so polyglot repos MUST scope `languageGlobs` or rule `files:` paths to TLA+ directories.

| Key | `languageSymbol` | `extensions` | `expandoChar` | Key Anti-Cheat / Audit Targets |
| :--- | :--- | :--- | :---: | :--- |
| `tlaplus` | `tree_sitter_tlaplus` | `[tla]` | `_` | `ASSUME FALSE`, tautological invariants, unguarded `UNCHANGED` omissions |
| `tlaplus_cfg` | `tree_sitter_tlaplus_cfg` | `[cfg]` | `_` | Missing `INVARIANTS`/`PROPERTIES`, `CHECK_DEADLOCK FALSE` |
| `lean` | `tree_sitter_lean` | `[lean]` | `_` | `sorry`, `admit`, `axiom`, `@[implemented_by]`, `@[extern]`, `@[csimp]`, `unsafe` |
| `dafny` | `tree_sitter_dafny` | `[dfy]` | `_` | `{:verify false}`, `{:axiom}`, `assume`, `expect`, bodyless lemmas/methods |
| `quint` | `tree_sitter_quint` | `[qnt, quint]` | `_` | Vacuous `val inv = true`, unused `action` branches |

## 4. Beads Epic `E9` (`E9.1`–`E9.7`) — Orthogonal Extension

| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E9.1` | `F` | `P2` | Author `Formula/tree-sitter-tlaplus.rb` (`1.5.0` + 3 upstream patches) & `Formula/tree-sitter-tlaplus-cfg.rb` (`afc588ce`) + Bats tests | `E1.4` | `Formula/tree-sitter-tlaplus*.rb`, `tests/formulae/tree-sitter-tlaplus*.bats` | `brew style`/`audit`/`livecheck`; `tree-sitter parse --lib-path` + `ast-grep --custom-languages allow` (`$_X`/`$$$_X`) |
| `E9.2` | `F` | `P2` | Author `Formula/tree-sitter-quint.rb` (`LegacyCodeHQ` `v0.34.0`, regex livecheck excluding `zed-v*`) + Bats test | `E1.4` | `Formula/tree-sitter-quint.rb`, `tests/formulae/tree-sitter-quint.bats` | `brew style`/`audit`/`livecheck`; `tree-sitter parse` + corpus + `ast-grep` smoke match |
| `E9.3` | `F` | `P2` | Author `Formula/tree-sitter-lean.rb` (`Julian/tree-sitter-lean` `eb87b4b1`, ABI 15) + Bats test | `E1.4` | `Formula/tree-sitter-lean.rb`, `tests/formulae/tree-sitter-lean.bats` | `brew style`/`audit`; `tree-sitter parse` + corpus + `ast-grep` match (`f $ g x`, `sorry`, `@[implemented_by]`) |
| `E9.4` | `F` | `P2` | Author `Formula/tree-sitter-dafny.rb` (`hath995` `8085572a`, benchmark 55.6 MB `parser.c` compile RAM/time & bottle size across 3 arches) + Bats test | `E1.4` | `Formula/tree-sitter-dafny.rb`, `tests/formulae/tree-sitter-dafny.bats` | `brew style`/`audit`; 3-arch RAM/size check; `tree-sitter parse` + `ast-grep` match (`{:verify false}`, `assume`) |
| `E9.5` | `F` | `P2` | **Publish Train E:** Publish all 5 grammar formulae one-by-one via `publish.yml` with immediate per-formula companion docs/Bats PRs | `E7.2`, `E9.1`, `E9.2`, `E9.3`, `E9.4` | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/tree-sitter-*/AGENTS.md` | Per-formula `publish.yml` green all 3 tags + `verify-provenance.sh --offline --require-cosign --all-tags` + `tap_docs.bats` |
| `E9.6` | `N` | `P2` | Package all 5 grammars (`buildGrammar`) + `pkgs/formal-ast-grep-config/` (`sgconfig.yml` generator) + `checks/tree-sitter-ast-grep.nix`, wired into `devshells/{tlaplus,lean,dafny,formal}.nix` | `E1.5`, `E3.7`, `E4.2`, `E5.5` | `pkgs/tree-sitter-*/**`, `pkgs/formal-ast-grep-config/**`, `checks/tree-sitter-ast-grep.nix`, `devshells/*.nix` | `nix flake check` runs `ast-grep run --custom-languages allow` on `.tla`, `.cfg`, `.lean`, `.dfy`, `.qnt` fixtures on all 3 systems |
| `E9.7` | `A` | `P2` | Add structural `ast-grep` anti-cheat rule packs referenced by `artagon-{dafny,lean,tlaplus}` audit skills (explicit `--custom-languages allow`, zero auto-trust) | `E6.7`, `E9.5`, `E9.6` | `plugins/artagon-{dafny,lean,tlaplus}/**`, `tests/plugin-evals/artagon-*/**` | `ast-grep test --custom-languages allow` positive & negative controls + `plugin_apm_packaging.bats` green |
