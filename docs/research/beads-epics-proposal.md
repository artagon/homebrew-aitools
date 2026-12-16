# Proposed Beads Epics, Tasks, and Dependency DAG (v4 — Converged & Live-Verified)

> **Status:** Converged v4 closing all Round 1, Round 2, and Round 3 NTM swarm findings (`claude-fable`, `codex-astra`, `agy-neon`).
> **Tracker safety:** `.beads/` does **not** exist in this repository and has **not** been created or mutated. Do **not** run §5 in a production repo until the operator confirms the policy switches in [`plan-taps-flakes-skills.md`](plan-taps-flakes-skills.md) §2.

## 1. DAG Summary & Verified Invariants

- **Scale:**
  - **Full policy (`RESTRICTED_POLICY=allow TLAPS_POLICY=mirror DAFNY_POLICY=tagged CACHE_POLICY=enabled`):** **8 Epics, 43 Tasks, 95 Blocker Edges** across **10 Topological Waves**.
  - **Tagged-TLAPS full policy (`RESTRICTED_POLICY=allow TLAPS_POLICY=tagged DAFNY_POLICY=tagged CACHE_POLICY=enabled`):** **8 Epics, 42 Tasks, 91 Blocker Edges** across **10 Topological Waves** (omits `E1.7` snapshot mirror).
  - **Recommended default (`RESTRICTED_POLICY=stub TLAPS_POLICY=wait DAFNY_POLICY=wait CACHE_POLICY=enabled`):** **8 Epics, 36 Tasks, 73 Blocker Edges** across **9 Topological Waves**.
  - **Explicit Backlog (not created by §5):** `B1` (`cvc5`), `B2` (`tlafmt`).
