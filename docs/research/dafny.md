# Dafny — Primary-Source Engineering & Packaging Research

> **Verified date:** `2026-12-16` against `dafny-lang/dafny`, `dafny-lang/solver-builds`, `Homebrew/homebrew-core`, `NixOS/nixpkgs`, and `dafny-lang/ide-vscode`.

## 1. Upstream Status (`dafny-lang/dafny`)

- **Repository:** <https://github.com/dafny-lang/dafny>
- **License:** Standard **`MIT`** (`LICENSE.txt`, `<PackageLicenseExpression>MIT</PackageLicenseExpression>`). No non-SPDX riders. *(GitHub API reports `NOASSERTION` only because `LICENSE.txt` has a `Dafny` header above the MIT text.)*
- **Latest stable tag:** **`v4.11.0`** (`2025-08-25`, commit `fcb2042`, [release](https://github.com/dafny-lang/dafny/releases/tag/v4.11.0)). Zero stable releases in 2026 as of `2026-12-16`.
- **Active `master` & `nightly`:** `<VersionPrefix>4.11.1</VersionPrefix>` in `Source/Directory.Build.props`; daily pre-releases under tag [`nightly`](https://github.com/dafny-lang/dafny/releases/tag/nightly) (e.g., `Dafny nightly-2026-12-15-b4a6fcc`).
- **Prebuilt GitHub Release Assets** (`Scripts/package.py`, `dotnet publish -r <rid> --self-contained -c Release`):
  - `v4.11.0`: `arm64-macos-13.zip`, `x64-macos-13.zip`, `x64-ubuntu-22.04.zip`, `x64-windows-2022.zip`.
  - `nightly`: `arm64-macos-14.zip`, `x64-macos-14.zip`, `x64-ubuntu-22.04.zip`, `x64-windows-2022.zip`, `arm64-windows-2022.zip`.
  - **Missing platform:** **No `linux-arm64` prebuilt binary exists** ([`dafny#3972`](https://github.com/dafny-lang/dafny/issues/3972), open). Source builds are mandatory for `arm64_linux` bottles and `aarch64-linux` Nix packages.
  - **NuGet global tool (`dotnet tool install -g dafny`):** Framework-dependent and **does not bundle Z3** ([`dafny#6265`](https://github.com/dafny-lang/dafny/issues/6265), open).

## 2. Runtime, Build Stack, Boogie, and Z3 Pinning

| Layer | `v4.11.0` (Stable) | `master` (Dec 2026, pre-`4.12`/`4.11.1`) | Packaging Impact |
| :--- | :--- | :--- | :--- |
| **.NET SDK / TFM** | `net8.0`, SDK `8.0.111` (**EOL `2026-11-10`**) | **`net10.0` LTS** (EOL `2028-11-14`), SDK `10.0.100` (PRs [`#6666`](https://github.com/dafny-lang/dafny/pull/6666), [`#6696`](https://github.com/dafny-lang/dafny/pull/6696)) | `homebrew/core` deprecated `dafny 4.11.0` (`2026-11-10`, disables `2027-11-10`); `dotnet@10` (`10.0.405`) is already bottled in `homebrew/core`. |
| **Java Runtime Build** | Gradle 8 (`gradle@8` + localhost daemon socket) | **Gradle removed** (PR [`#6629`](https://github.com/dafny-lang/dafny/pull/6629), `2026-11-22`): `javac --release 8` + `jar` directly | Eliminates `gradle@8` build dep and Gradle network/daemon headaches in Homebrew & Nix! |
| **Solution & NuGet** | `.sln`, per-csproj versions | `Source/Dafny.slnx` (PR [`#6683`](https://github.com/dafny-lang/dafny/pull/6683)), Central Package Management `Directory.Packages.props` (PR [`#6728`](https://github.com/dafny-lang/dafny/pull/6728)) | Cleaner `deps.json` generation for Nix `buildDotnetModule`. |
| **Boogie** | `3.5.5` | **`3.5.8`** (PR [`#6493`](https://github.com/dafny-lang/dafny/pull/6493), fixes `fr-FR` locale crash on Z3 `0.0` models) | Pinned via NuGet & `dotnet-tools.json` (`rollForward: true`). |
| **Default Z3** | `4.12.1` (ZIP also ships `4.14.1`) | **`4.16.0`** (PR [`#6477`](https://github.com/dafny-lang/dafny/pull/6477); `solver-builds` `snapshot-2026-04-03` ships `4.12.1` + `4.16.0`) | Homebrew `z3` is **`5.5.0`**; nixpkgs `z3` is **`5.4.1`**. Neither Z3 5.x version is tested upstream! |

### Z3 Solver Discovery & Why Rolling Z3 Breaks Proofs
From `Source/DafnyCore/DafnyOptions.cs` (`SetZ3ExecutablePath`), Dafny resolves Z3 in strict order:
1. `--solver-path <path>` (forwarded to Boogie `PROVER_PATH`).
2. Bundled binary relative to `DafnyCore.dll`: **`<dafnyBinDir>/z3/bin/z3-<DefaultZ3Version>[.exe]`**.
3. `z3` on `PATH`.

Dafny hardcodes SMT heuristics (`auto_config=false`, `smt.qi.eager_threshold=44`, `smt.delay_units=true`, `smt.case_split=3`, `model.compact=false`, `smt.arith.nl=false` for `ArithMode >= 3`). Moving Z3 versions shifts quantifier instantiation and `rlimit` budgets (`dafny#5470`, `#1477`, `#6477`). Staging a pinned Z3 `4.16.0` (or `4.12.1` for `4.11.0`) under `libexec/z3/bin/z3-<ver>` gives deterministic verification by default while still letting users override with `--solver-path`.

## 3. CLI Surface, `dfyconfig.toml`, and Backends

### Visible CLI Commands (`Source/DafnyDriver/DafnyNewCli.cs`)
| Command | Purpose | Key Flags / Notes |
| :--- | :--- | :--- |
| `resolve` | Parse + type/name resolution (no SMT solver) | Fast syntax/type gate (`--find-project`) |
| `verify` | Verify via Boogie + Z3 | `--verification-time-limit <s>` (def `30`), `--cores`, `--resource-limit`, `--isolate-assertions`, `--solver-path`, `--error-limit`, `--filter-symbol`, `--boogie` |
| `build` | Verify + translate + compile executable/lib | `-t <cs\|java\|js\|go\|py\|rs\|cpp\|lib>`, `-o`, `--no-verify`, `--standard-libraries`, `--library` |
| `run` | Verify + build + execute entry `.dfy` | Extra inputs via `--input`; program args after `--` |
| `translate <lang>` | Emit target source without compiling | Stable targets: `cs`, `js`, `go`, `java`, `py`, `cpp`, `rs` |
| `audit` | **Soundness audit** (anti-cheat gate!) | Detects `{:axiom}`, `{:verify false}`, `{:extern}` contracts, `assume`, `decreases *`, bodyless loops/`forall`/methods; `--report-format`, `--compare-report`. **Note:** `AuditCommand.cs` disables verification during `audit`, so always run `dafny verify` and `dafny audit` separately! |
| `server` | Studio/IDE Language Server Protocol over stdio | Uses `DAFNYLS_APP_DIR` / `--log-location`; auto-discovers `dfyconfig.toml` |
| `format` | Re-indent `.dfy` files | `--check`, `--print`, `--stdin` |
| `test` *(exp.)* | Verify + compile + execute `{:test}` methods | `--methods-to-test`, `--coverage-report` |
| `measure-complexity` *(exp.)* | Random-seed mutation brittleness detector | `--mutations`, `--random-seed`, `--log-format csv` |
| `generate-tests` *(exp.)* | Counterexample-based test synthesis | `Block`, `InlinedBlock`, `Path` |
| `find-dead-code` *(exp.)* | Warn on unreachable basic blocks | Useful for detecting vacuous branches |
| `doc` *(exp.)* / `merge-coverage-reports` | HTML docs / merge coverage reports | `--output` / `--only-label` |

Exit codes (`UserGuide.md` §13.6.3): `0` success, `1` CLI error, `2` parse/resolve error, `3` compile error, `4` verification error.

### `dfyconfig.toml` (`DafnyProject.cs`)
- Top-level keys: `base` (parent TOML), `includes` (default `["**/*.dfy"]`), `excludes`, `[options]` (CLI flag names without `--`, e.g. `enforce-determinism = true`, `solver-path = "..."`).
- CLI flags override `dfyconfig.toml`; in `dafny server`, `dfyconfig.toml` overrides server startup options. Note legacy `/compile:` syntax is incompatible with `dfyconfig.toml`.

### Target Compilation Backends Status (`2025–2026`)
| Target | Stable? | Runtime / Build Toolchain | Notes |
| :--- | :--- | :--- | :--- |
| `cs` | Yes | `.NET 10` (`master`) / `.NET 8` (`4.11.0`) | Default & fullest feature support |
| `java` | Yes | JDK >= 8 (`javac`, `jar`, `java`) | Missing iterators & method synthesis |
| `js` | Yes | Node >= 16 + `bignumber.js` | >64 KB stdout hang fixed on `master` (`#6653`) |
| `go` | Yes | Go >= 1.18 + `goimports` | Modules & legacy `GOPATH` |
| `py` | Yes | Python >= 3.7 | `IsStable => true` in `PythonBackend.cs` |
| `rs` | `IsInternal=true` | `cargo` + `rustc` (`once_cell`, `num`, `itertools`) | Active (`#6359` to graduate); missing `real` (`#6626`), codatatypes (`#6618`) |
| `cpp` | Legacy | `g++ -std=c++17` | No `BigInteger`, traits, coinductive types, or stdlibs |

## 4. Telemetry, Environment Variables, and Hardening Gotchas

- **Dafny itself has zero phone-home telemetry or self-updater** (`CliTelemetryPublisher.cs` is a no-op; `LspTelemetryPublisher.cs` only emits stdio LSP notifications to the local editor).
- **`.NET` runtime telemetry MUST be suppressed in wrappers:**
  - `export DOTNET_CLI_TELEMETRY_OPTOUT=1`
  - `export DOTNET_NOLOGO=1`
  - `export DOTNET_ROOT="<keg-or-nix-dotnet-libexec>"`
- **Read-only store LSP crash (`DAFNYLS_APP_DIR`):** `LanguageServer.cs` writes Serilog logs to `%DAFNYLS_APP_DIR%/DafnyLanguageServer.log` defaulting to `Assembly.Location` (immutable in `/nix/store` or locked Cellar!). Wrappers for `dafny server` must inject `--log-location "${XDG_STATE_HOME:-$HOME/.local/state}/dafny"` unless the caller explicitly passed `--log-location`.
- **Linux container named-mutex crash:** `.NET` 8 and `.NET 10.0.13–10.0.15` (`dafny#6696`, `homebrew-core#319219`) fail on Linux containers if `XDG_RUNTIME_DIR` / `TMPDIR` is unset. Never fall back to world-writable `/tmp` directly (violates XDG Base Directory `0700` private-dir security); require an owned `0700` `XDG_RUNTIME_DIR` or create a private `0700` temporary runtime directory (`mktemp -d`) with an `EXIT` cleanup trap on Linux.
- **Orphaned Z3 LSP processes:** Open bugs `dafny#5376` / `#5616` note leaked `z3` children when non-VSCode editors kill `dafny server`.

## 5. Homebrew & Nix Packaging Analysis

### Homebrew Strategy
- **`homebrew/core` status:** `Formula/d/dafny.rb` is deprecated (`2026-11-10`, EOL `dotnet@8`) and links rolling `z3 5.5.0`.
- **Recommended Tap Formula (`dafny` in `artagon/formal`):**
  - Target the next `.NET 10` stable release (`v4.12.0` / `v4.11.1`) — or pin a vetted `.NET 10` release tag once cut (avoid floating `nightly` URLs because `autobump.sh` requires immutable literal-versioned `url` + `sha256`!). Until upstream cuts a `.NET 10` tag, either track a pinned commit archive of `dafny-lang/dafny` with explicit version or wait/gate on the next release tag.
  - Depend on `dotnet@10` (keg-only in `homebrew/core`), `openjdk` (`:build`, `:test` — no `gradle@8` needed post-PR `#6629`!).
  - Stage pinned Z3 `4.16.0` built from source (or pinned Z3 formula `z3@4.16` / resource) at `libexec/z3/bin/z3-4.16.0` so all three platforms (`arm64_tahoe`, `arm64_linux`, `x86_64_linux`) get deterministic Z3 `4.16.0` instead of untested Homebrew `z3 5.5.0`.
  - Harden `bin/dafny` Bash 3.2 wrapper: `set -euo pipefail`, `DOTNET_CLI_TELEMETRY_OPTOUT=1`, `DOTNET_NOLOGO=1`, `DOTNET_ROOT`, private `0700` `XDG_RUNTIME_DIR` creation with cleanup trap on Linux if unset, and writable `--log-location` injection before `--` when subcommand is `server` (honoring explicit user `--log-location` and preserving original `argv` + exit status).

### Nix Flake Strategy
- **`nixpkgs` status:** `pkgs/by-name/da/dafny/package.nix` is at `4.11.0` (`buildDotnetModule`, EOL `sdk_8_0`, rolling `z3 5.4.1`, `dafny run` test commented out, `nixpkgs#358804` reproducibility open, `nixpkgs#593430` EOL `.NET 8` open).
- **Recommended Flake Design:**
  - Package `dafny` with `buildDotnetModule` on `dotnetCorePackages.sdk_10_0`, regenerated `nugetDeps = ./deps.json` (`passthru.fetch-deps`), `jdk` in `nativeBuildInputs` (no Gradle hack post-PR `#6629`), and a pinned `z3_4_16` derivation symlinked to `$out/lib/Dafny/z3/bin/z3-4.16.0`.
  - Wrap `dafny` with `DOTNET_CLI_TELEMETRY_OPTOUT=1`, `DOTNET_NOLOGO=1`, and `--log-location` fallback for `dafny server`.
  - Provide tiered `devShells`: `dafny` (minimal: `dafny` + pinned `z3_4_16` + `dotnet-sdk_10`) and `dafny-full` (adds `jdk`, `nodejs`, `go`, `gotools`, `python3`, `rustc`/`cargo`).
