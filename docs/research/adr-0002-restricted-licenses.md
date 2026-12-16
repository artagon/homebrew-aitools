# ADR-0002: Operator License, Mirroring, Pinning, and Binary Cache Policy Sign-Off

- **Status:** Ratified (`2026-12-16`)
- **Bead:** `E1.2`
- **Owner:** Artagon Tap & Flake Maintainers
- **Related:** [`plan-taps-flakes-skills.md`](plan-taps-flakes-skills.md), [`beads-epics-proposal.md`](beads-epics-proposal.md), [`adr-0001-formal-toolchain-topology.md`](adr-0001-formal-toolchain-topology.md)

## Recorded Operator Policy Decisions (`2026-12-16`)

| Policy Switch | Approved Value | Binding Scope & Guardrails |
| :--- | :--- | :--- |
| **`RESTRICTED_POLICY`** | **`allow`** | Full `facebookresearch/*` (`leanified-hoare-logic`, `x86_64-linux` `proofcert`, `code-proof`, `code-proof-shell`) exposed **strictly under `artagon/formal-nix` `legacyPackages.<system>.restricted`** with `meta.license.free = false`, explicit opt-in `allowUnfreePredicate` / `--impure`, preserved `LICENSE`/`NOTICE`/`LICENSES/`, **never** in default `packages.<system>`, **never** in default `nix flake check`, and **never** pushed to any public binary cache. `artagon/homebrew-aitools/plugins/artagon-code-proof/` remains strictly clean-room **MIT** with zero copied Meta files and passive `code-proof-doctor.sh` (never auto-running mutating upstream `preflight.sh`). |
| **`TLAPS_POLICY`** | **`mirror`** | Authorize dated 3-platform upstream snapshot mirror (`E1.7`) for rolling `tlapm` `1.6.0-pre` assets with before/after SHA-256 digest parity checks, `livecheck { skip ... }` until immutable `v1.6.0` tags ship, pinned patched `E1.6`/`E3.1` SANY JAR, `xml.ml`/`system.ml` unquoted SANY path guard (`A-16`), and full notice/license inventory covering Z3, Isabelle2025, Poly/ML, Zenon, LS4, and `translate/` (`LGPL-2.1-or-later WITH OCaml-LGPL-linking-exception`) before publishing `E3.3`/`E3.6`/`E7.3`. |
| **`DAFNY_POLICY`** | **`interim-pin`** | Authorize shipping Homebrew `Formula/dafny.rb` (`E4.3`/`E7.4`) on `.NET 10` pinned to a verified immutable upstream commit tarball (`livecheck { skip "Pinned to .NET 10 commit until upstream tags first .NET 10 release" }`), linked strictly to keg-only frozen `z3@4.16` (`4.16.0`) at `libexec/z3/bin/z3-4.16.0` with fail-closed `exit 2` missing-pin refusal unless `--solver-path` is explicitly passed. Transition `livecheck` back to GitHub release tags once upstream tags its first `.NET 10` release. |
| **`CACHE_POLICY`** | **`enabled` (Cachix)** | Authorize `main`-only CI pushing of **unrestricted** `artagon/formal-nix` `packages.<system>` closures to **Cachix** (`E8.2`), with an explicit CI gate asserting zero `legacyPackages.*.restricted` store paths are pushed. |
| **Apalache bundled solvers (`A-17`)** | **Approved subject to per-target audit** | Authorize redistributing Apalache `v0.63.0` bottles (`E7.2`) and Nix closures (`E3.5`/`E8.2`) containing bundled `cvc5 1.3.4` and `z3-turnkey 4.14.1` **only after** both `E3.2` (Homebrew) and `E3.5` (Nix, independently across `aarch64-darwin`, `aarch64-linux`, `x86_64-linux`) complete per-target artifact, native linkage (`otool`/`ldd`), and license notice verification confirming zero unattributed GPL/non-compliant linkage. |

## Beads Tracker Encoding

- **Tracker:** `br` (`beads_rust`) initialized at `artagon/homebrew-aitools/.beads` (locally excluded via `.git/info/exclude` so tracker state never pollutes `Formula/*.rb`-only PRs).
- **Materialized policy label:** `fpol:allow_mirror_interim-pin_enabled` (**8 Epics, 43 Tasks, 95 Blocker Edges, 10 Waves**).
- Any future policy adjustment MUST follow [`beads-epics-proposal.md`](beads-epics-proposal.md) §5.1 (Additive Policy Migration Procedure).
