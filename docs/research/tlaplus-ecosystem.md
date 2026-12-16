# TLA+ Ecosystem (JVM, Native Non-JVM, Proofs, & Tooling) — Primary-Source Research

> **Verified date:** `2026-12-16` against `tlaplus/tlaplus`, `tlaplus/CommunityModules`, `tlaplus/tlapm`, `apalache-mc/apalache`, `tlaplus-x/tlx`, `fabracht/tla-rs`, `soasme/manyan`, `quint-co/quint`, `tlaplus/vscode-tlaplus`, `tlaplus-community/{tlauc,tree-sitter-tlaplus}`, `cvc5/cvc5`, `Homebrew/homebrew-core`, `Homebrew/homebrew-cask`, and `NixOS/nixpkgs`.

## 1. Two-Tier Ecosystem Overview (`2026`)

In late 2026, TLA+ tooling splits cleanly into **classic JVM/OCaml oracle tools** and a **new generation of native non-JVM checkers** that preserve TLC/Apalache semantics at 5×–40× speed:

| Tool | Repo | Version (Date) | Runtime / Lang | License | Role |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TLA+ Core (`tla2tools.jar`)** | [`tlaplus/tlaplus`](https://github.com/tlaplus/tlaplus) | Rolling **`v1.8.0`** (**force-moved tag**); pin immutable CalVer tags (e.g. `2026.12.16.022133`) | Java 11+ | `MIT` | Semantic oracle: `tlc2.TLC`, `tla2sany.SANY`, `pcal.trans`, `tla2tex.TLA`, `tlc2.REPL`, `formatter.Main` |
| **CommunityModules** | [`tlaplus/CommunityModules`](https://github.com/tlaplus/CommunityModules) | **`202612160103`** (`2026-12-16`) | Java 11+ | `MIT` | Essential stdlib extensions (`CommunityModules-deps.jar`, 4.9 MB) |
| **Apalache** | [`apalache-mc/apalache`](https://github.com/apalache-mc/apalache) | **`v0.63.0`** (`2026-11-10`) | Scala/Java 21+ (25 rec.) + bundled Z3 `4.14.1` & CVC5 `1.3.4` | `Apache-2.0` | Symbolic bounded/inductive model checker, Snowcat typechecker, JSON-RPC `server`, Quint IR & `tla-connect` interop |
| **TLAPS (`tlapm`)** | [`tlaplus/tlapm`](https://github.com/tlaplus/tlapm) | **`1.6.0-pre`** (`2026-12-16`) / `1.5.0` (`2022`) | OCaml 5.5 + Poly/ML Isabelle2025 + Z3 `5.4.1` + Zenon + LS4 | `BSD-2-Clause` (`translate/` `LGPL-2.1+LE`) | Interactive theorem prover for unbounded / infinite-state TLA+ proofs (+ `tlapm_lsp`) |
| **`tlx`** | [`tlaplus-x/tlx`](https://github.com/tlaplus-x/tlx) | **`v0.3.1`** (`2026-12-16`) | Native Rust + Cranelift JIT + C backend | `MIT` | High-speed `.tla`/`.cfg` model checker with **Lean 4-certified symmetry/projection reductions** (8× median speedup / 5.8× peak RSS drop vs TLC) |
| **`tla-rs` (`tla` + `tla-mcp`)** | [`fabracht/tla-rs`](https://github.com/fabracht/tla-rs) | **`v0.24.12`** (`2026-12-09`) | Native Rust (+ WASM) | `MIT OR Apache-2.0` | Lightweight practical-subset TLA+ checker + TUI (`-i`) + browser WASM explorer + **zero-network stdio `tla-mcp`** |
| **`manyan`** | [`soasme/manyan`](https://github.com/soasme/manyan) | **`v0.29.2`** (`2026-12-16`) | Pure C11 (`manyan.c`, zero deps) + Lean 4 ref semantics | `MIT` | Drop-in TLC `1.8.0`-compatible checker (5×–40× speedup) + experimental Apalache `0.63.0` `-symbolic`/`-typecheck` + `-fmt`/`-lint` |
| **Quint** | [`quint-co/quint`](https://github.com/quint-co/quint) | **`v0.35.0`** (`2026-11-27`) | TypeScript / Node | `Apache-2.0` | Modern TLA+-family spec language; simulator + PBT + TLA+ export + Apalache backend (**already in `homebrew/core`**) |
| **`tlauc` / `tree-sitter-tlaplus` / `tlafmt`** | `tlaplus-community/{tlauc,tree-sitter-tlaplus}`, `domodwyer/tlafmt` | `1.1.0` / `1.5.0` / `0.4.1` | Rust / Tree-sitter | `MIT` / `Apache-2.0` | ASCII<->Unicode converter, Tree-sitter grammar, Rust formatter |
| **`cvc5`** | [`cvc5/cvc5`](https://github.com/cvc5/cvc5) | **`1.5.0`** (`2026-12-10`) | C++ | `BSD-3-Clause` (or `GPL-3.0` if GPL deps enabled) | Secondary SMT backend for TLAPS (`--solver cvc5`) & Apalache |

*Legacy TLA+ Toolbox note:* Upstream `v1.8.0` explicitly marks TLA+ Toolbox **no longer actively maintained**, and `homebrew/cask` **disabled `tla+-toolbox` on `2026-12-08`** (`:fails_gatekeeper_check`). Modern GUI editing uses VS Code / Cursor with `tlaplus.vscode-ide` (`tlaplus/vscode-tlaplus`), while headless/agent workflows use CLI wrappers + MCP.

## 2. Core TLA+ (`tlaplus/tlaplus` `v1.8.0` + `CommunityModules`)

### Entry Points in `tla2tools.jar`
`tla2tools.jar` (`v1.8.0`, 4.5 MB, manifest `Class-Path: CommunityModules-deps.jar CommunityModules.jar`, Java 11+) exposes:
1. `tlc2.TLC` (`Main-Class`) — explicit-state BFS/DFID model checker & simulator (`-config`, `-workers auto`, `-deadlock`, `-cleanup`, `-continue`, `-simulate`, `-depth`, `-seed`, `-checkpoint`, `-recover`, `-metadir`, `-fpmem`, `-maxSetSize`, `-dump`, `-dumpTrace <json|tlc|tla|cbor|dot>`, `-loadTrace`, `-postCondition`, `-inv`, `-difftrace`, `-terse`, `-tool`, `-debugger`, `-noGenerateSpecTE`, `-DTLA-Library=...`, `-Dtlc2.tool.fp.FPSet.impl=tlc2.tool.fp.OffHeapDiskFPSet`).
2. `tla2sany.SANY` — syntax, semantic, and level checker (`-suppressMessages`, `-messagesAsErrors`, `-S`, `-L`, `-G`, `-D`).
3. `pcal.trans` — PlusCal-to-TLA+ translator (`-nocfg`).
4. `tla2tex.TLA` — LaTeX pretty-printer (`-shade`, `-noPcalShade`, `-nops`).
5. `tlc2.REPL` — interactive TLA+ REPL (JLine 3.25.0 history at `~/.tlaplus/history.repl`, auto-loads `CommunityModules.popularModules()`).
6. `formatter.Main` — AST-verified TLA+ formatter (merged from archived `tlaplus/tlaplus-formatter`; `-i`, `-w`, `--skip-ast-verification`).
7. `tla2sany.xml.XMLExporter` — XML AST export.

### CRITICAL Hardening Finding: `ExecutionStatisticsCollector.java` Telemetry Bug
Verified directly in `tlatools/org.lamport.tlatools/src/util/ExecutionStatisticsCollector.java` (lines 127–242):
- **Wrong-property trap:** The Java property is **`util.ExecutionStatisticsCollector.id`** (NOT `tlc2.tool.impl...`). Passing `-Dutil.ExecutionStatisticsCollector.id=NO_STATISTICS` when `${user.home}/.tlaplus/esc.txt` is missing **does NOT disable telemetry — it submits telemetry with `id=NO_STATISTICS` to `https://esc01.tlapl.us`!**
- **DNS leak on missing `esc.txt`:** Whenever `${user.home}/.tlaplus/esc.txt` is absent or empty, BOTH `tlc2.TLC`, `tlc2.REPL`, and `apalache-mc` (`ExecutionStatisticsCollector.isEnabled()`) perform an outbound DNS lookup to `tlaplus-execution-stats-collection01` (and if resolved, send an HTTP `HEAD` with a MAC-derived UUIDv1).
- **Only verified suppression:** `collect0()` returns immediately with **zero DNS and zero HTTP** ONLY when `${user.home}/.tlaplus/esc.txt` exists and its first trimmed line equals `NO_STATISTICS`.
- **Artagon source-patch design (all 3 call paths, zero live dotfile mutation):**
  - Never write `~/.tlaplus/esc.txt` during `brew install` or Nix build!
  - **Guard all three methods — `collect0()`, `isEnabled()`, AND `getOptInDNSRecord()`:** `isEnabled()` calls `getOptInDNSRecord()` (`InetAddress.getByName("tlaplus-execution-stats-collection01")`) **outside `collect0()`**, and `apalache-mc` `Tool.scala` invokes `isEnabled()` on every command. A `collect0()`-only patch still leaks DNS on every `apalache-mc` run!
  - Build `tla2tools.jar` from an **immutable CalVer tag** (never the force-moved `v1.8.0` tag — upstream `main.yml` runs `git tag -f v1.8.0` on every push to `master`!) with: (a) the `jgit` Ant task patched out (`main.yml` notes `jgit` fails without `.git` history) and the CalVer revision injected into the manifest; and (b) a unified default-off patch guarding `collect0()`, `isEnabled()`, and `getOptInDNSRecord()` behind `TLAPLUS_ENABLE_STATS=1` (while keeping explicit `NO_STATISTICS` in `esc.txt` dominant).
  - Compile the exact same patched `ExecutionStatisticsCollector.class` and replace it inside Apalache's `lib/apalache.jar` (`jar uf`) and TLAPS's pinned `tla2tools.jar`, and verify all three with a JVM `InetAddressResolverProvider` DNS-spy harness (with an unpatched positive control).

## 3. TLAPS (`tlaplus/tlapm`)

- **Latest active release:** `1.6.0-pre` rolling (`2026-12-16`), shipping relocatable prebuilt tarballs for all three target platforms: `tlapm-1.6.0-pre-arm64-darwin.tar.gz` (43.7 MB), `tlapm-1.6.0-pre-aarch64-linux-gnu.tar.gz` (59.8 MB), `tlapm-1.6.0-pre-x86_64-linux-gnu.tar.gz` (58.5 MB).
- **Bundled backends (`lib/tlapm/backends/`):** Z3 `5.4.1`, stripped **Isabelle2025 + Poly/ML 5.9.1** (`poly` directly, **no JVM needed**), vendored Zenon, LS4 `1.0` (propositional temporal logic `PTL`), and `tla2tools.jar v1.8.0` (`--parser SANY`). Optional external solvers on `PATH`: `cvc5`, `yices`, `veriT`, `SPASS`, `zipperposition`, `eprover`.
- **LSP:** Includes optional `tlapm_lsp` (`--stdio` / `--socket`, OCaml >= 5.0 + `eio_main` + `lsp 1.27.0`), consumed by `vscode-tlaplus`.
- **Key CLI flags:** `--strict` (critical for AI agents so zero-obligation or omitted steps fail loudly), `--summary`, `--threads`, `--stretch`, `--solver`, `--parser <TLAPM|SANY>`, `--nofp`, `--cache-dir` (`TLAPM_CACHE_DIR`, default `.tlacache`).
- **Packaging & security caveats:**
  - `1.6.0-pre` is a **mutable rolling tag** (`rolling-prerelease.yml` deletes and re-uploads all three tarballs independently on every push to `main`). Never pin Homebrew/Nix directly to `1.6.0-pre` URLs — either mirror a verified dated 3-platform snapshot to an immutable Artagon release (after operator license sign-off on bundled provers + `translate/` LGPL-2.1+LE) or wait for an immutable `v1.6.0` tag.
  - **SANY shell-splitting bug (`src/sany/xml.ml:21-29`, `src/system.ml:84-87`):** TLAPS's `--parser SANY` launcher interpolates directory and search paths into a shell command string without per-operand quoting, breaking on paths containing spaces or shell metacharacters. Keep `--parser SANY` disabled/guarded until patched to argv-safe execution and verified against spaced-path and leading-dash tests.
  - **SANY JAR pinning:** `deps/tla2tools.jar/Makefile` can pick up neighboring builds or fetch upstream unpatched JARs; pin the patched JAR by explicit digest and verify class origin.

## 4. Apalache (`apalache-mc/apalache`) & `tla-connect`

- **Status:** Actively maintained under the TLA+ Foundation / Linux Foundation (`v0.63.0`, `2026-11-10`, `Apache-2.0`, 192 MB tarball + `sha256sum.txt`).
- **Runtime:** Java 21+ (Java 25 recommended), Scala `2.13.18` / SBT; bundles `tla2tools 1.8.0`, **`tools.aqua:z3-turnkey:4.14.1`**, and **`io.github.cvc5:cvc5:1.3.4`** native classifier JARs for macOS ARM64/x64, Linux ARM64/x64, and Windows x64.
- **CLI:** `parse`, `typecheck` (`--infer-poly`), `check` (`--init`, `--cinit`, `--next`, `--inv`, `--length`, `--temporal`, `--algo=incremental|offline`, `--smt-solver=z3|cvc5`, `--smt-encoding=oopsla19|arrays|funArrays`), `simulate`, `test`, `transpile`, `tracee`, `server` (`--server-type=checker|explorer` gRPC/JSON-RPC), `config`.
- **Strict JSON config only:** `.apalache.json` / `~/.tlaplus/apalache.json` (`--config-file`); legacy HOCON `.apalache.cfg` is removed.
- **Model-based testing & interop:** Integrates with `quint` (`v0.35.0`) via JSON IR (`loadSpec`), and connects to real implementations via `tla-connect` adapters (`sig-id/tla-connect-rs`, `tla-connect-elixir`, `tla-connect-js`).
- **Packaging & security notes:**
  - **Server bind-address limitation (`ServerCmd.scala`, `JsonRpcServer.scala`):** At `v0.63.0`, `apalache-mc server` exposes only `--port` and `--server-type` (no `--host` flag) and calls `new Server(port)`. Because a wrapper cannot force loopback `127.0.0.1`, hardened wrappers MUST fail closed (`exit 2`) on `server` unless the user explicitly sets `APALACHE_ALLOW_WILDCARD_BIND=1`, and track an upstream `--host` feature request.
  - **Embedded `tla2tools` telemetry:** `Tool.scala` calls `ExecutionStatisticsCollector.isEnabled()` on every subcommand, hitting DNS unless the bundled `ExecutionStatisticsCollector.class` inside `lib/apalache.jar` is patched (guarding `collect0()`, `isEnabled()`, and `getOptInDNSRecord()`).
  - **Bottle size:** `apalache-0.63.0.tgz` is ~192 MB (>128 MiB threshold in `sign-bottles.yml`; actual bottle size requires measurement on build, and `sign-and-attest.sh` uses `--digest` for SPDX verification).

## 5. Native Non-JVM TLA+ Checkers (`tlx`, `tla-rs`, `manyan`) & Companions

### 5.1 `tlx` (`tlaplus-x/tlx`, `v0.3.1`, `MIT`)
- **Architecture:** Rust (pins `1.93.0`) + typed-IR optimizer + Cranelift JIT + optional C codegen (`cc`) + **Lean 4-certified state reductions** (automatic symmetry over model values, opaque strings, position-typed `Int` scalarsets, constant-hypergraph subgroups; opt-in `-optimize` state projections) preserving concrete counterexamples.
- **Performance:** 8.01× median speedup & 5.80× median peak RSS reduction over TLC at 1 worker (8.07× / 4.11× at 16w) across 192 corpus configs, and 8.20×–8.45× across 26 industrial specs (MongoDB, CCF, Cassandra Accord, Kafka KRaft, etcd-raft, ZooKeeper, TiKV, Neon). `-tlc` enforces TLC-identical verdicts and stats.
- **Platforms:** macOS ARM64, Linux x86_64 & ARM64 (no Windows). Needs `cc` at build time (for `tree-sitter`) and optionally at runtime for generated C backend (falls back to Cranelift JIT).
- **Homebrew naming collision:** `homebrew/core` already owns **`tlx`** (a `BSL-1.0` C++ data structures library, `v0.6.1`). Even though `homebrew/core/tlx` installs only headers/libs (no `bin/tlx`), naming our tap formula **`tlaplus-tlx`** (or documenting mandatory fully qualified `artagon/formal/tlx` and `brew link` awareness) avoids user confusion with `brew install tlx`.

### 5.2 `tla-rs` / `tla-checker` (`fabracht/tla-rs`, `v0.24.12`, `MIT OR Apache-2.0`)
- **Architecture:** Pure Rust; installs **`tla`** (checker + interactive TUI `-i` + `--sweep` + `--scenario` + `--present` walkthroughs + `--export-html --explorable` embedded WASM) AND **`tla-mcp`** (zero-network stdio MCP server).
- **Agent-first MCP design (`MCP.md`, `PRIVACY.md`):**
  - **Zero network, zero telemetry, stdio-only** (`PRIVACY.md`).
  - Schema v2 tools: `validate_spec`, `list_invariants`, **`check_spec`** (**requires explicit `max_states`, `max_depth`, AND `max_seconds` — no defaults!**), `replay_scenario`, `validate_demo`, `append_beat`, `export_demo_doc`, `export_demo_html`.
  - Supports TLC tableau liveness (`--liveness-engine tableau`), model values, `--symmetry`, and surfaces parser-tolerance `warnings` explicitly.
- **Homebrew gap:** Upstream `fabracht/tla/tla-mcp` packages prebuilt binaries and **omits `arm64_linux`**. Building from source via `cargo install --locked` in our tap/flake supports all three platforms (`arm64_tahoe`, `arm64_linux`, `x86_64_linux`) with full source-built SLSA provenance and SBOMs!

### 5.3 `manyan` (`soasme/manyan`, `v0.29.2`, `MIT`)
- **Architecture:** Single-file C11 core (`manyan.c`, `manyan-std.c`, `manyan.h`) with **zero runtime dependencies**, plus Lean 4 reference semantics in `lean/`, and Python/WASM/Rust bindings.
- **Capabilities:** Drop-in TLC `1.8.0`-compatible CLI (`-workers auto` with deterministic single-worker-ordered trace merging, `-simulate`, `-difftrace`, `-dumpTrace json|tla`, `-metadir`, `-checkpoint`/`-recover`, `-fmt`, `-lint`), PLUS experimental **Apalache `0.63.0`-compatible `-symbolic` (SAT-based BMC with ITF traces, 226 Apalache tests + all 46 `Examples` models) and `-typecheck` (71/71 Apalache typecheck tests)** without a JVM!
- **Performance:** 4.6×–40.1× speedup over TLC `1.8.0` on Apple M2.
- **Packaging:** Textbook clean C11 `make` build for both Homebrew (`arm64_tahoe`, `arm64_linux`, `x86_64_linux`) and Nix (`stdenv.mkDerivation`, sub-5-second build, tiny bottle!).

### 5.4 `quint`, `tlauc`, `tree-sitter-tlaplus`, `tlafmt`, `cvc5`
- **`quint` (`v0.35.0` upstream / `0.33.1` in `nixpkgs`, `Apache-2.0`):** Already in `homebrew/core` (`depends_on "node"`) and `nixpkgs` (`pkgs/by-name/qu/quint/package.nix`, which bundles `quint-cli`, Rust `quint-evaluator 0.7.1`, and `apalacheDist 0.62.4` via `QUINT_HOME`). **Hardening note:** `quint verify` starts Apalache's server (and `homebrew/core/quint` downloads Apalache `0.62.4` on demand); report this in `tla-doctor.sh` and never mark a Quint-enabled shell offline unless `apalacheDist` is overridden with the patched Apalache build.
- **`tlauc` (`v1.1.0`, `MIT`) & `tlafmt` (`v0.4.1`, `Apache-2.0`):** Clean Cargo builds for ASCII<->Unicode conversion and Rust TLA+ formatting.
- **`tree-sitter-tlaplus` (`v1.5.0`, `MIT`):** Already in `nixpkgs`; easy Homebrew library/grammar formula if needed for `ast-grep`/editor workflows.
- **`cvc5` (`v1.5.0`):** Absent from `homebrew/core`; in `nixpkgs` (`1.4.2`, `GPL-3.0-only`). Useful optional secondary SMT solver for TLAPS & Apalache (check build flags so license metadata matches BSD-3-Clause vs GPL-3.0 accurately).