- **Repositories:** **`A`** = `artagon/homebrew-aitools`, **`F`** = `artagon/homebrew-formal`, **`N`** = `artagon/formal-nix` (cross-linked from `artagon/artagon-nix`).
- **Invariants:**
  1. **Strictly acyclic & file-disjoint:** Every dependency points to a strictly earlier wave (`Wave(dep) < Wave(task)`). Unordered tasks within the same repo never own the same file (`E1.1` lists files explicitly without overlapping `E1.2`; `formal-nix` uses directory auto-discovery; when both `TLAPS_POLICY!=wait` and `DAFNY_POLICY!=wait` are enabled, `E7.4` depends on `E7.3` in the DAG itself so they never run concurrently on `README.md`/`ABOUT.md`).
  2. **Per-formula atomic companion docs PRs (`A-02`):** Inside every publish train (`E5.3`, `E7.1`–`E7.4`), each individual `Formula/<name>.rb` publish via `publish.yml` is paired immediately with its own companion non-formula PR (updating `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/<name>/AGENTS.md`, and `tests/formulae/<name>.bats`) before rebasing and publishing the next formula in the train.
  3. **Affirmative license clearance before redistribution (`A-17`, `Fable R3-03`):** Both `E7.2` (Homebrew Apalache bottles) and `E3.5` (Nix Apalache, feeding `E8.2` binary cache) depend directly on `E1.2`, and `E3.5` independently verifies exact per-target Nix `cvc5 1.3.4` and `z3-turnkey 4.14.1` artifacts, native linkage, and license notices.
  4. **Pattern-3 ordering note (`R2-N2`):** `E5.1`/`E5.2` (`lean-lsp-mcp`, `lean-probe`) do **not** embed Pattern-3 `resource "artagon-plugins"` in v1 (plugins distribute via `apm.yml` + 3 marketplaces in `E6.7`), so `E6.7` depending on `E5.3` has zero cycle. If any future formula adopts Pattern-3, its plugin PR must merge to `main` first.
  5. **Policy-gated, locked, live-verified import (`R2-03`, `R2-05`, `R3-01`, `R3-02`):** The Bash 3.2 importer in §5 takes `RESTRICTED_POLICY=stub|allow|deny`, `TLAPS_POLICY=wait|mirror|tagged`, `DAFNY_POLICY=wait|interim-pin|tagged`, and `CACHE_POLICY=enabled|skip`. It holds a private outside-checkout atomic `mkdir` lock (`0700`, rejecting symlinks), stores **zero** ID/edge TSV files in the checkout, binds every bead via `--external-ref "artagon-formal:v4:<KEY>"` + exact `fpol:...` label (<=37 chars, within `br`'s 50-char label cap) on the live tracker, rejects policy changes/foreign versions/duplicates BEFORE any write, reconciles creates and `dep add` against LIVE tracker queries, verifies EVERY live issue, parent-child link, and exact blocker set on the tracker BEFORE release, and transitions ONLY `status == "deferred"` beads once!
  6. **Complete enabled-train E2E & final reconciliation coverage (`R2-04`, `R3-03`, `R3-06`):** `E3.6` (`devshells/tlaplus-proof.nix`) depends on `E3.7` (`devshells/tlaplus.nix`); `E8.3` runs after `E7.2` and every enabled late deliverable (`E3.6`, `E5.6`, `E6.8`, `E7.3`, `E7.4`); `E8.4` waits for `E6.7`, `E8.1`, `E8.3`, plus `E6.8` (if restricted != `deny`) and `E8.2` (if cache == `enabled`).

## 2. Epic Dependency Graph (Mermaid)

```mermaid
flowchart TD
    E1["E1 (P0): Foundation, Shared Telemetry Patch, DNS Spy & Canary"]
    E2["E2 (P1): Native TLA+ Tier (tla-rs, tlx, tlauc + Nix)"]
    E3["E3 (P1): JVM, Quint & Proof TLA+ Tier (tlaplus, apalache, quint, tlaps, tlapm-mcp)"]
    E4["E4 (P1): Dafny (.NET 10) & Frozen Z3 4.16.0"]
    E5["E5 (P1): Lean MCPs (aitools) & Dual-Lane Lean / Restricted Nix"]
    E6["E6 (P1): OpenAPM 4-Harness Plugins & Auditor Subagents (aitools)"]
    E7["E7 (P1): Serialized homebrew-formal Publish Trains (Per-Formula Companion PRs)"]
    E8["E8 (P2): Templates, Main-Only Binary Cache, E2E Matrix & Final Sync"]

    E1 --> E2
    E1 --> E3
    E1 --> E4
    E1 --> E5
    E1 --> E6
    E1 --> E7
    E1 --> E8
    E2 --> E3
    E2 --> E7
    E3 --> E7
    E4 --> E7
    E5 --> E6
    E2 --> E8
    E3 --> E8
    E4 --> E8
    E5 --> E8
    E6 --> E8
    E7 --> E8
```

## 3. Complete Epic & Task Catalog (8 Epics, 43 Tasks)

### Epic E1 (`P0`) — Foundation, Shared Telemetry Patch, DNS Spy, & Publish Canary
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E1.1` | `A` | `P0` | Land research docs & ratify topology ADR on clean PR off `main` (not `feat/headroom-zantos`) | *(none)* | `docs/research/README.md`, `docs/research/dafny.md`, `docs/research/lean-lake-codeproof.md`, `docs/research/tlaplus-ecosystem.md`, `docs/research/formal-skills-mcp.md`, `docs/research/plan-taps-flakes-skills.md`, `docs/research/beads-epics-proposal.md`, `docs/research/adr-0001-formal-toolchain-topology.md` | `./scripts/update-tap-docs.sh --check`, `bats --tap tests/tap_docs.bats` (Bash 3.2+5), PR clean against `main` |
| `E1.2` | `A` | `P0` | Operator license & policy sign-off (`facebookresearch/*` rider, TLAPS mirror + bundled provers/`translate/` LGPL-2.1+LE, Apalache bundled `cvc5 1.3.4`/`z3-turnkey 4.14.1` redistribution clearance, binary cache policy) | *(none)* | `docs/research/adr-0002-restricted-licenses.md` | Recorded affirmative operator rulings for `RESTRICTED_POLICY`, `TLAPS_POLICY`, `DAFNY_POLICY`, `CACHE_POLICY`, and Apalache bundled solver redistribution |
| `E1.3` | `F` | `P0` | **Highest-risk:** Bootstrap `artagon/homebrew-formal` CI, OIDC signing, provenance, `autobump.sh`, `ast-grep`, & Bats parameterized to `homebrew-formal` (no `check-aitools-lock.sh`) | `E1.1` | `.github/workflows/{tests,publish,sign-bottles,attest,autobump}.yml`, `scripts/{autobump,verify-provenance,update-tap-docs,update-readme-bottles}.sh`, `scripts/ci/*`, `sgconfig.yml`, `rules/**`, `tests/**` | Zero `homebrew-aitools`/`aitools` identity refs; `actionlint`; `zizmor --persona=auditor`; `ast-grep test`; negative cross-tap fixture rejects `aitools` bundle; Bats Bash 3.2+5 green |
| `E1.4` | `F` | `P0` | **End-to-end pipeline canary:** Author & publish `manyan` (`v0.29.2`, C11 `make`) across `arm64_tahoe`, `arm64_linux`, `x86_64_linux` + immediate companion docs PR | `E1.3` | `Formula/manyan.rb`, `tests/formulae/manyan.bats`, `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/manyan/AGENTS.md` | `brew style`/`audit --strict --online`/`livecheck`; `publish.yml` green all 3 tags; `verify-provenance.sh --offline --bundle-dir ... --trusted-root ... --trusted-root-sha256 ... --require-cosign --all-tags --json`; `tap_docs.bats` |
| `E1.5` | `N` | `P0` | Bootstrap `artagon/formal-nix` multi-system flake (`aarch64-darwin`, `aarch64-linux`, `x86_64-linux`) with upfront inputs (`nixpkgs`, optional `lean4-nix`) & directory auto-discovery + cross-link from `artagon/artagon-nix` | `E1.1` | `flake.nix`, `flake.lock`, `lib/**`, `.github/workflows/check.yml`, `README.md`, `LICENSE` | `nix flake check` green on all 3 systems; auto-discovery verified without editing `flake.nix` per package |
| `E1.6` | `F` | `P0` | Own canonical 3-method `ExecutionStatisticsCollector` telemetry patch (`collect0`, `isEnabled`, `getOptInDNSRecord`) + SHA-256 digest + JVM `InetAddressResolverProvider` DNS-spy harness | `E1.3` | `patches/tlaplus-disable-telemetry.patch`, `patches/tlaplus-disable-telemetry.patch.sha256`, `tests/helpers/net-spy/**`, `tests/net_spy.bats` | Positive control catches `tlaplus-execution-stats-collection01` on unpatched `tla2tools.jar`; patched control passes with `0` DNS/HTTP hits |
| `E1.7` | `F` | `P2` | *(Only if `TLAPS_POLICY=mirror`)* Add dated 3-platform upstream snapshot mirror workflow for mutable `tlapm` `1.6.0-pre` assets with before/after digest checks | `E1.2`, `E1.3` | `.github/workflows/mirror-upstream.yml`, `scripts/ci/mirror-upstream.sh`, `tests/mirror_upstream.bats` | `actionlint` + `zizmor`; before/after digest parity verified; immutable mirror release created |

### Epic E2 (`P1`) — Native Non-JVM TLA+ Tier
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E2.1` | `F` | `P1` | Author `Formula/tla-rs.rb` (`v0.24.12`, Cargo `--locked`, installs `tla` + `tla-mcp` across all 3 platforms) + `tests/formulae/tla-rs.bats` | `E1.4` | `Formula/tla-rs.rb`, `tests/formulae/tla-rs.bats` | `brew style`/`audit`/`livecheck`; `tla --validate` + `tla-mcp` stdio handshake + mandatory `max_states`/`max_depth`/`max_seconds` check |
| `E2.2` | `F` | `P1` | Author `Formula/tlaplus-tlx.rb` (`v0.3.1`, Cargo `--locked`, installs `bin/tlx`, zero collision with `homebrew/core/tlx`) + `tests/formulae/tlaplus-tlx.bats` | `E1.4` | `Formula/tlaplus-tlx.rb`, `tests/formulae/tlaplus-tlx.bats` | `brew style`/`audit`/`livecheck`; `tlx check` passes smoke spec without Java; verifies zero link collision with `homebrew/core/tlx` |
| `E2.3` | `F` | `P2` | Author `Formula/tlauc.rb` (`v1.1.0`, Cargo `--locked`) + `tests/formulae/tlauc.bats` | `E1.4` | `Formula/tlauc.rb`, `tests/formulae/tlauc.bats` | `brew style`/`audit`/`livecheck`; ASCII<->Unicode roundtrip test |
| `E2.4` | `N` | `P1` | Package `manyan`, `tla-rs`, `tlaplus-tlx`, `tlauc` in `formal-nix` + `checks/tla-native.nix` | `E1.5` | `pkgs/manyan/**`, `pkgs/tla-rs/**`, `pkgs/tlaplus-tlx/**`, `pkgs/tlauc/**`, `checks/tla-native.nix` | `nix flake check` passes DieHard, `-lint`, `-symbolic`, `tlx check`, and `tla-mcp` budget tests on all 3 systems |

### Epic E3 (`P1`) — JVM, Quint, & Proof TLA+ Tier
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E3.1` | `F` | `P1` | Author `Formula/tlaplus.rb` from immutable **CalVer tag** (patch out `jgit` Ant task, inject CalVer rev, apply & digest-verify `E1.6`'s patch, bundle `CommunityModules-deps.jar`, ship `tlc`/`tlasany`/`pcal`/`tlatex`/`tlarepl`/`tlafmt-java`) | `E1.4`, `E1.6` | `Formula/tlaplus.rb`, `tests/formulae/tlaplus.bats` | `brew style`/`audit`; JVM DNS-spy (`E1.6`) confirms `0` DNS/HTTP in empty `HOME` for TLC & REPL; `CommunityModules` smoke spec passes |
| `E3.2` | `F` | `P1` | Author `Formula/apalache.rb` (`v0.63.0`, inject `E1.6`'s compiled `ExecutionStatisticsCollector.class` into `lib/apalache.jar`, fail-closed `exit 2` on `server` unless `APALACHE_ALLOW_WILDCARD_BIND=1`, inventory per-arch linked libs & notices for bundled `cvc5 1.3.4` & `z3-turnkey 4.14.1`) | `E1.4`, `E1.6`, `E3.1` | `Formula/apalache.rb`, `tests/formulae/apalache.bats` | `brew style`/`audit`/`livecheck`; DNS-spy confirms `0` DNS/HTTP; `apalache-mc server` exits `2` by default; per-arch `cvc5`/`z3` license & linkage inventory complete; `cosign --digest` verified |
| `E3.3` | `F` | `P2` | *(If `TLAPS_POLICY=mirror\|tagged`)* Author `Formula/tlaps.rb`: pin patched SANY JAR from `E3.1` by digest, patch/guard `xml.ml`/`system.ml` unquoted SANY paths, verify relocation + Poly/ML heaps + Z3 + `tlapm_lsp` + notices | `E1.2`, `E1.4`, `E1.6`, `E3.1` *(+ `E1.7` if `mirror`)* | `Formula/tlaps.rb`, `tests/formulae/tlaps.bats` | Relocated `tlapm --strict` & `tlapm_lsp --stdio` pass; spaced-path/leading-dash SANY passes or SANY stays fail-closed; DNS-spy `0` hits; license inventory complete |
| `E3.4` | `F` | `P2` | *(Paired with `E3.3`)* Author `Formula/tlapm-mcp.rb` (`v0.0.2`, Go `std_go_args`, stdio MCP); verify live `--strict` integration against `E3.3` | `E3.3` | `Formula/tlapm-mcp.rb`, `tests/formulae/tlapm-mcp.bats` | `brew style`/`audit`/`livecheck`; stdio `check` & `prove --strict` return structured obligation results against `tlapm` |
| `E3.5` | `N` | `P1` | Package `tlaplus` (CalVer + `E1.6` patch digest) and `apalache` (patched collector + fail-closed `server` + independent per-target Nix verification of exact `cvc5 1.3.4` & `z3-turnkey 4.14.1` artifacts, native linkage, and notices under affirmative `E1.2` clearance) in `formal-nix` + `checks/tla-jvm.nix` | `E1.2`, `E1.5`, `E3.1`, `E3.2` | `pkgs/tlaplus/**`, `pkgs/apalache/**`, `checks/tla-jvm.nix` | `nix flake check` passes DNS-spy, `tlc`, `tlasany`, `apalache-mc typecheck`, `server` exit `2`, and per-target Nix `cvc5`/`z3` artifact, linkage, & notice audit before caching |
| `E3.6` | `N` | `P2` | *(If `TLAPS_POLICY=mirror\|tagged`)* Package `tlaps` (with patched SANY JAR + DNS-spy check) and `tlapm-mcp` (`v0.0.2`) + `devshells/tlaplus-proof.nix` (extending `E3.7` `devshells/tlaplus.nix`) + `checks/tla-proof.nix` | `E1.5`, `E3.5`, `E3.7` *(+ `E1.7` if `mirror`)* | `pkgs/tlaps/**`, `pkgs/tlapm-mcp/**`, `devshells/tlaplus-proof.nix`, `checks/tla-proof.nix` | `nix flake check` proves sample TLA+ theorem with `tlapm --strict` & `tlapm-mcp`, verifies `devshells/tlaplus-proof.nix` extends `devshells/tlaplus.nix`, and passes DNS-spy check on both parsers (or SANY refusal) |
| `E3.7` | `N` | `P1` | Override `nixpkgs` `quint` (`0.33.1`) bundled `apalacheDist` with our hardened `E3.5` `apalache` + add `devshells/tlaplus.nix` (WITHOUT TLAPS) + `checks/quint-ir.nix` | `E1.5`, `E2.4`, `E3.5` | `pkgs/quint/**`, `devshells/tlaplus.nix`, `checks/quint-ir.nix` | `nix flake check` confirms `quint verify` routes through hardened launcher (default server refusal + separate offline Quint->Apalache IR exchange + DNS-spy `0` hits) |

### Epic E4 (`P1`) — Dafny (`.NET 10`) & Frozen Z3 `4.16.0`
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E4.1` | `F` | `P1` | Author keg-only `Formula/z3@4.16.rb` **frozen at `4.16.0`** (`livecheck { skip "Pinned to Dafny DefaultZ3Version 4.16.0; bump in lockstep with dafny" }`, source-built across all 3 platforms) | `E1.4` | `Formula/z3@4.16.rb`, `tests/formulae/z3-4.16.bats` | `brew style`/`audit`; `z3 --version` == `4.16.0` on all 3 tags |
| `E4.2` | `N` | `P1` | Package commit-pinned `.NET 10` `dafny` + own Nix `z3_4_16` (`4.16.0`, independent of `E4.1`), complete offline per-target `deps.json` + `dotnet-tools.json` closure, `jdk`, hardened wrapper (fail-closed `exit 2` if pinned `z3-4.16.0` missing unless `--solver-path` passed; private `0700` `XDG_RUNTIME_DIR`; `server --log-location`) + `devshells/{dafny,dafny-full}.nix` | `E1.5` | `pkgs/z3_4_16/**`, `pkgs/dafny/**`, `devshells/dafny.nix`, `devshells/dafny-full.nix`, `checks/dafny.nix` | Cold offline Nix build passes; `dafny verify` + separate `dafny audit`; conflicting-`PATH` Z3 test + missing-pin `exit 2` test + `dafny server` read-only store test |
| `E4.3` | `F` | `P2` | *(Materialized if `DAFNY_POLICY=interim-pin\|tagged`)* Author `Formula/dafny.rb` on `.NET 10`, linking `z3@4.16` (`4.16.0`) at `libexec/z3/bin/z3-4.16.0` with fail-closed pin check | `E4.1`, `E4.2` | `Formula/dafny.rb`, `tests/formulae/dafny.bats` | `brew style`/`audit`/`livecheck`; `dafny verify` + `dafny audit` + `dafny run --target:java`; conflicting-`PATH` + missing-pin `exit 2` + Bash 3.2/5 argv/`--` tests |

### Epic E5 (`P1`) — Lean MCP Servers (`aitools`) & Dual-Lane Lean / Restricted Nix
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E5.1` | `A` | `P1` | Author `Formula/lean-lsp-mcp.rb` (`v0.33.0`, `uv` rules w/ `--exclude-newer`, `@rpath`, Linux `libz.so.1` check, Bash 3.2 wrapper always unioning remote exclusions unless fail-closed opt-in, loopback `--host` `exit 2`; no Pattern-3 `resource` in v1) | `E1.1` | `Formula/lean-lsp-mcp.rb` | `brew style`/`audit`/`livecheck`; `ast-grep scan`; empty/partial/malformed `LEAN_MCP_DISABLED_TOOLS` + non-loopback `--host` exit `2` verified |
| `E5.2` | `A` | `P1` | Author `Formula/lean-probe.rb` (`v0.4.0`, `uv` rules, zero-network warm `LeanInteract` stdio MCP; no Pattern-3 `resource` in v1) | `E1.1` | `Formula/lean-probe.rb` | `brew style`/`audit`/`livecheck`; `ast-grep scan`; pre-staged & missing-REPL empty-`HOME` tests |
| `E5.3` | `A` | `P1` | Publish Lean MCP train sequentially (`lean-lsp-mcp`, then `lean-probe`), each paired immediately with its own companion docs & wrapper Bats PR | `E5.1`, `E5.2` | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/lean-lsp-mcp/AGENTS.md`, `docs/packages/lean-probe/AGENTS.md`, `tests/lean_mcp_wrappers.bats` | Each formula `publish.yml` green all 3 tags + `verify-provenance.sh --offline --require-cosign --all-tags` + immediate `tap_docs.bats` green before publishing the next |
| `E5.4` | `N` | `P1` | Package `lean-lsp-mcp` (hardened union wrapper) and `lean-probe` in `formal-nix` + `checks/lean-mcp.nix` | `E1.5`, `E5.1`, `E5.2` | `pkgs/lean-lsp-mcp/**`, `pkgs/lean-probe/**`, `checks/lean-mcp.nix` | `nix flake check` confirms unioned disabled tools, loopback enforcement, and stdio handshakes |
| `E5.5` | `N` | `P1` | Add interactive `devshells/lean.nix` (`pkgs.elan` + `ELAN_GITHUB_TOKEN_SOURCE=none` + MCPs) and pure `devshells/lean-hermetic.nix` (`pkgs.leanPackages.lean4`) + `checks/lean.nix` (with writable scratch dep copy + `lake env leanchecker --fresh`) | `E1.5`, `E5.4` | `devshells/lean.nix`, `devshells/lean-hermetic.nix`, `checks/lean.nix` | `nix flake check` verifies `ELAN_GITHUB_TOKEN_SOURCE=none`, offline `buildLakePackage` w/ real dependency, and `lake env leanchecker --fresh` |
| `E5.6` | `N` | `P2` | *(Materialized ONLY if `RESTRICTED_POLICY=allow\|stub`)* Expose `lhl`, `proofcert` (`x86_64-linux` only), `code-proof`, and `code-proof-shell` strictly under `legacyPackages.<system>.restricted` (opt-in `allowUnfreePredicate` / `--impure`, notice preservation; stub-only metadata/rejection tests under `stub`) | `E1.2`, `E1.5` | `restricted/lhl/**`, `restricted/proofcert/**`, `restricted/code-proof/**` | Default `nix flake check` passes WITHOUT unfree opt-in; under `allow`: `lhl` + `x86_64-linux` `proofcert` `./check.sh` pass & non-`x86_64-linux` rejects `proofcert`; under `stub`: zero upstream fetches |

### Epic E6 (`P1`) — OpenAPM 4-Harness Plugins & Read-Only Auditor Subagents (`aitools`)
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E6.1` | `A` | `P1` | Freeze shared plugin contract: M2b 4-manifest parity, `openai.yaml` sidecars, 5-surface `references/install-harnesses.md` (incl. Copilot Cloud `NOT_SUPPORTED`), passive JSON `*-doctor.sh`, `model`-less auditor frontmatter + Codex `sandbox_mode` note, negative-control soundness gate spec | `E1.1` | `docs/formal-plugin-contract.md` | Reviewed against `tests/plugin_apm_packaging.bats`, `plugins/artagon-qmd/`, and `artagon-agent-skill` |
| `E6.2` | `A` | `P1` | Author `plugins/artagon-dafny/` (`dafny-verify`, `dafny-audit`, `dafny-setup`, `dafny-doctor.sh`, `dafny-audit.sh`, `dafny-auditor`) + `tests/plugin-evals/artagon-dafny/` on branch | `E6.1` | `plugins/artagon-dafny/**`, `tests/plugin-evals/artagon-dafny/**` | Zero banned paths (`evals/`, `rules/`, `apm.yml`, `.mcp.json`) inside `plugins/`; `claude`/`agy plugin validate`; `dafny-audit.sh` passes negative controls |
| `E6.3` | `A` | `P1` | Author `plugins/artagon-lean/` (`lean-prove`, `lake-project`, `lean-audit`, `lean-setup`, `lean-doctor.sh` incl. `lean-beam-mcp`, `lean-audit.sh`, `lean-auditor`, `install-harnesses.md`) + `tests/plugin-evals/artagon-lean/` on branch | `E5.1`, `E5.2`, `E6.1` | `plugins/artagon-lean/**`, `tests/plugin-evals/artagon-lean/**` | Zero banned paths; `claude`/`agy plugin validate`; `lean-audit.sh` catches `sorry`/`@[implemented_by]`/extra axioms/statement drift |
| `E6.4` | `A` | `P1` | Author `plugins/artagon-tlaplus/` (`tla-model`, `tla-check` incl. `references/tla-connect-mbt.md`, `tla-proof`, `tla-setup`, `tla-doctor.sh`, `tla-flip-check.sh`, `tla-auditor`, `install-harnesses.md`) + `tests/plugin-evals/artagon-tlaplus/` on branch | `E6.1` | `plugins/artagon-tlaplus/**`, `tests/plugin-evals/artagon-tlaplus/**` | Zero banned paths; `claude`/`agy plugin validate`; `tla-flip-check.sh` runs in `mktemp -d` w/ `EXIT` trap, rejects empty-`Init`/syntax errors, and passes named-violation mutant test |
| `E6.5` | `A` | `P2` | *(Materialized if `RESTRICTED_POLICY!=deny`)* Author strictly clean-room **MIT** `plugins/artagon-code-proof/` (`code-proof-workflow`, standalone passive `code-proof-doctor.sh`, `code-proof-auditor` — never auto-runs upstream `preflight.sh`!) + `tests/plugin-evals/artagon-code-proof/` (stub-only under `stub`) on branch | `E1.2`, `E6.1` | `plugins/artagon-code-proof/**`, `tests/plugin-evals/artagon-code-proof/**` | Zero copied Meta files; valid SPDX `"MIT"` across all 4 manifests; `code-proof-doctor.sh` performs zero writes/builds; `claude`/`agy plugin validate` |
| `E6.6` | `A` | `P1` | Refactor `tests/plugin_apm_packaging.bats` to derive catalog plugin counts dynamically from `expected_plugins` (replacing hardcoded `12`) | `E1.1` | `tests/plugin_apm_packaging.bats` | `bats --tap tests/plugin_apm_packaging.bats` passes cleanly on existing 12 plugins (Bash 3.2+5) |
| `E6.7` | `A` | `P1` | Atomically land & register `artagon-dafny`, `artagon-lean`, `artagon-tlaplus` across `apm.yml`, 3 repo marketplaces, `tests/plugin_apm_packaging.bats`, `README.md`, and `ABOUT.md` | `E5.3`, `E6.2`, `E6.3`, `E6.4`, `E6.6` | `apm.yml`, `.claude-plugin/marketplace.json`, `.agents/plugins/marketplace.json`, `.github/plugin/marketplace.json`, `tests/plugin_apm_packaging.bats`, `README.md`, `ABOUT.md` | `apm pack --offline --check-clean`; `claude`/`agy plugin validate`; `update-tap-docs.sh --check`; `bats --tap tests/plugin_apm_packaging.bats tests/tap_docs.bats` (Bash 3.2+5) |
| `E6.8` | `A` | `P2` | *(If `E6.5` materialized)* Atomically land & register `artagon-code-proof` across `apm.yml`, 3 repo marketplaces, `tests/plugin_apm_packaging.bats`, `README.md`, and `ABOUT.md` | `E6.5`, `E6.7` | `apm.yml`, `.claude-plugin/marketplace.json`, `.agents/plugins/marketplace.json`, `.github/plugin/marketplace.json`, `tests/plugin_apm_packaging.bats`, `README.md`, `ABOUT.md` | Same full gate as `E6.7` (16 total plugins) |

### Epic E7 (`P1`) — Serialized `homebrew-formal` Publish Trains (Atomic Per-Formula Companion Docs PRs)
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E7.1` | `F` | `P1` | **Publish Train A:** Publish `tla-rs`, `tlaplus-tlx`, `tlauc`, `z3@4.16` one-by-one via `publish.yml`, landing EACH formula's immediate companion PR (`README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/<name>/AGENTS.md`, `tests/formulae/<name>.bats`) before advancing to the next formula | `E2.1`, `E2.2`, `E2.3`, `E4.1` | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/{tla-rs,tlaplus-tlx,tlauc,z3@4.16}/AGENTS.md` | After EVERY single formula: `publish.yml` green all 3 tags + `verify-provenance.sh --offline --require-cosign --all-tags` + `tap_docs.bats` green |
| `E7.2` | `F` | `P1` | **Publish Train B:** Publish `tlaplus`, then `apalache` (under affirmative `E1.2` bundled solver redistribution clearance) one-by-one with immediate per-formula companion docs & Bats PRs | `E1.2`, `E3.1`, `E3.2`, `E7.1` | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/{tlaplus,apalache}/AGENTS.md` | Affirmative `E1.2` clearance recorded + per-formula provenance + DNS-spy + `tap_docs.bats` green |
| `E7.3` | `F` | `P2` | *(Materialized if `TLAPS_POLICY=mirror\|tagged`)* **Publish Train C:** Publish `tlaps`, then `tlapm-mcp` one-by-one with immediate per-formula companion PRs | `E3.3`, `E3.4`, `E7.2` | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/{tlaps,tlapm-mcp}/AGENTS.md` | Per-formula provenance + relocation + `tap_docs.bats` green |
| `E7.4` | `F` | `P2` | *(Materialized if `DAFNY_POLICY=interim-pin\|tagged`)* **Publish Train D:** Publish `dafny` (`.NET 10`) with immediate companion PR | `E4.3`, `E7.3` *(if `TLAPS_POLICY!=wait`)* or `E7.2` *(if `TLAPS_POLICY=wait`)* | `README.md`, `ABOUT.md`, `docs/packages/README.md`, `docs/packages/dafny/AGENTS.md` | Provenance + Z3 pin/missing-pin refusal + `tap_docs.bats` green |

### Epic E8 (`P2`) — Templates, Main-Only Binary Cache, Cross-Repo E2E Matrix, & Final Sync
| ID | Repo | Pri | Task | Depends On | Owned Paths | Verification Gate |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| `E8.1` | `N` | `P2` | Add `templates/{dafny,lean-lake,tlaplus,formal-all}` + lightweight native `devshells/default.nix` + full `devshells/formal.nix` + `checks/templates.nix` | `E2.4`, `E3.7`, `E4.2`, `E5.5` | `templates/**`, `devshells/default.nix`, `devshells/formal.nix`, `checks/templates.nix` | `nix flake check` initializes and checks all 4 templates cleanly |
| `E8.2` | `N` | `P2` | *(Materialized if `CACHE_POLICY=enabled`)* Enable binary cache publishing (Cachix/Attic) from trusted `main` ONLY, explicitly excluding `legacyPackages.*.restricted` closures | `E1.2`, `E1.5` | `.github/workflows/cache.yml` | `actionlint` + `zizmor`; verifies zero restricted store paths pushed; cold-host substitution verified |
| `E8.3` | `F` | `P2` | Run full cross-repository 3-platform E2E matrix (`arm64_tahoe`, `x86_64_linux`, `arm64_linux`) across ALL enabled published trains: offline provenance (`--require-cosign --all-tags`), zero dotfile mutation, zero unexpected DNS/HTTP, doctor scripts + auditor subagents | `E5.3`, `E6.7`, `E7.2` *(+ `E3.6`/`E7.3` if `TLAPS!=wait`, `E5.6`/`E6.8` if `RESTRICTED!=deny`, `E7.4` if `DAFNY!=wait`)* | `.github/workflows/e2e.yml`, `tests/e2e/**` | All enabled-train matrix cells green on final published heads; zero skipped cosign checks; zero unexpected DNS or home mutations |
| `E8.4` | `A` | `P2` | Final reconciliation of `homebrew-aitools` maintenance docs (`docs/agent-context.md`, `TOOLS.md`, cross-links, and explicit deferred-scope record for any `wait`/`deny`/`skip` trains) | `E6.7`, `E8.1`, `E8.3` *(+ `E6.8` if `RESTRICTED!=deny`, `E8.2` if `CACHE=enabled`)* | `docs/agent-context.md`, `TOOLS.md` | `./scripts/update-tap-docs.sh --check`, `bats --tap tests/tap_docs.bats tests/plugin_apm_packaging.bats`, `ast-grep scan` |

### Explicit Backlog (Out of Critical Path; Not Created by §5)
- **`B1` (`F`, `P3`):** `Formula/cvc5.rb` (`v1.5.0`, requires per-platform linked-library GPL vs BSD-3-Clause audit first).
- **`B2` (`F`, `P3`):** `Formula/tlafmt.rb` (`v0.4.1`, optional Rust formatter alongside `tlaplus` `formatter.Main` and `manyan -fmt`).

---

## 4. Critical Path & Parallel Wave Schedule

- **Full 43-task policy (`allow + mirror + tagged + enabled`, 95 edges, 10 waves):**
  - Critical path (length 10): `E1.1 → E1.3 → E1.4 → E3.1 → E3.2 → E3.5 → E3.7 → E3.6 → E8.3 → E8.4` (tied with `E1.1 → E1.3 → E1.4 → E3.1 → E3.2 → E7.2 → E7.3 → E7.4 → E8.3 → E8.4`).
- **Mirror-only policy (`TLAPS!=wait, DAFNY=wait`, 10 waves):** `E3.6` sits in Wave 8 (`E3.7 → E3.6`), placing `E8.3` in Wave 9 and `E8.4` in Wave 10.
- **Dafny-only policy (`TLAPS=wait, DAFNY!=wait`, 9 waves):** `E7.4` shifts to Wave 7 (`E7.2 → E7.4`), placing `E8.3` in Wave 8 and `E8.4` in Wave 9.
- **Recommended default (`stub + wait + wait + enabled`, 36 tasks, 73 edges, 9 waves):** `E8.3` runs in Wave 7 (`E7.2=6 → E8.3=7`), `E8.1` runs in Wave 8, and `E8.4` runs in Wave 9. Critical path (length 9): `E1.1 → E1.3 → E1.4/E1.6 → E3.1 → E3.2 → E3.5 → E3.7 → E8.1 → E8.4`.

| Wave | Parallelizable Tasks (Full 43-Task Policy) | Full Count | Policy-Dependent Wave Shifts |
| :---: | :--- | :---: | :--- |
| **1** | `E1.1`, `E1.2` | 2 | Always Wave 1 |
| **2** | `E1.3`, `E1.5`, `E5.1`, `E5.2`, `E6.1`, `E6.6` | 6 | Always Wave 2 |
| **3** | `E1.4`, `E1.6`, `E1.7`, `E2.4`, `E4.2`, `E5.3`, `E5.4`, `E5.6`, `E6.2`, `E6.3`, `E6.4`, `E6.5`, `E8.2` | 13 | `E1.7` (`mirror` only); `E5.6`/`E6.5` (`!=deny`); `E8.2` (`enabled`) |
| **4** | `E2.1`, `E2.2`, `E2.3`, `E3.1`, `E4.1`, `E5.5`, `E6.7` | 7 | Always Wave 4 |
| **5** | `E3.2`, `E3.3`, `E4.3`, `E6.8`, `E7.1` | 5 | `E3.3` (`TLAPS!=wait`); `E4.3` (`DAFNY!=wait`); `E6.8` (`!=deny`) |
| **6** | `E3.4`, `E3.5`, `E7.2` | 3 | `E3.4` (`TLAPS!=wait`) |
| **7** | `E3.7`, `E7.3` | 2 | `E7.3` (`TLAPS!=wait`); `E7.4` shifts here if `TLAPS=wait & DAFNY!=wait`; `E8.3` shifts here if both wait |
| **8** | `E3.6`, `E7.4`, `E8.1` | 3 | `E3.6` (`TLAPS!=wait`); `E7.4` here when both enabled; `E8.3` shifts here if `TLAPS=wait & DAFNY!=wait` |
| **9** | `E8.3` | 1 | Wave 9 if `TLAPS!=wait`; Wave 8 if `TLAPS=wait & DAFNY!=wait`; Wave 7 if both wait |
| **10** | `E8.4` | 1 | Wave 10 if `TLAPS!=wait`; Wave 9 if `TLAPS=wait` |
| **Total** | | **43** | *(36 tasks under recommended default; 42 under `TLAPS_POLICY=tagged`)* |

---

## 5. Locked, Live-Verified, Policy-Parameterized Beads Importer (UNEXECUTED IN REPO)

> **Verified live (`2026-12-16`) in isolated disposable `/tmp` test directories against BOTH `bd` and `br` (zero repository mutations):**
> - **Exclusive maintenance window:** Neither `bd` nor `br` exposes a multi-command cross-process ACID transaction across `dep list` + `update`. Run this importer during an exclusive single-writer maintenance window; in addition to its private `mkdir` lock, the script performs live per-issue `show` checks before every `update` and a full post-release graph + status re-verification (`exit 3` on concurrent drift).
> - **Never mutates `AGENTS.md` or Git hooks:** Initialize any new tracker with **`bd init --skip-agents --skip-hooks`** (`Formula/bd.rb:86-87,133-134`) or **`br init`**.
> - **Zero checkout-controlled state files (`R3-02`):** Runs under `umask 077` with an atomic `0700` `mkdir` lock (`pid` recorded) strictly outside the checkout and git top-level (`${XDG_STATE_HOME:-$HOME/.local/state}/artagon-formal-import/lock-<sha256>`), rejecting checkout descendants, ancestor symlinks, untrusted parent ownership, and non-`0700` lock directories.
> - **Strict live reconciliation & policy binding (`R2-03`, `R2-05`, `R3-01`):** Requires a recognized `list --json` payload (never treats unknown JSON as empty), selects managed records by reserved `artagon-formal:` ref **OR** `formal-graph:`/`fpol:` labels, rejects missing refs/mismatched policy/foreign graph versions/duplicates/extra keys BEFORE any write, reconciles creates only on proven absence, verifies EVERY live epic (empty parent-child set), task (exact declared parent), and exact blocker set BEFORE release, re-checks each bead's live status via `show --json` immediately before transitioning ONLY `deferred -> open`, and re-verifies the live graph + statuses after release.

```bash
#!/bin/bash
set -euo pipefail
umask 077

BD="${BD:-bd}"
RESTRICTED_POLICY="${RESTRICTED_POLICY:?Set RESTRICTED_POLICY=stub|allow|deny}"
TLAPS_POLICY="${TLAPS_POLICY:?Set TLAPS_POLICY=wait|mirror|tagged}"
DAFNY_POLICY="${DAFNY_POLICY:?Set DAFNY_POLICY=wait|interim-pin|tagged}"
CACHE_POLICY="${CACHE_POLICY:-enabled}"
RELEASE_ALL="${RELEASE_ALL:-1}"

case "${RESTRICTED_POLICY}" in
  stub|allow|deny) ;;
  *) echo "Invalid RESTRICTED_POLICY: ${RESTRICTED_POLICY}" >&2; exit 64 ;;
esac
case "${TLAPS_POLICY}" in
  wait|mirror|tagged) ;;
  *) echo "Invalid TLAPS_POLICY: ${TLAPS_POLICY}" >&2; exit 64 ;;
esac
case "${DAFNY_POLICY}" in
  wait|interim-pin|tagged) ;;
  *) echo "Invalid DAFNY_POLICY: ${DAFNY_POLICY}" >&2; exit 64 ;;
esac
case "${CACHE_POLICY}" in
  enabled|skip) ;;
  *) echo "Invalid CACHE_POLICY: ${CACHE_POLICY}" >&2; exit 64 ;;
esac
case "${RELEASE_ALL}" in
  0|1) ;;
  *) echo "Invalid RELEASE_ALL: ${RELEASE_ALL}" >&2; exit 64 ;;
esac

command -v "${BD}" >/dev/null 2>&1 || { echo "Missing tracker CLI: ${BD}" >&2; exit 127; }
command -v jq >/dev/null 2>&1 || { echo "Missing required tool: jq" >&2; exit 127; }

BD_FLAVOR="$(basename "${BD}")"
case "${BD_FLAVOR}" in
  bd|br) ;;
  *) echo "Unsupported BD basename '${BD_FLAVOR}' (expected bd or br)" >&2; exit 64 ;;
esac

if [[ ! -d ".beads" || -L ".beads" ]]; then
  echo "Refusing to run: .beads must be an existing non-symlink directory (run bd init --skip-agents --skip-hooks or br init first)." >&2
  exit 2
fi

sha256_str() {
  if command -v shasum >/dev/null 2>&1; then
    printf '%s' "$1" | shasum -a 256 | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    printf '%s' "$1" | sha256sum | awk '{print $1}'
  else
    echo "Missing shasum/sha256sum" >&2
    return 127
  fi
}

dir_mode_octal() {
  if stat -f '%Lp' "$1" >/dev/null 2>&1; then
    stat -f '%Lp' "$1"
  else
    stat -c '%a' "$1"
  fi
}

CHECKOUT_ROOT="$(pwd -P)"
REPO_ROOT="${CHECKOUT_ROOT}"
if git_top="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  REPO_ROOT="$(cd "${git_top}" && pwd -P)"
fi

validate_state_path() {
  local target="$1" probe="$1" tail="" canon resolved walk="" rem seg mode gw
  if [[ -z "${target}" || "${target}" != /* ]]; then
    echo "Refusing to run: state path must be absolute (${target})." >&2
    return 2
  fi
  # Walk path segments: reject dot/dot-dot segments, user symlinks, and group/world-writable existing ancestors
  rem="${target#/}"
  while [[ -n "${rem}" ]]
  do
    if [[ "${rem}" == */* ]]; then
      seg="${rem%%/*}"
      rem="${rem#*/}"
    else
      seg="${rem}"
      rem=""
    fi
    if [[ -z "${seg}" ]]; then
      continue
    fi
    if [[ "${seg}" == "." || "${seg}" == ".." ]]; then
      echo "Refusing to run: dot or parent-traversal segment in state path (${target})." >&2
      return 2
    fi
    walk="${walk}/${seg}"
    if [[ -L "${walk}" && "${walk}" != "/tmp" && "${walk}" != "/var" ]]; then
      echo "Refusing to run: symlink component in state path (${walk})." >&2
      return 2
    fi
    if [[ -d "${walk}" && "${walk}" != "/tmp" && "${walk}" != "/private/tmp" && "${walk}" != "/var" && "${walk}" != "/private/var" && "${walk}" != "/var/folders" && "${walk}" != "/private/var/folders" ]]; then
      mode="$(dir_mode_octal "${walk}")" || return 2
      gw="${mode#"${mode%??}"}"
      case "${gw}" in
        *[2367]*)
          echo "Refusing to run: existing state ancestor is group- or world-writable (${walk}, mode ${mode})." >&2
          return 2
          ;;
      esac
    fi
  done
  while [[ ! -e "${probe}" && "${probe}" != "/" ]]
  do
    tail="/$(basename "${probe}")${tail}"
    probe="$(dirname "${probe}")"
  done
  if [[ ! -d "${probe}" ]]; then
    echo "Refusing to run: state ancestor is not a directory (${probe})." >&2
    return 2
  fi
  canon="$(cd "${probe}" && pwd -P)" || return 2
  resolved="${canon}${tail}"
  case "${resolved}/" in
    "${CHECKOUT_ROOT}/"*|"${REPO_ROOT}/"*)
      echo "Refusing to run: state path resolves inside checkout (${resolved})." >&2
      return 2
      ;;
  esac
  if [[ ! -O "${canon}" ]]; then
    echo "Refusing to run: state ancestor is not owned by current user (${canon})." >&2
    return 2
  fi
  mode="$(dir_mode_octal "${canon}")" || return 2
  gw="${mode#"${mode%??}"}"
  case "${gw}" in
    *[2367]*)
      echo "Refusing to run: state ancestor is group- or world-writable (${canon}, mode ${mode})." >&2
      return 2
      ;;
  esac
}

