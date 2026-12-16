# Lean 4, Lake, `elan`, and Meta `code-proof` — Primary-Source Research

> **Verified date:** `2026-12-16` against `leanprover/lean4`, `leanprover/elan`, `leanprover/lake`, `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}`, `Homebrew/homebrew-core`, `NixOS/nixpkgs`, `lenianiva/lean4-nix`, and `argumentcomputer/lean4-nix`.

## 1. Upstream Lean 4, Lake, and `elan`

| Project | Repository | Latest Stable | Published | License | Platforms |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Lean 4 (bundles Lake)** | [`leanprover/lean4`](https://github.com/leanprover/lean4) | **`v4.37.0`** | `2026-12-14` | `Apache-2.0` | `darwin`, `darwin_aarch64`, `linux`, `linux_aarch64`, `windows` (`.tar.zst`/`.zip`) |
| **`elan`** | [`leanprover/elan`](https://github.com/leanprover/elan) | **`v4.5.0`** | `2026-11-30` | `Apache-2.0 OR MIT` | `aarch64-apple-darwin`, `x86_64-apple-darwin`, `aarch64-unknown-linux-gnu`, `x86_64-unknown-linux-gnu`, Windows |
| **Lake (standalone)** | [`leanprover/lake`](https://github.com/leanprover/lake) | **Archived** (`2023-10-25`) | — | `Apache-2.0` | Merged into `leanprover/lean4` at `src/lake/` |

### Architecture & 2026 Runtime Changes
- **Bundled toolchain binaries (`src/CMakeLists.txt`):** Every Lean 4 release ships `lean`, `lake`, `leanc`, `leanmake`, `leanchecker` (merged from archived `leanprover/lean4checker` in `v4.28.0`), `leanir`, `leanexport`, `cadical`, and `leantar` (`digama0/leangz`). Release CI also builds optional verifiers (`leanchecker-paranoid`, `lean4lean`, `nanoda_bin`, `con-leche`, `con-ron`, non-Windows `lean-beam`).
- **2026 native runtime shifts:** C++20 required (`#12117`), links `OpenSSL` (`#12030`/`#16923`), `libuv 1.53.0` (`#16357`), and **GMP dropped on `master`** (`#16240`, `2026-12-08`, big-int moved into Lean; `v4.35.0` in nixpkgs still links GMP `6.3.0`).
- **How `elan` works (`v4.0–v4.5`):**
  - Installs 8 proxy shims: `lean`, `leanpkg`, `leanchecker`, `leanc`, `leanmake`, `lake`, `lean-beam`, `lean-beam-mcp` (`v4.3.0+`).
  - Precedence: `+<toolchain>` CLI prefix > `ELAN_TOOLCHAIN` > `elan override` > `lean-toolchain` file (now accepts filesystem paths; errors strictly if `bin/lean` is missing per `v4.2.2` `#197`) > `default_toolchain` in `$ELAN_HOME/settings.toml`.
  - **Self-update & telemetry:** Telemetry is dead/off (`TelemetryMode::Off`). Self-update is disabled completely at compile time via `--features no-self-update` (used by both `homebrew/core` and `nixpkgs`).
  - **Token-isolation hardening (`v4.4.0–v4.5.0`):** `elan v4.5.0` invokes `gh auth token` for non-`leanprover/lean4` origins if `GH_TOKEN`/`GITHUB_TOKEN` is unset. Set **`ELAN_GITHUB_TOKEN_SOURCE=none`** in hermetic/isolated wrappers. Note there is **no** global `ELAN_NO_NET` variable (`--no-net` exists only on `elan dump-state`).

## 2. Lake Engineering Profile (`src/lake/`)

- **Configuration files:**
  - `lakefile.toml` (default declarative config) vs `lakefile.lean` (Lean DSL for custom facets/scripts); `lake translate-config <lean|toml>` converts between them (lossy for comments/imperative code).
  - `lake-manifest.json` (schema `"1.3.0"`): pins git deps (`url`, `rev`, `inputRev`, `subDir`), `scope`, `fixedToolchain`, `copy`, and `packagesDir` (default `.lake/packages`).
  - `lean-toolchain`: pins exact toolchain (e.g. `leanprover/lean4:v4.37.0`).
- **Complete CLI Surface (`Lake/CLI/Main.lean` & `Help.lean`):**
  - **Project / Deps:** `new`, `init`, `translate-config`, `update` (`upgrade`), `resolve-deps`, `reservoir-config`, `version-tags`, `self-check`
  - **Build / Run / Profile:** `build`, `query`, `query-kind`, `check-build`, `exe`, `lean`, `env`, `clean`, `samply` (`#12545`, Sept 2026)
  - **Verification / Soundness:** `test`, `check-test`, `lint`, `check-lint`, `shake`, **`check`** (replays `.olean` via `leanexport` + `leanchecker`/`con-leche`/`con-ron` in sandbox), **`comparator`** (challenge-vs-solution verifier in sandbox), **`collect-axioms`**
  - **LSP:** `serve` (wraps `lean --server` with workspace `LEAN_PATH`/`LEAN_SRC_PATH`), `setup-file`
  - **Distribution / Built-in Artifact Cache (2025–2026):** `pack`, `unpack`, `upload` (`gh release upload`), **`cache`** (`get`, `put`, `add`, `stage`, `unstage`, `put-staged`, `clean`, `services`)
- **Critical Flags & Env Vars:**
  - `--packages=<file>` (overrides `lake-manifest.json`; used by `nixpkgs`), `--no-cache`, `--try-cache`, `--old`, `--rehash`, `--reconfigure`, `--keep-toolchain`, `--no-build`, `--json`.
  - **`--sandbox` / `LAKE_SANDBOX=1`:** Built-in OS sandbox using `bwrap` (`COMPARATOR_BWRAP`) on Linux and `sandbox-exec` Seatbelt on macOS (read-only FS except `.lake` + cache; zero network during build/exe/test/lint/env/script).
  - Cache & Reservoir: `LAKE_CACHE_DIR`, `LAKE_NO_CACHE`, `LAKE_ARTIFACT_CACHE`, `LAKE_RESTORE_ARTIFACTS`, `LAKE_CACHE_SERVICE`, `RESERVOIR_API_BASE_URL` (default `https://reservoir.lean-lang.org/api`), `RESERVOIR_API_URL`.
  - Mathlib cache: `lake exe cache get` (Azure/R2 `.ltar`) now supports `--lake-cache` / `MATHLIB_USE_LAKE_CACHE`.
  - **Telemetry & self-updates:** **None** in `lean` or `lake`.
- **2025–2026 Gotchas:**
  1. Mid-build cache poisoning race (`lean4#15880`, open Oct 2026): modifying a `.lean` file during `lake build` can cache the new `.olean` under the old hash.
  2. Read-only cache overwrite error (`lean4#12537`, Feb 2026) & `meta import` cache misses (`lean4#13419`, fixed `#13600`).
  3. macOS `ARG_MAX` linking Mathlib (`lean4#12540`/`#13503`): fixed via `@file` response files.
  4. `lake serve` computes `LAKE` from `IO.appPath`, bypassing `PATH` wrapper scripts unless binary-patched.

## 3. Meta Superintelligence Labs — "Code Proof For Everybody" (Dec 2026)

Three newly open-sourced Lean 4 repositories (`pushed_at: 2026-12-15`):

| Repository | Role | Lean Toolchain & Deps | License (CRITICAL COMPLIANCE ALERT) |
| :--- | :--- | :--- | :--- |
| [`facebookresearch/leanified-hoare-logic`](https://github.com/facebookresearch/leanified-hoare-logic) (`LHL`, [arXiv:2612.19763](https://arxiv.org/abs/2612.19763)) | Minimal imperative language + formal semantics in Lean 4, 4 proof methods (opsem, Hoare logic, WP, VCG), grading executables (`lhl-elab`, `lhl-check`), and rely-guarantee concurrency library (`LHLConc`) | `leanprover/lean4:v4.35.0`, **zero external Lake deps** (`lake build`, `lake build LHLConc`) | **Apache-2.0 + custom non-ML-training rider** (*"Codebase is not intended for use to train, fine-tune, distill, evaluate, or otherwise develop ML models."*) |
| [`facebookresearch/proofcert`](https://github.com/facebookresearch/proofcert) | Lean 4 port of CompCert 3.17 (`Csyntax`, `Csem`, memory model), Rust C extractor (`csyntax2sexp-rs`), `SafeCompCert` WP calculus & provenance checks for sequential C | Lean `v4.35.0`, **Linux `x86_64` only** (`gcc -E` + `rustc`) | **Apache-2.0 + custom non-ML-training rider** |
| [`facebookresearch/code-proof`](https://github.com/facebookresearch/code-proof) | Self-contained multi-harness agentic skill (`skills/code-proof/SKILL.md`, `.claude-plugin/`) unifying `breeze`, `flight`, and `cert` lanes | Pins `v4.35.0`, Mathlib `56a00585...`, FloatLib `acba2057...` in `PINS.toml`; needs `bash`, `python3 >=3.11`, `git`, `jq`, `elan` (+ `clang`/`go` for `flight`, Linux `x86_64` `gcc`/`rustc` for `cert`) | **Apache-2.0 + custom non-ML-training rider** |

### Three-Lane Verification Architecture (`code-proof`)
1. **`breeze` (Minutes, any language, offline after Lean install):** Encodes a handful of functions in LHL (`wp` sequential / `sc` sequentially consistent), logs every modeling simplification in `LEDGER.md`, proves or refutes in Lean, and **requires native differential testing (`difftest/`) & `replay.*` on untouched source** to confirm any bug.
2. **`flight` (Days–weeks, 15 bootstrapped example languages):** Mechanically translates C, C++, C#, Erlang, Go, Hack, Java, JS, Kotlin, OCaml, PTX, Python, Rust, Swift, or TypeScript into tested Lean semantics (`semantics/`), extends semantics on demand against each language's pinned compiler/interpreter, and proves human-approved pinned properties (`STATUS.md`, `TRUST.md`, Go statement-pinning tools). Requires network on first use for Lake Mathlib/FloatLib fetches.
3. **`cert` (Days–weeks, C on Linux `x86_64` only):** Extracts C into CompCert 3.17 `Csem`, proves absence of UB and functional postconditions or any-client contracts, and gates completion on `./check.sh` (`lake build`, zero `sorry`, standard axioms, kernel replay, and re-extraction). Explicitly delimits trust base (does not cover signed overflow wrapping in `Csem`, termination, stack overflow, unmodeled concurrency, or compiler binaries).

**Packaging & Safety Compliance Rules:**
1. **Non-SPDX license rider:** Because all three repos carry a non-SPDX ML-training/evaluation restriction rider, any Homebrew formula packaging them **must** declare `license :cannot_represent` and run `prefix.install "LICENSE"` (plus `NOTICE` / `LICENSES/` for LHL). Any Nix derivation **must** declare custom restricted `free = false` license metadata (never `lib.licenses.asl20`), live under **`legacyPackages.<system>.restricted`** (never default `packages.<system>` or default `nix flake check`), and **never** be pushed to a public binary cache without explicit operator legal sign-off!
2. **Upstream `preflight.sh` mutates state:** Verified in `skills/code-proof/scripts/preflight.sh:122-143,229-235` — upstream `preflight.sh` requires `elan`, runs `lake build` in `breeze/lean`, and compiles `csyntax2sexp-rs` in `cert`. Never run `preflight.sh` as a passive read-only doctor; use a clean-room MIT metadata-only `code-proof-doctor.sh` first, and invoke upstream `preflight.sh` only on explicit operator action inside an isolated writable checkout.

## 4. Homebrew Packaging Strategy

- **`homebrew/core`:** `elan-init` `4.5.0` (built with `--features no-self-update`, symlinks `lean`/`lake`/`leanc`/`leanchecker`/`leanmake`/`leanpkg`/`elan`, conflicts with unrelated `lean-cli`). Standalone `lean` was removed on `2025-06-29`.
- **Recommendation:**
  - **Do NOT fork `elan-init` unless adding explicit hardening** (e.g., `ELAN_GITHUB_TOKEN_SOURCE=none` wrapper or `lean-beam`/`lean-beam-mcp` symlinks missing from `homebrew/core`'s `elan-init.rb` symlink list!). Notice `homebrew/core`'s `elan-init.rb` symlinks 7 binaries (`lean leanpkg leanchecker leanc leanmake lake elan`) and omits `lean-beam` / `lean-beam-mcp` introduced in `elan v4.3.0`.
  - **Avoid shipping a rolling global `lean4` formula for general users:** Projects pin different toolchains (`v4.35.0` for `code-proof`/LHL, `v4.37.0` for latest), and source-built Lean without `githash` breaks Mathlib caches. If a standalone pinned `lean4` formula is ever added for air-gapped CI, install it **keg-only** or under `libexec/` so it never collides with `elan-init`'s `bin/lean` and `bin/lake`.
  - **Package Lean AI-agent tools in `artagon/aitools`:** `lean-lsp-mcp` (`v0.33.0`, hardened offline/local-loogle options), `lean-probe` (`v0.4.0`, fully local warm REPL), and clean-room **MIT** `plugins/artagon-code-proof/` (orchestration bridge only — zero verbatim Meta files; restricted upstream `facebookresearch/*` packages stay strictly under `formal-nix` `legacyPackages.<system>.restricted`!).

## 5. Nix & Nixpkgs Packaging Strategy (The Lake + Nix Impedance Mismatch)

### Current Nix Landscape (`2026-12-16`)
1. **Upstream `leanprover/lean4` removed end-user Nix builders** (`nix/buildLeanPackage.nix` deprecated Aug 2024 `#4895`, deleted Aug 2025 `#9910`). Its `flake.nix` now provides `devShells` only for hacking on Lean itself.
2. **`NixOS/nixpkgs` (`master`):**
   - `pkgs.elan` (`4.5.0`, `no-self-update`) auto-`patchelf`s downloaded Linux toolchains and wraps `leanc`/`lake` to use Nix `cc`.
   - `pkgs.lean4` (`4.35.0`, `USE_GITHASH=OFF`, `aarch64-darwin` fixed `2026-06-05` via `cctools.libtool`).
   - **`pkgs.leanPackages`** (introduced `2026-04-01`, `4.35.0`): provides `buildLakePackage` (`leanDeps` via `--packages=<overrides>` + `lakeHash` FOD cloning git deps into writable `.lake/packages/`), `Elab.lean` `/nix/store/` read-only patch, binary-patched `lake` store path (fixing `IO.appPath`), and `mathlib__archive` (`leantar`-packed for Hydra size limits). *(Active open bug: `nixpkgs#550523` on `buildLakePackage` writing back into read-only Mathlib deps.)*
3. **Community Flakes:**
   - [`lenianiva/lean4-nix`](https://github.com/lenianiva/lean4-nix) (130★, pushed `2026-10-30`): `buildLeanPackage` + `lake2nix` (`buildDeps`/`mkPackage`), binary & source toolchains `v4.11.0–v4.35.0`, cache `https://cache.garnix.io`.
   - [`argumentcomputer/lean4-nix`](https://github.com/argumentcomputer/lean4-nix) (pushed `2026-12-15`): active fork, binary toolchains only (`v4.11.0–v4.34.1`, `x86_64`/`aarch64` Linux & Darwin), `cleanLakeSource`, `lake2nix`, no overlay required.

### Why Lake Clashes With Nix & Two-Lane Solution
- **Impedance mismatches:** (a) Lake mutates `.lake/packages/` and `lake-manifest.json`; (b) Lake writes `.setup.json` / `.c.o.export` back into read-only `/nix/store` dep dirs; (c) source-built `pkgs.lean4` sets `USE_GITHASH=OFF`, invalidating Mathlib `lake exe cache get` and Reservoir `.art` hashes (`lean4#4015`); (d) `lake serve` uses `IO.appPath`; (e) unpacked Mathlib exceeds 100k files / Hydra limits.
- **Recommended Dual-Lane Flake Architecture:**
  - **Lane A — Interactive Development (`devShells.lean`, plus opt-in `legacyPackages.<system>.restricted.code-proof-shell`):** Ship `pkgs.elan` (auto-`patchelf` on Linux) OR pinned binary toolchain from `lean4-nix` (`readToolchainFile ./lean-toolchain`) + `git`, `cacert`, `python312`, `jq`, `ripgrep`, `lean-lsp-mcp` (hardened). Preserves upstream `Lean.githash` so `lake exe cache get` / `lake cache get` restores Mathlib in seconds! Set `ELAN_GITHUB_TOKEN_SOURCE=none` by default.
  - **Lane B — Hermetic CI & Package Builds (`packages.*`, `checks.*`, `legacyPackages.<system>.restricted`):** Use `pkgs.leanPackages.buildLakePackage` (with writable scratch copies for dependency trees to defend against `nixpkgs#550523`, plus kernel replay checks) or `lean4-nix` `lake2nix` (for pinned `lean-toolchain` versions). Isolate restricted `facebookresearch/leanified-hoare-logic` (`LHL` + `LHLConc`, pins `v4.35.0`, zero Lake deps), `facebookresearch/proofcert` (`x86_64-linux` only), and `facebookresearch/code-proof` under **`legacyPackages.<system>.restricted`** so default `nix flake check` stays green on free packages!
