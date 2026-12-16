# Architecture Plan v4 — Formal Verification Taps, Nix Flakes, and Agent Skills

> **Status:** Converged v4 incorporating Round 1 (`F-01..F-19`, `A-01..A-17`, `N-01..N-09`), Round 2 (`Fable R2-01..R2-10`, `Astra A-02/A-04/A-09/A-17 + R2-01..R2-05`, `Neon R2-N1..R2-N2`), and Round 3 (`Astra A-17/R2-03/R2-05/R3-01..R3-03`, `Fable R3-01..R3-07`) NTM swarm review findings.
> **Companion DAG:** See [`beads-epics-proposal.md`](beads-epics-proposal.md) for the converged 8-Epic, 43-Task acyclic, policy-parameterized Beads DAG (10 waves full policy; 9 waves under recommended defaults) and live-verified, locked, idempotent `bd`/`br` importer script.
> **Scope:** Research & architectural blueprint only. Zero mutations to `Formula/`, `Casks/`, `plugins/`, or `.beads/` until operator approval. Note: `docs/research/` is currently untracked on branch `feat/headroom-zantos` and MUST land via its own clean PR off `main` (`E1.1`).

---

## 1. Strategic Architecture Decisions (Converged)

### Decision 1 — Homebrew Tap Topology: Option C (Hybrid Split) with Toolchain-Owning Placement Rule

| Repository | Owned Packages | Rationale & Boundary Rule |
| :--- | :--- | :--- |
| **`artagon/homebrew-formal`** *(new tap)* | **All formal compilers, checkers, provers, solvers, AND TLA+ MCP servers:** `manyan` (canary), `tla-rs` (`tla` + `tla-mcp`), `tlaplus-tlx` (`bin/tlx`), `tlauc`, `tlaplus` (CalVer source build + `CommunityModules`), `apalache`, `tlaps` + `tlapm-mcp` (`v0.0.2`), `z3@4.16` (keg-only, frozen `4.16.0`), `dafny` (`.NET 10`, gated on first immutable tag). *Backlog:* `cvc5` (`B1`), `tlafmt` (`B2`). | **Single placement rule (resolved Q1):** An MCP server lives in the tap that owns its toolchain. `tla-rs` builds both `tla` and `tla-mcp` from one Cargo build, and `tlapm-mcp` requires `tlapm` from `homebrew-formal`. Isolates heavy `.NET 10` / JDK / Poly/ML / Z3 builds from `aitools` CI. |
| **`artagon/homebrew-aitools`** *(existing tap)* | **Lean MCP servers + ALL 4 OpenAPM 4-harness plugins:** `Formula/lean-lsp-mcp.rb`, `Formula/lean-probe.rb` (whose `elan-init` toolchain manager lives in `homebrew/core`; neither formula uses Pattern-3 `resource "artagon-plugins"` in v1), plus `plugins/artagon-{dafny,lean,tlaplus,code-proof}/` registered in `apm.yml` and the 3 repo-level marketplaces (`.claude-plugin`, `.agents/plugins`, `.github/plugin`). | Keeps ONE unified OpenAPM marketplace (`apm marketplace add artagon/homebrew-aitools`). Zero cross-tap build-time `depends_on`; every plugin discovers binaries on `PATH` via passive read-only `*-doctor.sh` scripts. |