TRACKER_ROOT="$(cd .beads && pwd -P)"
TRACKER_HASH="$(sha256_str "${TRACKER_ROOT}")"
STATE_ROOT="${XDG_STATE_HOME:-${HOME}/.local/state}"
validate_state_path "${STATE_ROOT}"
LOCK_BASE="${STATE_ROOT}/artagon-formal-import"
validate_state_path "${LOCK_BASE}"
mkdir -p "${LOCK_BASE}"
validate_state_path "${LOCK_BASE}"
if [[ ! -d "${LOCK_BASE}" || -L "${LOCK_BASE}" || ! -O "${LOCK_BASE}" ]]; then
  echo "Refusing to run: LOCK_BASE must be a real user-owned directory (${LOCK_BASE})." >&2
  exit 2
fi
chmod 0700 "${LOCK_BASE}"
if [[ "$(dir_mode_octal "${LOCK_BASE}")" != "700" ]]; then
  echo "Refusing to run: LOCK_BASE permissions are not 0700 (${LOCK_BASE})." >&2
  exit 2
fi

LOCK_DIR="${LOCK_BASE}/lock-${TRACKER_HASH}"
if [[ -L "${LOCK_DIR}" ]]; then
  echo "Refusing to run: LOCK_DIR is a symlink (${LOCK_DIR})." >&2
  exit 2
fi
if ! mkdir "${LOCK_DIR}" 2>/dev/null; then
  holder="unknown"
  if [[ -f "${LOCK_DIR}/pid" && ! -L "${LOCK_DIR}/pid" ]]; then
    holder="$(cat "${LOCK_DIR}/pid" 2>/dev/null || printf 'unknown')"
  fi
  echo "Another import holds lock ${LOCK_DIR} (recorded pid=${holder}). If a previous run was killed hard, confirm no importer process is active, then remove ${LOCK_DIR} manually before retrying." >&2
  exit 1
fi
chmod 0700 "${LOCK_DIR}"
if [[ ! -d "${LOCK_DIR}" || -L "${LOCK_DIR}" || ! -O "${LOCK_DIR}" || "$(dir_mode_octal "${LOCK_DIR}")" != "700" ]]; then
  echo "Refusing to run: LOCK_DIR ownership or mode check failed (${LOCK_DIR})." >&2
  exit 2
fi
printf '%s\n' "$$" >"${LOCK_DIR}/pid"
cleanup_lock() {
  rm -f "${LOCK_DIR}/pid" "${LOCK_DIR}/live.json" "${LOCK_DIR}/dep.json" \
    "${LOCK_DIR}/pre-status.json" "${LOCK_DIR}/expected-keys.tsv" "${LOCK_DIR}/expected-edges.tsv"
  rmdir "${LOCK_DIR}" 2>/dev/null || true
}
trap cleanup_lock EXIT