#### Mandatory CI, Provenance, & Per-Formula Companion Docs Rules (`E1.3`, `E1.4`, `E7`)
`artagon/homebrew-aitools` workflows and scripts hardcode `artagon/homebrew-aitools` and `artagon/aitools` across multiple files. Porting MUST parameterize every hardcoded identity — never copy verbatim:
- **Workflows:** `.github/workflows/sign-bottles.yml` (bind SAN exclusively to `https://github.com/artagon/homebrew-formal/.github/workflows/sign-bottles.yml@refs/heads/main`), `publish.yml` (`brew trust --tap artagon/formal`), `tests.yml`, `attest.yml`, `autobump.yml`.
- **Scripts & rules:** `scripts/ci/{common,plan-ci,verify-patch-policy,sign-and-attest,publish-bottles,stage-backfill}.sh`, `scripts/autobump.sh` (remove hardcoded `versions/aitools-lock.json` and `tree-sitter-java-valhalla` defaults), `scripts/verify-provenance.sh` (bind to `artagon/homebrew-formal` + reject `aitools` fixtures in negative tests!), `scripts/update-tap-docs.sh`, `scripts/update-readme-bottles.sh`, `sgconfig.yml`, `rules/`, `rule-tests/`, and `tests/{verify_provenance,ci_workflow_plan,update_tap_docs,tap_docs}.bats`.
- **Do NOT port:** `scripts/check-aitools-lock.sh` (specific to `aitools` packages).
- **CI Gates:** Run `actionlint`, `zizmor --persona=auditor`, `ast-grep test`, `ast-grep scan`, and Bash 3.2 + 5+ Bats suites, then publish **`manyan` (`v0.29.2`) alone as the end-to-end canary (`E1.4`)** across `arm64_tahoe`, `arm64_linux`, `x86_64_linux` before authoring remaining `homebrew-formal` formulae!
- **Atomic Per-Formula Publish + Companion PR Pairs (`A-02`):** Because `scripts/ci/publish-bottles.sh:80-89` enforces `behind_by == 0` AND pushing each published formula to `main` immediately triggers `run_tap_docs_check` (`tests/tap_docs.bats`), multi-formula trains (`E5.3`, `E7.1`–`E7.4`) MUST publish **one formula-only PR (`Formula/<name>.rb`) paired immediately with its own prepared companion non-formula PR** (updating `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/<name>/AGENTS.md`, and `tests/formulae/<name>.bats`) and verify green `tap_docs.bats` before rebasing and publishing the next formula in the train!

---

### Decision 2 — Nix Flake Topology: Standalone `artagon/formal-nix` with Auto-Discovery, Split Proof Shell, & Restricted Isolation