LIVE_JSON="${LOCK_DIR}/live.json"
DEP_JSON="${LOCK_DIR}/dep.json"
PRE_STATUS_JSON="${LOCK_DIR}/pre-status.json"
EXPECTED_KEYS_TSV="${LOCK_DIR}/expected-keys.tsv"
EXPECTED_EDGES_TSV="${LOCK_DIR}/expected-edges.tsv"

GRAPH_VERSION="v4"
REF_PREFIX="artagon-formal:${GRAPH_VERSION}:"
GRAPH_LABEL="formal-graph:${GRAPH_VERSION}"
POLICY_LABEL="fpol:${RESTRICTED_POLICY}_${TLAPS_POLICY}_${DAFNY_POLICY}_${CACHE_POLICY}"

# Parallel Bash 3.2 spec arrays (declared BEFORE any tracker write)
SPEC_KEYS=()
SPEC_TYPES=()
SPEC_PARENTS=()
SPEC_PRIS=()
SPEC_REPOS=()
SPEC_TITLES=()
SPEC_OWNED=()
SPEC_GATES=()
SPEC_RISKS=()
EDGE_ISSUES=()
EDGE_PREREQS=()

declare_epic() {
  SPEC_KEYS+=("$1")
  SPEC_TYPES+=("epic")
  SPEC_PARENTS+=("-")
  SPEC_PRIS+=("$2")
  SPEC_REPOS+=("-")
  SPEC_TITLES+=("$3")
  SPEC_OWNED+=("-")
  SPEC_GATES+=("-")
  SPEC_RISKS+=("-")
}

declare_task() {
  local key="$1"
  SPEC_KEYS+=("${key}")
  SPEC_TYPES+=("task")
  SPEC_PARENTS+=("${key%%.*}")
  SPEC_PRIS+=("$2")
  SPEC_REPOS+=("$3")
  SPEC_TITLES+=("$4")
  SPEC_OWNED+=("$5")
  SPEC_GATES+=("$6")
  SPEC_RISKS+=("$7")
}

declare_needs() {
  local issue_key="$1" prereq_key
  shift
  for prereq_key in "$@"
  do
    EDGE_ISSUES+=("${issue_key}")
    EDGE_PREREQS+=("${prereq_key}")
  done
}

A="homebrew-aitools"
F="homebrew-formal"
N="formal-nix"

# --- Phase 1: Declare complete policy-gated graph in memory ---
declare_epic E1 P0 "Foundation, shared telemetry patch, DNS spy, and publish canary"
declare_epic E2 P1 "Native non-JVM TLA+ tier"
declare_epic E3 P1 "JVM, Quint, and proof TLA+ tier"
declare_epic E4 P1 "Dafny (.NET 10) and frozen Z3 4.16.0"
declare_epic E5 P1 "Lean MCP servers and dual-lane Lean / restricted Nix"
declare_epic E6 P1 "OpenAPM 4-harness plugins and read-only auditor subagents"
declare_epic E7 P1 "Serialized homebrew-formal publish trains (per-formula companion PRs)"
declare_epic E8 P2 "Templates, main-only binary cache, E2E matrix, and final sync"

# E1
declare_task E1.1 P0 "${A}" "Land docs/research and ratify topology ADR on clean PR off main" \
  "docs/research/{README,dafny,lean-lake-codeproof,tlaplus-ecosystem,formal-skills-mcp,plan-taps-flakes-skills,beads-epics-proposal,adr-0001-formal-toolchain-topology}.md" \
  "update-tap-docs.sh --check && bats --tap tests/tap_docs.bats (Bash 3.2+5) on clean PR off main" \
  "Currently untracked on feat/headroom-zantos; must branch cleanly from main"
declare_task E1.2 P0 "${A}" "Operator license and policy sign-off" \
  "docs/research/adr-0002-restricted-licenses.md" \
  "Recorded affirmative operator rulings for RESTRICTED_POLICY, TLAPS_POLICY, DAFNY_POLICY, CACHE_POLICY, and Apalache bundled cvc5/z3 redistribution" \
  "Blocks restricted packaging, Apalache bottle/cache publication, TLAPS redistribution, and binary cache"
declare_task E1.3 P0 "${F}" "Bootstrap homebrew-formal CI, signing, provenance, autobump, and Bats with own identity" \
  ".github/workflows/*,scripts/*,scripts/ci/*,sgconfig.yml,rules/**,tests/**" \
  "Zero aitools identity refs; actionlint; zizmor --persona=auditor; ast-grep test; negative cross-tap fixture rejects aitools bundle; Bats Bash 3.2+5 green" \
  "HIGHEST RISK: wrong OIDC SAN or release URL fails only at publish time"
declare_task E1.4 P0 "${F}" "Publish manyan v0.29.2 as 3-platform pipeline canary + companion docs PR" \
  "Formula/manyan.rb,tests/formulae/manyan.bats,README.md,ABOUT.md,docs/packages/README.md,docs/packages/manyan/AGENTS.md" \
  "publish.yml green all 3 tags; verify-provenance.sh --offline --require-cosign --all-tags --json; tap_docs.bats green" \
  "Validates full pipeline before heavier formulae"
declare_task E1.5 P0 "${N}" "Bootstrap formal-nix multi-system flake with upfront inputs and directory auto-discovery" \
  "flake.nix,flake.lock,lib/**,.github/workflows/check.yml,README.md,LICENSE" \
  "nix flake check green on aarch64-darwin, aarch64-linux, x86_64-linux; cross-linked from artagon/artagon-nix" \
  "Declares nixpkgs + optional lean4-nix upfront to avoid flake.lock churn"
declare_task E1.6 P0 "${F}" "Own canonical 3-method telemetry patch + digest + JVM DNS-spy harness" \
  "patches/tlaplus-disable-telemetry.patch,patches/tlaplus-disable-telemetry.patch.sha256,tests/helpers/net-spy/**,tests/net_spy.bats" \
  "Positive control catches DNS on unpatched tla2tools.jar; patched control passes with 0 DNS/HTTP hits" \
  "Single source of truth for E3.1/E3.2/E3.3/E3.5/E3.6/E3.7"
if [[ "${TLAPS_POLICY}" == "mirror" ]]; then
  declare_task E1.7 P2 "${F}" "Add dated 3-platform upstream snapshot mirror for mutable TLAPS assets" \
    ".github/workflows/mirror-upstream.yml,scripts/ci/mirror-upstream.sh,tests/mirror_upstream.bats" \
    "actionlint + zizmor; before/after digest parity verified; immutable mirror release created" \
    "Redistributes bundled provers; requires E1.2 sign-off"
fi

# E2
declare_task E2.1 P1 "${F}" "Author Formula/tla-rs.rb (v0.24.12, tla + tla-mcp)" \
  "Formula/tla-rs.rb,tests/formulae/tla-rs.bats" \
  "brew style/audit/livecheck; tla --validate + tla-mcp stdio + mandatory budget enforcement on all 3 tags" \
  "Pure Rust source build closes upstream missing arm64_linux gap"
declare_task E2.2 P1 "${F}" "Author Formula/tlaplus-tlx.rb (v0.3.1, bin/tlx)" \
  "Formula/tlaplus-tlx.rb,tests/formulae/tlaplus-tlx.bats" \
  "brew style/audit/livecheck; tlx check passes without Java; zero link collision with homebrew/core/tlx" \
  "Cranelift JIT + optional cc backend"
declare_task E2.3 P2 "${F}" "Author Formula/tlauc.rb (v1.1.0)" \
  "Formula/tlauc.rb,tests/formulae/tlauc.bats" \
  "brew style/audit/livecheck; ASCII<->Unicode roundtrip check" \
  "Low risk Rust crate"
declare_task E2.4 P1 "${N}" "Package manyan, tla-rs, tlaplus-tlx, tlauc in formal-nix" \
  "pkgs/{manyan,tla-rs,tlaplus-tlx,tlauc}/**,checks/tla-native.nix" \
  "nix flake check passes DieHard, -lint, -symbolic, tlx check, and tla-mcp budget tests on all 3 systems" \
  "Independent of Homebrew canary"

# E3
declare_task E3.1 P1 "${F}" "Author Formula/tlaplus.rb from immutable CalVer tag with E1.6 3-method patch" \
  "Formula/tlaplus.rb,tests/formulae/tlaplus.bats" \
  "CalVer build without .git (jgit patched); E1.6 DNS-spy 0 hits for TLC & REPL; CommunityModules smoke spec passes" \
  "Ant jgit task requires patching for git-free source tarball"
declare_task E3.2 P1 "${F}" "Author Formula/apalache.rb (v0.63.0) with patched collector, fail-closed server, and solver notice inventory" \
  "Formula/apalache.rb,tests/formulae/apalache.bats" \
  "DNS-spy 0 hits; apalache-mc server exits 2 by default; per-arch cvc5 1.3.4 & z3-turnkey 4.14.1 linkage/notices verified; cosign --digest verified" \
  "Must prove patched ExecutionStatisticsCollector.class ABI matches Apalache lib/apalache.jar"
if [[ "${TLAPS_POLICY}" != "wait" ]]; then
  declare_task E3.3 P2 "${F}" "Author Formula/tlaps.rb (${TLAPS_POLICY}) with pinned patched SANY JAR and SANY path guard" \
    "Formula/tlaps.rb,tests/formulae/tlaps.bats" \
    "Relocated tlapm --strict & tlapm_lsp --stdio pass; spaced-path SANY guarded/fixed; DNS-spy 0 hits; license notices verified" \
    "High relocation & shell-splitting risk in xml.ml/system.ml"
  declare_task E3.4 P2 "${F}" "Author Formula/tlapm-mcp.rb (v0.0.2) and verify live --strict proof integration" \
    "Formula/tlapm-mcp.rb,tests/formulae/tlapm-mcp.bats" \
    "brew style/audit/livecheck; stdio check & prove --strict pass against E3.3 tlapm" \
    "Depends on working relocated tlapm from E3.3"
fi
declare_task E3.5 P1 "${N}" "Package tlaplus and apalache in formal-nix with E1.6 patch, DNS-spy, and independent per-target solver audit" \
  "pkgs/{tlaplus,apalache}/**,checks/tla-jvm.nix" \
  "Affirmative E1.2 clearance; nix flake check passes DNS-spy, tlc, tlasany, apalache-mc typecheck, server exit 2, and per-target cvc5 1.3.4 / z3-turnkey 4.14.1 artifact/linkage/notice audit" \
  "Blocks caching of unverified Nix Apalache solver linkage"
if [[ "${TLAPS_POLICY}" != "wait" ]]; then
  declare_task E3.6 P2 "${N}" "Package tlaps (${TLAPS_POLICY}), tlapm-mcp (v0.0.2), and devshells/tlaplus-proof.nix extending E3.7" \
    "pkgs/{tlaps,tlapm-mcp}/**,devshells/tlaplus-proof.nix,checks/tla-proof.nix" \
    "nix flake check proves sample TLA+ theorem with tlapm --strict & tlapm-mcp, verifies tlaplus-proof extends E3.7 tlaplus shell, and passes DNS-spy on both parsers" \
    "Depends on E3.7 so base shell exists first"
fi
declare_task E3.7 P1 "${N}" "Override nixpkgs quint bundled apalacheDist with hardened E3.5 apalache + devshells/tlaplus.nix + Quint->Apalache IR check" \
  "pkgs/quint/**,devshells/tlaplus.nix,checks/quint-ir.nix" \
  "nix flake check confirms quint routes through hardened launcher, server refusal, offline Quint->Apalache IR exchange, and 0 DNS hits" \
  "Closes unpatched apalacheDist 0.62.4 bypass in nixpkgs quint"

# E4
declare_task E4.1 P1 "${F}" "Author keg-only Formula/z3@4.16.rb frozen at 4.16.0" \
  "Formula/z3@4.16.rb,tests/formulae/z3-4.16.bats" \
  "brew style/audit; livecheck skipped (lockstep with Dafny); z3 --version == 4.16.0 on all 3 tags" \
  "Prevents silent 4.16.x drift breaking Dafny DefaultZ3Version"
declare_task E4.2 P1 "${N}" "Package commit-pinned .NET 10 dafny + Nix z3_4_16 + tiered shells in formal-nix" \
  "pkgs/{z3_4_16,dafny}/**,devshells/{dafny,dafny-full}.nix,checks/dafny.nix" \
  "Complete offline per-target NuGet/dotnet-tools closure; dafny verify + separate audit; conflicting-PATH & missing-pin exit 2 tests; private 0700 runtime dir; server --log-location" \
  "High NuGet/SDK restore closure complexity"
if [[ "${DAFNY_POLICY}" != "wait" ]]; then
  declare_task E4.3 P2 "${F}" "Author Formula/dafny.rb on .NET 10 (${DAFNY_POLICY}) linking frozen z3@4.16" \
    "Formula/dafny.rb,tests/formulae/dafny.bats" \
    "brew style/audit/livecheck; dafny verify + audit + run --target:java; conflicting-PATH & missing-pin exit 2 tests; Bash 3.2/5 argv/-- tests" \
    "Materialized only once upstream tags .NET 10 release (tagged) or operator approves interim-pin"
fi

# E5
declare_task E5.1 P1 "${A}" "Author Formula/lean-lsp-mcp.rb (v0.33.0, unioned remote deny list, loopback exit 2)" \
  "Formula/lean-lsp-mcp.rb" \
  "brew style/audit/livecheck; uv wheel hygiene; empty/partial/malformed LEAN_MCP_DISABLED_TOOLS + non-loopback --host exit 2 verified" \
  "No Pattern-3 resource in v1"
declare_task E5.2 P1 "${A}" "Author Formula/lean-probe.rb (v0.4.0, zero-network warm REPL)" \
  "Formula/lean-probe.rb" \
  "brew style/audit/livecheck; uv wheel hygiene; pre-staged & missing-REPL empty-HOME tests" \
  "No Pattern-3 resource in v1"
declare_task E5.3 P1 "${A}" "Publish Lean MCP train one-by-one with immediate per-formula companion docs & Bats PRs" \
  "README.md,ABOUT.md,docs/packages/README.md,docs/packages/{lean-lsp-mcp,lean-probe}/AGENTS.md,tests/lean_mcp_wrappers.bats" \
  "Each formula publish.yml + verify-provenance.sh --offline --require-cosign --all-tags + tap_docs.bats green before next formula" \
  "Prevents intermediate push-to-main tap_docs.bats breakage"
declare_task E5.4 P1 "${N}" "Package hardened lean-lsp-mcp and lean-probe in formal-nix" \
  "pkgs/{lean-lsp-mcp,lean-probe}/**,checks/lean-mcp.nix" \
  "nix flake check verifies unioned disabled tools, loopback exit 2, and stdio handshakes" \
  "Depends on finalized wrapper contracts in E5.1 & E5.2"
declare_task E5.5 P1 "${N}" "Add interactive lean and hermetic lean-hermetic shells + dependency & leanchecker checks" \
  "devshells/{lean,lean-hermetic}.nix,checks/lean.nix" \
  "nix flake check verifies ELAN_GITHUB_TOKEN_SOURCE=none, writable scratch dep copy buildLakePackage, and lake env leanchecker --fresh" \
  "Defends against nixpkgs#550523 and Lean.githash drift"
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then
  declare_task E5.6 P2 "${N}" "Expose lhl, x86_64-linux proofcert, and code-proof under legacyPackages.*.restricted (${RESTRICTED_POLICY})" \
    "restricted/{lhl,proofcert,code-proof}/**" \
    "Default nix flake check green without unfree opt-in; under allow: lhl + x86_64-linux proofcert ./check.sh pass & non-x86_64 rejected; under stub: zero upstream fetches" \
    "Restricted non-ML-training rider; never pushed to public cache"
fi

# E6
declare_task E6.1 P1 "${A}" "Freeze shared plugin contract (M2b 4-manifests, openai.yaml, install-harnesses.md, passive doctors, negative-control gates)" \
  "docs/formal-plugin-contract.md" \
  "Aligned with tests/plugin_apm_packaging.bats, plugins/artagon-qmd/, and artagon-agent-skill" \
  "Unblocks all 4 plugin branches cleanly"
declare_task E6.2 P1 "${A}" "Author plugins/artagon-dafny + tests/plugin-evals/artagon-dafny on branch" \
  "plugins/artagon-dafny/**,tests/plugin-evals/artagon-dafny/**" \
  "Zero banned paths inside plugins/; claude/agy plugin validate; dafny-audit.sh negative controls pass" \
  "Lands via E6.7"
declare_task E6.3 P1 "${A}" "Author plugins/artagon-lean + tests/plugin-evals/artagon-lean on branch" \
  "plugins/artagon-lean/**,tests/plugin-evals/artagon-lean/**" \
  "Zero banned paths; claude/agy plugin validate; lean-audit.sh catches sorry/@[implemented_by]/extra axioms/statement drift" \
  "Lands via E6.7"
declare_task E6.4 P1 "${A}" "Author plugins/artagon-tlaplus (incl. tla-connect MBT) + evals on branch" \
  "plugins/artagon-tlaplus/**,tests/plugin-evals/artagon-tlaplus/**" \
  "Zero banned paths; claude/agy plugin validate; tla-flip-check.sh mktemp -d + EXIT trap + nonempty Init + named counterexample pass" \
  "Lands via E6.7"
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then
  declare_task E6.5 P2 "${A}" "Author clean-room MIT plugins/artagon-code-proof (passive doctor + auditor) on branch (${RESTRICTED_POLICY})" \
    "plugins/artagon-code-proof/**,tests/plugin-evals/artagon-code-proof/**" \
    "Zero copied Meta files; SPDX MIT across 4 manifests; code-proof-doctor.sh zero writes/builds; claude/agy plugin validate" \
    "Never auto-runs mutating upstream preflight.sh"
fi
declare_task E6.6 P1 "${A}" "Derive plugin counts dynamically in tests/plugin_apm_packaging.bats" \
  "tests/plugin_apm_packaging.bats" \
  "bats --tap tests/plugin_apm_packaging.bats passes on current 12 plugins (Bash 3.2+5)" \
  "Removes hardcoded length == 12 assertions"
declare_task E6.7 P1 "${A}" "Atomically land and register artagon-{dafny,lean,tlaplus} across apm.yml, 3 marketplaces, and docs" \
  "apm.yml,.claude-plugin/marketplace.json,.agents/plugins/marketplace.json,.github/plugin/marketplace.json,tests/plugin_apm_packaging.bats,README.md,ABOUT.md" \
  "apm pack --offline --check-clean; claude/agy plugin validate; update-tap-docs.sh --check; bats plugin_apm_packaging.bats + tap_docs.bats (Bash 3.2+5)" \
  "Single atomic PR avoids unregistered-plugin CI failures"
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then
  declare_task E6.8 P2 "${A}" "Atomically land and register artagon-code-proof across apm.yml, 3 marketplaces, and docs" \
    "apm.yml,.claude-plugin/marketplace.json,.agents/plugins/marketplace.json,.github/plugin/marketplace.json,tests/plugin_apm_packaging.bats,README.md,ABOUT.md" \
    "Same full gate as E6.7 (16 total plugins)" \
    "Follows E6.7 cleanly"
fi

# E7
declare_task E7.1 P1 "${F}" "Publish Train A (tla-rs, tlaplus-tlx, tlauc, z3@4.16) one-by-one with per-formula companion PRs" \
  "README.md,ABOUT.md,docs/packages/README.md,docs/packages/{tla-rs,tlaplus-tlx,tlauc,z3@4.16}/AGENTS.md" \
  "Each formula publish.yml + verify-provenance.sh --offline --require-cosign --all-tags + immediate companion tap_docs.bats green" \
  "Sequential publish respects behind_by == 0 and keeps main docs green after every push"
declare_task E7.2 P1 "${F}" "Publish Train B (tlaplus, apalache) one-by-one with per-formula companion PRs under E1.2 clearance" \
  "README.md,ABOUT.md,docs/packages/README.md,docs/packages/{tlaplus,apalache}/AGENTS.md" \
  "Affirmative E1.2 Apalache solver clearance + per-formula provenance + DNS-spy + tap_docs.bats green" \
  "Sequential publish after Train A"
if [[ "${TLAPS_POLICY}" != "wait" ]]; then
  declare_task E7.3 P2 "${F}" "Publish Train C (tlaps, tlapm-mcp) one-by-one with per-formula companion PRs" \
    "README.md,ABOUT.md,docs/packages/README.md,docs/packages/{tlaps,tlapm-mcp}/AGENTS.md" \
    "Per-formula provenance + relocation + tap_docs.bats green" \
    "Serialized before E7.4 when both enabled"