- **Relationship to existing [`artagon/artagon-nix`](https://github.com/artagon/artagon-nix):** `artagon/artagon-nix` (public, last pushed `2025-10-20`) holds lightweight language templates. Keep **`artagon/formal-nix`** as a dedicated standalone multi-system flake (`aarch64-darwin`, `aarch64-linux`, `x86_64-linux`) for heavyweight formal toolchains, checks, and binary caching, and cross-link from `artagon/artagon-nix`.
- **Directory auto-discovery & upfront inputs (`E1.5`):** Declare all flake inputs (`nixpkgs`, optional `lean4-nix` for pinned binary Lean toolchains) upfront in `E1.5`, and load `pkgs/<name>/default.nix`, `devshells/<name>.nix`, `checks/<name>.nix`, `templates/<name>/`, and `restricted/<name>/default.nix` dynamically so parallel Nix tasks never collide on `flake.nix` or `flake.lock`.
- **Unrestricted `packages.<system>` (100% free SPDX licenses, evaluated by default `nix flake check`):**
  - Native TLA+: `manyan`, `tla-rs` (`tla` + `tla-mcp`), `tlaplus-tlx`, `tlauc`.
  - JVM/Proof TLA+: `tlaplus` (CalVer source-patched + `CommunityModules`), `apalache` (patched collector + fail-closed `server`), **`quint`** (wraps `nixpkgs` `pkgs.quint` `0.33.1` **by overriding its bundled `apalacheDist` with our patched/hardened `apalache`**, routing every `quint verify` launch through the same fail-closed guard — testing default server refusal and offline Quint->Apalache IR exchange separately, isolating any explicitly authorized server integration!), `tlaps` (when enabled by policy), `tlapm-mcp` (`v0.0.2`).
  - Dafny: `z3_4_16` (owned independently inside `E4.2` for Nix!), `dafny` (commit-pinned `.NET 10` via `buildDotnetModule` + `dotnetCorePackages.sdk_10_0` + complete per-target offline NuGet `deps.json` + `dotnet-tools.json` closure + `jdk` + symlinked `$out/lib/Dafny/z3/bin/z3-4.16.0` + hardened wrapper).
  - Lean MCPs: `lean-lsp-mcp` (hardened union wrapper), `lean-probe`.
- **Restricted `legacyPackages.<system>.restricted` (opt-in ONLY, NEVER in default `packages.<system>`, default `checks`, or public binary cache!):**
  - Evaluated only via explicit per-package `allowUnfreePredicate` (or `--impure` with `NIXPKGS_ALLOW_UNFREE=1`; note pure flake evaluation ignores `NIXPKGS_ALLOW_UNFREE=1` without `--impure`!).
  - `lhl` (`facebookresearch/leanified-hoare-logic` `v4.35.0` via `pkgs.leanPackages.buildLakePackage`, `meta.license.free = false`, preserves `LICENSE`, `NOTICE`, `LICENSES/`).
  - `proofcert` (**`x86_64-linux` ONLY** — `csyntax2sexp-rs` + CompCert 3.17 `Csem` + `./check.sh` positive check on `x86_64-linux` and explicit unsupported-platform assertion on macOS/`aarch64-linux`!).
  - `code-proof` & `code-proof-shell` (pins Lean `v4.35.0`, `ELAN_GITHUB_TOKEN_SOURCE=none`, `python312`, `jq`, `git`, `go`, `clang`, plus `gcc`/`rustc` on `x86_64-linux`; `meta.license.free = false`, preserves `LICENSE`).
  - **Policy-gated materialization (`E1.2`, `R2-03`):** `E5.6` is materialized ONLY when operator sets `RESTRICTED_POLICY=allow` (full restricted builds) or `RESTRICTED_POLICY=stub` (stub-only metadata/rejection tests without fetching upstream `facebookresearch/*` repos), and omitted entirely on `RESTRICTED_POLICY=deny`.
- **`devShells.<system>`:**
  - `default` — **lightweight native-only** (`pkgs.elan` w/ `ELAN_GITHUB_TOKEN_SOURCE=none`, `manyan`, `tla-rs`, `jq`, `ripgrep`; zero JVM/`.NET`).
  - `formal` — combined full stack (adds `dafny`, `tlaplus`, `apalache`, `tlaplus-tlx`).
  - `dafny` (minimal verifier + `z3_4_16` + `dotnet-sdk_10`) & `dafny-full` (adds `jdk`, `nodejs`, `go`, `gotools`, `python3`, `rustc`/`cargo`).
  - `lean` (**Lane A interactive:** `pkgs.elan` w/ `ELAN_GITHUB_TOKEN_SOURCE=none` + `git` + `cacert` + `ripgrep` + `jq` + hardened `lean-lsp-mcp` + `lean-probe` — preserves `Lean.githash` for `lake exe cache get`).
  - `lean-hermetic` (**Lane B pure:** `pkgs.leanPackages.lean4` + `lake` + `cadical` for offline builds with writable scratch dep copies defending against `nixpkgs#550523`).
  - `tlaplus` (`E3.7`: native TLA+ + `tlaplus` + `apalache` + hardened `quint` — **explicitly excludes TLAPS** so deferring TLAPS never breaks `devShells.tlaplus`!).
  - `tlaplus-proof` (`E3.6`: extends `devshells/tlaplus.nix` — explicitly depends on `E3.7` — with `tlaps` + `tlapm-mcp`, materialized only when `TLAPS_POLICY=mirror|tagged`).
- **Binary Cache (`E8.2`):** Publish ONLY unrestricted `packages.<system>` from trusted `main` builds to Cachix/Attic (`artagon-formal`); explicitly exclude `legacyPackages.*.restricted` closures!

---

### Decision 3 — Formula Hardening, Exact Solver Pinning, Telemetry, and Verification Contracts

1. **Canonical Shared Telemetry Patch & DNS-Spy Conformance Harness (`E1.6`, `F-01`, `R2-02`, `A-04`, `A-13`):**
   - **`E1.6` owns** the canonical patch file `patches/tlaplus-disable-telemetry.patch` and its SHA-256 digest (`patches/tlaplus-disable-telemetry.patch.sha256`), guarding **ALL THREE methods — `collect0()`, `isEnabled()`, AND `getOptInDNSRecord()`** — in `ExecutionStatisticsCollector.java` behind explicit `TLAPLUS_ENABLE_STATS=1` (keeping explicit `NO_STATISTICS` in `~/.tlaplus/esc.txt` dominant).
   - `E3.1` (`tlaplus`), `E3.2` (`apalache`), `E3.3` (`tlaps`), `E3.5` (Nix JVM TLA+), `E3.6` (Nix TLAPS), and `E3.7` (Nix `quint` via overridden `apalacheDist`) ALL verify and consume this exact shared patch digest, injecting the compiled `ExecutionStatisticsCollector.class` into `tla2tools.jar`, Apalache's `lib/apalache.jar` (`jar uf`), and TLAPS's pinned `tla2tools.jar` (removing implicit neighbor/download discovery in `deps/tla2tools.jar/Makefile`).
   - Bump all consumers whenever `patches/tlaplus-disable-telemetry.patch` changes.
   - `E1.6`'s JVM `InetAddressResolverProvider` DNS-spy harness proves a **positive control** against unpatched `tla2tools.jar` (detecting `tlaplus-execution-stats-collection01`) and asserts **zero DNS and zero HTTP** in empty `HOME`s across TLC, REPL, `apalache-mc typecheck`/`check`, `quint`, and TLAPS (`--parser TLAPM` and `--parser SANY`).
2. **Immutable Upstream Pinning & `autobump.sh` Hygiene (`F-02`, `F-07`, `F-08`, `A-03`, `A-09`):**
   - **`tlaplus` (`E3.1`):** Pin immutable per-build **CalVer tags** (never force-moved `v1.8.0`), patch out the `jgit` Ant task (which fails without `.git` history per upstream `main.yml`), inject CalVer rev into the manifest, and bump `CommunityModules` independently.
   - **`apalache` (`E3.2`, `E3.5`, `E7.2`):** Fail closed (`exit 2`) on `apalache-mc server` unless `APALACHE_ALLOW_WILDCARD_BIND=1` (since `v0.63.0` `ServerCmd.scala` has no `--host` flag); request upstream `--host`. Both `E3.2` (Homebrew) and `E3.5` (Nix — independently per target `aarch64-darwin`, `aarch64-linux`, `x86_64-linux`, never just inheriting Homebrew's inventory!) MUST inventory exact `cvc5 1.3.4` and `z3-turnkey 4.14.1` artifacts, linked native libraries, and license notices, AND both `E3.5` and `E7.2` require affirmative `E1.2` redistribution clearance before bottle or binary cache publication (`A-17`).
   - **`tlaps` (`E3.3`) & `tlapm-mcp` (`E3.4`):** Pin `tlapm-mcp` to semver tag `v0.0.2`. For `tlaps`, select policy via `TLAPS_POLICY=wait|mirror|tagged`: `wait` (defer `E1.7`/`E3.3`/`E3.4`/`E3.6`/`E7.3` until immutable `v1.6.0` tags — without blocking `tlauc` or `dafny`!), `mirror` (dated 3-platform snapshot via `E1.7` with before/after digest checks + prover license review under `E1.2` + `livecheck { skip ... }`), or `tagged` (consume upstream immutable `v1.6.0` tag directly without `E1.7`, still gated on `E1.2` prover/`translate/` LGPL-2.1+LE review). Guard/disable `--parser SANY` until `xml.ml`/`system.ml` unquoted shell parsing is patched to argv-safe execution and passes spaced-path + leading-dash tests (`A-16`).
   - **`z3@4.16` (`E4.1`) & `dafny` (`E4.2`, `E4.3`, `A-09`):** Freeze Homebrew `z3@4.16` strictly at **`4.16.0`** (`livecheck { skip "Pinned to Dafny DefaultZ3Version 4.16.0; bump in lockstep with dafny" }`, preventing silent drift to `4.16.1`!). In `dafny` (`E4.2`/`E4.3`), link `z3@4.16` at `libexec/z3/bin/z3-4.16.0` AND make the Bash 3.2 wrapper **explicitly assert the pinned binary exists and matches `4.16.0` (failing closed `exit 2` on a missing pin unless caller explicitly passed `--solver-path`)**! Test both intact-pin with conflicting `PATH` `z3` AND broken-pin refusal! Gate Homebrew `dafny` (`E4.3`) on upstream's first `.NET 10` tag (`DAFNY_POLICY=wait`, or `DAFNY_POLICY=interim-pin` with `livecheck { skip ... }`).
   - **Dafny wrapper & Nix restore (`A-06`, `A-07`):** Set `DOTNET_CLI_TELEMETRY_OPTOUT=1`, `DOTNET_NOLOGO=1`, `DOTNET_ROOT`; on Linux if `XDG_RUNTIME_DIR` is unset, create an owned **private `0700` temp dir** with `EXIT` cleanup trap (never shared `/tmp`); inject single `--log-location "${XDG_STATE_HOME:-$HOME/.local/state}/dafny"` before `--` for `server` only (honoring explicit user `--log-location`, preserving `argv` & exit status). In `E4.2` (Nix), inventory `dotnet-tools.json` + all per-target runtime packs, prefetch complete offline feeds, publish `--no-restore`, and test in empty offline caches.
3. **Lean MCP & `elan` Hardening (`F-11`, `A-05`, `N-04`, `N-09`):**
   - Full `docs/agent-context.md:34-41` `uv` wheel hygiene for `lean-lsp-mcp` (`E5.1`) and `lean-probe` (`E5.2`).
   - `lean-lsp-mcp` wrapper **always unions** the 4 remote exclusions (`lean_leansearch,lean_leanfinder,lean_hammer_premise,lean_loogle`) with any user `LEAN_MCP_DISABLED_TOOLS` unless explicit fail-closed opt-in (`HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1` or `LEAN_LSP_MCP_REMOTE_SEARCH=1`) is set, forces `LEAN_LOOGLE_LOCAL_ONLY=true`, stops flag scanning at `--`, and rejects non-loopback `--host` with `exit 2`.
   - Set `ELAN_GITHUB_TOKEN_SOURCE=none` across ALL Lean Nix shells (`default`, `lean`, `formal`, `code-proof-shell`).
4. **Full Offline Provenance Gate (`A-14`):**
   ```bash
   scripts/verify-provenance.sh --offline \
     --bundle-dir "$BUNDLE_DIR" \
     --trusted-root "$TRUSTED_ROOT" \
     --trusted-root-sha256 "$TRUSTED_ROOT_SHA256" \
     --require-cosign --all-tags --json <formulae...>
   ```
   Assert non-empty passing results for every `(formula, tag)` pair across `arm64_tahoe`, `arm64_linux`, and `x86_64_linux` (zero skipped `cosign` checks!).

---

### Decision 4 — OpenAPM 4-Harness Agent Skills & Auditor Architecture (`artagon/homebrew-aitools/plugins/`)

- **Zero banned paths inside `plugins/*/` (`F-05`, `N-01`):** Keep all eval suites under **`tests/plugin-evals/<plugin>/`**. Never place `evals/`, `rules/`, `apm.yml`, `.mcp.json`, `mcp.json`, or root `plugin.json` inside `plugins/<pkg>/`.
- **M2b 4-Manifest Parity + 3 Root Marketplaces + Dynamic Packaging Tests (`N-03`, `E6.6`):**
  - Each plugin (`artagon-dafny`, `artagon-lean`, `artagon-tlaplus`, `artagon-code-proof`) ships 4 per-plugin manifests (`.claude-plugin`, `.codex-plugin`, `.antigravity-plugin` omitting `skills`/`hooks`/`agents` & matching `displayName`, `.github/plugin`) + valid SPDX `"MIT"` `LICENSE` + `README.md` + `openai.yaml` (`policy.allow_implicit_invocation: false` on `*-setup`, `dependencies.tools` on MCP skills) + 5-surface `references/install-harnesses.md` (Claude, Codex, Agy `serverUrl`/worktree trust, Copilot CLI, Copilot Cloud `NOT_SUPPORTED`).
  - Read-only auditor subagents (`*-auditor.md`) omit `model: inherit`, enforce `mutations=none` + read-only MCP tool allowlists (`tla-auditor` allows only `validate_spec`, `list_invariants`, `check_spec`, `replay_scenario`), and document Codex's manual `sandbox_mode = "read-only"` note.
  - Validate with `apm pack --offline --check-clean`, `claude plugin validate`, `agy plugin validate --json`, `./scripts/update-tap-docs.sh --check`, and `bats --tap tests/plugin_apm_packaging.bats tests/tap_docs.bats` (Bash 3.2 + 5+).
- **Canonical Plugin & Anti-Cheat Gate Roster:**
  1. **`plugins/artagon-dafny/`** (`MIT`): `dafny-verify` (specs, proofs, builds), `dafny-audit` (`dafny-audit.sh` runs `dafny verify` and `dafny audit` separately + frozen spec-header hash diff + negative controls), `dafny-setup` (`dafny-doctor.sh`), `dafny-auditor`.
  2. **`plugins/artagon-lean/`** (`MIT`): `lean-prove`, `lake-project`, `lean-audit` (`lean-audit.sh`: `#print axioms` allowlist, `lake env leanchecker --fresh`, `@[implemented_by]`/`@[extern]`/`@[csimp]`/`unsafe` scan, `lake comparator`, `lean4#15880` clean-build guard), `lean-setup` (`lean-doctor.sh` incl. `lean-beam-mcp` & `ELAN_GITHUB_TOKEN_SOURCE`), `lean-auditor`.
  3. **`plugins/artagon-tlaplus/`** (`MIT`): `tla-model`, `tla-check` (incl. `references/tla-connect-mbt.md` + `tla-flip-check.sh` in `mktemp -d` w/ `EXIT` trap requiring passing baseline + `>=1` `Init` state + parsed mutant + named violation trace), `tla-proof`, `tla-setup` (`tla-doctor.sh` checking native+JVM tools, telemetry status, and Quint Apalache config), `tla-auditor`.
  4. **`plugins/artagon-code-proof/`** (clean-room **`MIT`** bridge; zero verbatim Meta text/prompts): `code-proof-workflow`, **standalone passive Bash 3.2 `code-proof-doctor.sh`** (reads metadata only — NEVER auto-runs upstream's mutating `preflight.sh`!), `code-proof-auditor`.

---

## 2. Operator Decisions Required Before Materializing Beads

Pass these exact environment choices to the crash-safe Beads creation script in [`beads-epics-proposal.md`](beads-epics-proposal.md) §5:

1. **Repository creation (`E1.3`, `E1.5`):** Confirm creation of `artagon/homebrew-formal` and `artagon/formal-nix`.
2. **`RESTRICTED_POLICY=stub|allow|deny` (`E1.2`):** Legal/operator ruling on `facebookresearch/*` non-ML-training/evaluation rider. Default recommended: **`stub`** (keep `plugins/artagon-code-proof/` clean-room MIT + stub-only Nix tests until counsel/operator approves `allow`).
3. **`TLAPS_POLICY=wait|mirror|tagged` (`E1.2`):** Choose **`wait`** (defer `E1.7`/`E3.3`/`E3.4`/`E3.6`/`E7.3` until upstream tags immutable `v1.6.0` — does NOT block `tlauc` or `dafny`!), **`mirror`** (mirror audited 3-platform `1.6.0-pre` snapshot via `E1.7` after prover license review), or **`tagged`** (build directly from immutable upstream `v1.6.0` once tagged, omitting `E1.7`).
4. **`DAFNY_POLICY=wait|interim-pin|tagged` (`E4.3`):** Default recommended: **`wait`** (ship `z3@4.16` + commit-pinned Nix `dafny` immediately; materialize `E4.3`/`E7.4` only once upstream tags a `.NET 10` release (`tagged`) or operator explicitly approves `interim-pin`).
5. **Binary cache host & token owner (`CACHE_POLICY=enabled|skip`, `E8.2`):** Choose Cachix vs Attic (or `skip` to omit `E8.2`) and confirm secret ownership for `main`-only unrestricted pushes.