fi
if [[ "${DAFNY_POLICY}" != "wait" ]]; then
  declare_task E7.4 P2 "${F}" "Publish Train D (dafny .NET 10) with immediate companion PR" \
    "README.md,ABOUT.md,docs/packages/README.md,docs/packages/dafny/AGENTS.md" \
    "Provenance + Z3 pin/missing-pin refusal + tap_docs.bats green" \
    "Serialized after E7.3 when TLAPS_POLICY!=wait; depends on E7.2 when TLAPS_POLICY=wait"
fi

# E8
declare_task E8.1 P2 "${N}" "Add formal-nix templates, lightweight native default shell, and combined formal shell" \
  "templates/**,devshells/{default,formal}.nix,checks/templates.nix" \
  "nix flake check initializes and checks all 4 templates cleanly on all 3 systems" \
  "Zero restricted inputs in default/formal shells"
if [[ "${CACHE_POLICY}" == "enabled" ]]; then
  declare_task E8.2 P2 "${N}" "Enable main-only binary cache publishing excluding restricted closures" \
    ".github/workflows/cache.yml" \
    "actionlint + zizmor; asserts zero legacyPackages.*.restricted store paths pushed; cold-host substitution verified" \
    "Requires E1.2 cache host/token approval"
fi
declare_task E8.3 P2 "${F}" "Run full cross-repo 3-platform E2E matrix across all enabled published trains" \
  ".github/workflows/e2e.yml,tests/e2e/**" \
  "All enabled-train matrix cells green on final published heads; zero skipped cosign checks; zero unexpected DNS or home mutations" \
  "Depends on E7.2 plus all enabled late trains/deliverables before E8.4"
declare_task E8.4 P2 "${A}" "Reconcile aitools maintenance docs and record final/deferred scope" \
  "docs/agent-context.md,TOOLS.md" \
  "update-tap-docs.sh --check && bats tap_docs.bats + plugin_apm_packaging.bats && ast-grep scan" \
  "Runs only after E8.1, E8.3, and all enabled E6.8/E8.2 tasks finish"

# Dependency declarations
declare_needs E1.3 E1.1
declare_needs E1.4 E1.3
declare_needs E1.5 E1.1
declare_needs E1.6 E1.3
if [[ "${TLAPS_POLICY}" == "mirror" ]]; then declare_needs E1.7 E1.2 E1.3; fi

declare_needs E2.1 E1.4
declare_needs E2.2 E1.4
declare_needs E2.3 E1.4
declare_needs E2.4 E1.5

declare_needs E3.1 E1.4 E1.6
declare_needs E3.2 E1.4 E1.6 E3.1
if [[ "${TLAPS_POLICY}" == "mirror" ]]; then
  declare_needs E3.3 E1.2 E1.4 E1.6 E1.7 E3.1
  declare_needs E3.4 E3.3
elif [[ "${TLAPS_POLICY}" == "tagged" ]]; then
  declare_needs E3.3 E1.2 E1.4 E1.6 E3.1
  declare_needs E3.4 E3.3
fi
declare_needs E3.5 E1.2 E1.5 E3.1 E3.2
if [[ "${TLAPS_POLICY}" == "mirror" ]]; then
  declare_needs E3.6 E1.5 E1.7 E3.5 E3.7
elif [[ "${TLAPS_POLICY}" == "tagged" ]]; then
  declare_needs E3.6 E1.5 E3.5 E3.7
fi
declare_needs E3.7 E1.5 E2.4 E3.5

declare_needs E4.1 E1.4
declare_needs E4.2 E1.5
if [[ "${DAFNY_POLICY}" != "wait" ]]; then declare_needs E4.3 E4.1 E4.2; fi

declare_needs E5.1 E1.1
declare_needs E5.2 E1.1
declare_needs E5.3 E5.1 E5.2
declare_needs E5.4 E1.5 E5.1 E5.2
declare_needs E5.5 E1.5 E5.4
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then declare_needs E5.6 E1.2 E1.5; fi

declare_needs E6.1 E1.1
declare_needs E6.2 E6.1
declare_needs E6.3 E5.1 E5.2 E6.1
declare_needs E6.4 E6.1
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then declare_needs E6.5 E1.2 E6.1; fi
declare_needs E6.6 E1.1
declare_needs E6.7 E5.3 E6.2 E6.3 E6.4 E6.6
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then declare_needs E6.8 E6.5 E6.7; fi

declare_needs E7.1 E2.1 E2.2 E2.3 E4.1
declare_needs E7.2 E1.2 E3.1 E3.2 E7.1
if [[ "${TLAPS_POLICY}" != "wait" ]]; then declare_needs E7.3 E3.3 E3.4 E7.2; fi
if [[ "${DAFNY_POLICY}" != "wait" ]]; then
  if [[ "${TLAPS_POLICY}" != "wait" ]]; then
    declare_needs E7.4 E4.3 E7.3
  else
    declare_needs E7.4 E4.3 E7.2
  fi
fi

declare_needs E8.1 E2.4 E3.7 E4.2 E5.5
if [[ "${CACHE_POLICY}" == "enabled" ]]; then declare_needs E8.2 E1.2 E1.5; fi
declare_needs E8.3 E5.3 E6.7 E7.2
if [[ "${TLAPS_POLICY}" != "wait" ]]; then declare_needs E8.3 E3.6 E7.3; fi
if [[ "${RESTRICTED_POLICY}" != "deny" ]]; then
  declare_needs E8.3 E5.6 E6.8
  declare_needs E8.4 E6.8
fi
if [[ "${DAFNY_POLICY}" != "wait" ]]; then declare_needs E8.3 E7.4; fi
if [[ "${CACHE_POLICY}" == "enabled" ]]; then declare_needs E8.4 E8.2; fi
declare_needs E8.4 E6.7 E8.1 E8.3

# Materialize expected graph manifests inside private locked dir
: >"${EXPECTED_KEYS_TSV}"
for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
do
  printf '%s\t%s\t%s\n' "${SPEC_KEYS[${i}]}" "${SPEC_TYPES[${i}]}" "${SPEC_PARENTS[${i}]}" >>"${EXPECTED_KEYS_TSV}"
done

: >"${EXPECTED_EDGES_TSV}"
for (( i = 0; i < ${#EDGE_ISSUES[@]}; i++ ))
do
  printf '%s\t%s\n' "${EDGE_ISSUES[${i}]}" "${EDGE_PREREQS[${i}]}" >>"${EXPECTED_EDGES_TSV}"
done

fetch_live_json() {
  local raw
  if [[ "${BD_FLAVOR}" == "bd" ]]; then
    raw="$("${BD}" list --all --limit 0 --json)" || return 1
  else
    raw="$("${BD}" list -s all --limit 0 --json)" || return 1
  fi
  printf '%s\n' "${raw}" | jq -se '
    if length != 1 then error("expected single JSON payload from list --json") else .[0] end |
    if type == "array" then .
    elif (type == "object" and (.issues | type == "array")) then .issues
    else error("unrecognized list --json payload") end
  ' >"${LIVE_JSON}" || return 1
}

fetch_dep_ids_json() {
  local issue_id="$1" dep_type="$2" raw
  raw="$("${BD}" dep list "${issue_id}" --direction down -t "${dep_type}" --json)" || return 1
  printf '%s\n' "${raw}" | jq -se '
    if length != 1 then error("expected single JSON payload from dep list") else .[0] end |
    if . == null then []
    elif type == "array" then
      map(
        if type != "object" then error("non-object dependency row") else . end |
        (.depends_on_id // .id) |
        if (type == "string" and test("^[A-Za-z0-9][A-Za-z0-9._:-]*$")) then .
        else error("invalid dependency id") end
      ) | unique | sort
    else error("unrecognized dep list --json payload") end
  ' >"${DEP_JSON}" || return 1
}

lookup_live_id() {
  jq -er --arg ref "${REF_PREFIX}$1" '
    map(select((.external_ref // "") == $ref) | .id) |
    if length == 0 then "__ABSENT__"
    elif length == 1 then
      (.[0] | if (type == "string" and test("^[A-Za-z0-9][A-Za-z0-9._:-]*$")) then .
       else error("invalid issue id") end)
    else error("duplicate external_ref") end
  ' "${LIVE_JSON}" || return 1
}

require_live_id() {
  local found
  found="$(lookup_live_id "$1")" || return 1
  if [[ "${found}" == "__ABSENT__" ]]; then
    echo "Missing expected live issue for key $1" >&2
    return 1
  fi
  printf '%s\n' "${found}"
}

live_status_for_id() {
  local raw
  raw="$("${BD}" show "$1" --json)" || return 1
  printf '%s\n' "${raw}" | jq -ser '
    if length != 1 then error("expected single JSON payload from show --json") else .[0] end |
    (if (type == "array" and length == 1) then .[0]
     elif type == "object" then .
     else error("unrecognized show --json payload") end) |
    (.status | if (type == "string" and length > 0) then . else error("missing status") end)
  ' || return 1
}

audit_live_issues() {
  local require_complete="$1"
  jq -se \
    --rawfile keys_tsv "${EXPECTED_KEYS_TSV}" \
    --arg ref_prefix "${REF_PREFIX}" \
    --arg graph_label "${GRAPH_LABEL}" \
    --arg policy_label "${POLICY_LABEL}" \
    --argjson require_complete "${require_complete}" '
    if length != 1 or (.[0] | type) != "array" then error("invalid live snapshot") else .[0] end |
    ($keys_tsv | split("\n") | map(select(length > 0) | split("\t")) |
      map({key: .[0], value: {type: .[1], parent: .[2]}}) | from_entries) as $spec |
    (map(select(
      ((.external_ref // "") | startswith("artagon-formal:")) or
      any((.labels // [])[]; startswith("formal-graph:") or startswith("fpol:"))
    ))) as $all_formal |
    (all($all_formal[];
      ((.external_ref // "") | startswith($ref_prefix)) and
      (((.labels // []) | map(select(startswith("formal-graph:")))) == [$graph_label]) and
      (((.labels // []) | map(select(startswith("fpol:")))) == [$policy_label])
    )) and
    (($all_formal | map(.external_ref) | length) == ($all_formal | map(.external_ref) | unique | length)) and
    (all($all_formal[];
      (.external_ref | ltrimstr($ref_prefix)) as $k |
      ($spec[$k] != null) and
      ((.id | type) == "string" and (.id | test("^[A-Za-z0-9][A-Za-z0-9._:-]*$"))) and
      (.issue_type == $spec[$k].type)
    )) and
    (if $require_complete then ($all_formal | length) == ($spec | length) else true end)
  ' "${LIVE_JSON}" >/dev/null || return 1
}

verify_live_graph() {
  local i j key issue_id parent_id prereq_id expected_ids_json
  fetch_live_json || return 1
  audit_live_issues true || {
    echo "Live verification failed: issue set, refs, types, duplicates, or graph/policy labels do not match expected graph." >&2
    return 1
  }

  VERIFIED_EDGES=0
  for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
  do
    key="${SPEC_KEYS[${i}]}"
    issue_id="$(require_live_id "${key}")" || return 1

    fetch_dep_ids_json "${issue_id}" parent-child || return 1
    if [[ "${SPEC_TYPES[${i}]}" == "epic" ]]; then
      jq -e '. == []' "${DEP_JSON}" >/dev/null || {
        echo "Live verification failed: epic ${key} (${issue_id}) has unexpected parent-child link." >&2
        return 1
      }
    else
      parent_id="$(require_live_id "${SPEC_PARENTS[${i}]}")" || return 1
      jq -e --arg pid "${parent_id}" '. == [$pid]' "${DEP_JSON}" >/dev/null || {
        echo "Live verification failed: parent mismatch for ${key} (${issue_id}, expected parent ${parent_id})." >&2
        return 1
      }
    fi

    expected_ids_json="[]"
    for (( j = 0; j < ${#EDGE_ISSUES[@]}; j++ ))
    do
      if [[ "${EDGE_ISSUES[${j}]}" == "${key}" ]]; then
        prereq_id="$(require_live_id "${EDGE_PREREQS[${j}]}")" || return 1
        expected_ids_json="$(jq -c --arg pid "${prereq_id}" '. + [$pid]' <<<"${expected_ids_json}")" || return 1
        VERIFIED_EDGES=$((VERIFIED_EDGES + 1))
      fi
    done

    fetch_dep_ids_json "${issue_id}" blocks || return 1
    jq -e --argjson exp "${expected_ids_json}" '. == ($exp | unique | sort)' "${DEP_JSON}" >/dev/null || {
      echo "Live verification failed: blocker set mismatch for ${key} (${issue_id})." >&2
      return 1
    }
  done

  if (( VERIFIED_EDGES != ${#EDGE_ISSUES[@]} )); then
    echo "Live verification failed: verified ${VERIFIED_EDGES} edges, expected ${#EDGE_ISSUES[@]}." >&2
    return 1
  fi
}

# --- Phase 2: Pre-flight live tracker audit BEFORE any write ---
fetch_live_json
if ! audit_live_issues false; then
  echo "Pre-flight failed: tracker contains mismatched policy, damaged/missing external_ref on labeled beads, foreign graph version, duplicate external_ref, or extra managed keys. Follow §5.1 Policy Migration Procedure before retrying." >&2
  exit 2
fi

# --- Phase 3a: Live-reconciled epic creation (creates ONLY on proven absence) ---
for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
do
  if [[ "${SPEC_TYPES[${i}]}" != "epic" ]]; then
    continue
  fi
  key="${SPEC_KEYS[${i}]}"
  existing_id="$(lookup_live_id "${key}")"
  if [[ "${existing_id}" == "__ABSENT__" ]]; then
    new_id="$("${BD}" create "[${key}] ${SPEC_TITLES[${i}]}" \
      -t epic -p "${SPEC_PRIS[${i}]}" -s deferred \
      -l "formal,${GRAPH_LABEL},${POLICY_LABEL}" \
      --external-ref "${REF_PREFIX}${key}" --silent)"
    if [[ -z "${new_id}" ]]; then
      echo "Empty id returned by ${BD} create for ${key}" >&2
      exit 1
    fi
  fi
done
fetch_live_json

# --- Phase 3b: Live-reconciled task creation (creates ONLY on proven absence) ---
for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
do
  if [[ "${SPEC_TYPES[${i}]}" != "task" ]]; then
    continue
  fi
  key="${SPEC_KEYS[${i}]}"
  existing_id="$(lookup_live_id "${key}")"
  if [[ "${existing_id}" == "__ABSENT__" ]]; then
    parent_id="$(require_live_id "${SPEC_PARENTS[${i}]}")"
    desc="$(printf 'Repo: %s\nOwned paths: %s\nRisk: %s\nPolicy: RESTRICTED=%s TLAPS=%s DAFNY=%s CACHE=%s' \
      "${SPEC_REPOS[${i}]}" "${SPEC_OWNED[${i}]}" "${SPEC_RISKS[${i}]}" \
      "${RESTRICTED_POLICY}" "${TLAPS_POLICY}" "${DAFNY_POLICY}" "${CACHE_POLICY}")"
    new_id="$("${BD}" create "[${key}] ${SPEC_TITLES[${i}]}" \
      -t task -p "${SPEC_PRIS[${i}]}" -s deferred \
      --parent "${parent_id}" \
      -l "formal,${GRAPH_LABEL},${POLICY_LABEL},${SPEC_REPOS[${i}]}" \
      --external-ref "${REF_PREFIX}${key}" \
      -d "${desc}" --acceptance "${SPEC_GATES[${i}]}" --silent)"
    if [[ -z "${new_id}" ]]; then
      echo "Empty id returned by ${BD} create for ${key}" >&2
      exit 1
    fi
  fi
done
fetch_live_json

# --- Phase 4: Live-reconciled dependency wiring (zero error swallowing) ---
for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
do
  key="${SPEC_KEYS[${i}]}"
  expected_prereqs=()
  for (( j = 0; j < ${#EDGE_ISSUES[@]}; j++ ))
  do
    if [[ "${EDGE_ISSUES[${j}]}" == "${key}" ]]; then
      expected_prereqs+=("${EDGE_PREREQS[${j}]}")
    fi
  done
  if (( ${#expected_prereqs[@]} == 0 )); then
    continue
  fi
  issue_id="$(require_live_id "${key}")"
  fetch_dep_ids_json "${issue_id}" blocks
  for prereq_key in "${expected_prereqs[@]}"
  do
    prereq_id="$(require_live_id "${prereq_key}")"
    present="$(jq -er --arg pid "${prereq_id}" 'if index($pid) != null then "yes" else "no" end' "${DEP_JSON}")"
    if [[ "${present}" == "no" ]]; then
      "${BD}" dep add "${issue_id}" "${prereq_id}" >/dev/null
    fi
  done
done

# --- Phase 5: Mandatory live-tracker verification gate BEFORE release ---
VERIFIED_EDGES=0
verify_live_graph
jq --arg ref_prefix "${REF_PREFIX}" '
  map(select((.external_ref // "") | startswith($ref_prefix)) |
    {key: (.external_ref | ltrimstr($ref_prefix)), value: .status}) | from_entries
' "${LIVE_JSON}" >"${PRE_STATUS_JSON}"

# --- Phase 6: Safe once-only release with per-issue live re-check & post-release re-verification ---
RELEASED_COUNT=0
SKIPPED_COUNT=0
if [[ "${RELEASE_ALL}" == "1" ]]; then
  EXPECTED_POST_JSON="$(cat "${PRE_STATUS_JSON}")"
  for (( i = 0; i < ${#SPEC_KEYS[@]}; i++ ))
  do
    key="${SPEC_KEYS[${i}]}"
    issue_id="$(require_live_id "${key}")" || exit 3
    pre_status="$(jq -er --arg k "${key}" '.[$k]' "${PRE_STATUS_JSON}")" || exit 3
    live_status="$(live_status_for_id "${issue_id}")" || {
      echo "Failed live status read for ${key} (${issue_id}) before release; aborting." >&2
      exit 3
    }
    if [[ "${live_status}" != "${pre_status}" ]]; then
      echo "Concurrent tracker drift detected on ${key} (${issue_id}): Phase 5 saw '${pre_status}', live status is now '${live_status}'; aborting release." >&2
      exit 3
    fi
    if [[ "${live_status}" == "deferred" ]]; then
      "${BD}" update "${issue_id}" -s open >/dev/null || exit 3
      EXPECTED_POST_JSON="$(jq -c --arg k "${key}" '.[$k] = "open"' <<<"${EXPECTED_POST_JSON}")" || exit 3
      RELEASED_COUNT=$((RELEASED_COUNT + 1))
    else
      SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
    fi
  done
  if (( RELEASED_COUNT > 0 )); then
    verify_live_graph || {
      echo "Concurrent tracker drift detected during post-release graph verification." >&2
      exit 3
    }
    jq -e --arg ref_prefix "${REF_PREFIX}" --argjson exp "${EXPECTED_POST_JSON}" '
      (map(select((.external_ref // "") | startswith($ref_prefix)) |
        {key: (.external_ref | ltrimstr($ref_prefix)), value: .status}) | from_entries) == $exp
    ' "${LIVE_JSON}" >/dev/null || {
      echo "Concurrent tracker drift detected: post-release statuses diverged from expected release set." >&2
      exit 3
    }
  fi
  printf 'Verified %d beads and %d live edges (released %d deferred, skipped %d already-active; policy: %s). Verify with: %s ready\n' \
    "${#SPEC_KEYS[@]}" "${VERIFIED_EDGES}" "${RELEASED_COUNT}" "${SKIPPED_COUNT}" "${POLICY_LABEL}" "${BD}"
else
  STATUS_SUMMARY="$(jq -r --arg ref_prefix "${REF_PREFIX}" '
    (map(select((.external_ref // "") | startswith($ref_prefix)) | .status)) as $s |
    "deferred=\($s | map(select(. == "deferred")) | length), open=\($s | map(select(. == "open")) | length), in_progress=\($s | map(select(. == "in_progress")) | length), closed=\($s | map(select(. == "closed")) | length), other=\($s | map(select(. != "deferred" and . != "open" and . != "in_progress" and . != "closed")) | length)"
  ' "${LIVE_JSON}")"
  printf 'Verified %d beads and %d live edges (no release requested; live statuses: %s; policy: %s).\n' \
    "${#SPEC_KEYS[@]}" "${VERIFIED_EDGES}" "${STATUS_SUMMARY}" "${POLICY_LABEL}"
fi
```

### 5.1 Additive Policy Migration Procedure (`wait -> tagged/mirror`, `stub -> allow`, `skip -> enabled`)

When an active tracker already has started or closed work under an earlier policy (for example, moving from `TLAPS_POLICY=wait` to `TLAPS_POLICY=tagged`, or `RESTRICTED_POLICY=stub` to `allow`), do **not** discard the tracker or recreate finished beads. Instead:

1. **Enter an exclusive maintenance window** (no concurrent `bd`/`br` writers) and take a backup snapshot of `.beads/`.
2. **Confirm the transition is strictly additive** (never silently drop tasks that already have active or closed work; if retiring a previously enabled train, explicitly close or cancel its tasks and detach stale blockers first).
3. **Relabel existing managed beads** (`external_ref` starting with `artagon-formal:v4:`) from `fpol:<OLD>` to `fpol:<NEW>` without altering `external_ref`.
4. **Reopen scope-expanded closed beads and detach replaced conditional edges BEFORE running the importer:**
   - **Scope expansion (`Fable R5-01`):** Reopen and update stale policy descriptions on any already-closed bead whose acceptance scope grows under the new policy — specifically **`E5.6` and `E6.5`** when moving `RESTRICTED_POLICY=stub -> allow`, and **`E8.3` and `E8.4`** whenever any new train (`TLAPS`, `DAFNY`, or `CACHE`) is enabled. Never create extra shadow beads carrying managed refs or labels (Phase 2 rejects unmanaged keys).
   - **Conditional edge swap (`Fable R5-02`):** If enabling TLAPS (`wait -> tagged|mirror`) on a tracker where Dafny (`DAFNY_POLICY!=wait`) is already enabled, remove the old `E7.4 -> E7.2` blocker (`dep remove`) first so Phase 4 wires `E7.4 -> E7.3` cleanly without tripping Phase 5's exact blocker-set check.
5. **Stage and verify (`RELEASE_ALL=0`):** Run the §5 importer with the new policy flags and `RELEASE_ALL=0`. It creates ONLY newly enabled tasks in `deferred`, wires all new edges, and passes full Phase 5 verification while preserving all remaining `open`/`in_progress`/`closed` statuses.
6. **Inspect and release (`RELEASE_ALL=1`):** Review the verified graph and live status summary, then re-run with `RELEASE_ALL=1` to release ONLY newly created `deferred` beads.
