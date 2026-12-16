# Code-Proof Lanes, Required Evidence, and Restricted-License Boundaries

## 1. Three-Lane Comparison

| Lane | Time Scale | Platforms | Primary Artifacts | Mandatory Soundness Gate |
| :--- | :--- | :--- | :--- | :--- |
| **`breeze`** | Minutes | macOS / Linux (`arm64`, `x86_64`) | LHL Lean model (`wp`/`sc`), `LEDGER.md`, `difftest/`, `replay.*` | Zero `sorry`/extra axioms + untouched-source `difftest/` & `replay.*` for every alleged bug |
| **`flight`** | Days–weeks | macOS / Linux (`arm64`, `x86_64`) | `semantics/`, `STATUS.md`, `TRUST.md`, `LEDGER.md`, statement pins | Compiler-tested semantics + human-approved pinned target statements + zero `sorry` |
| **`cert`** | Days–weeks | **`x86_64-linux` ONLY** | Extracted C (`Csem`), Lean proof, `./check.sh` | `./check.sh` (`lake build`, zero `sorry`, standard axioms, kernel replay, re-extraction) |

## 2. Explicit Trust-Base Disclosure (`cert` & General)

Every verification report MUST state what is **out of scope**:
- For `cert` (`Csem`): signed overflow wrapping semantics, program termination,
  stack overflow, unmodeled concurrency/signals, and host compiler binaries.
- For `breeze` / `flight`: every simplification recorded in `LEDGER.md` and
  `TRUST.md`.

## 3. Clean-Room & Restricted-License Separation

- `plugins/artagon-code-proof/` is authored 100% clean-room under SPDX **`MIT`**
  with zero copied files from `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}`.
- Upstream repositories carry an Apache-2.0 license with a custom non-ML-training
  rider and live strictly under **`artagon/formal-nix` `legacyPackages.<system>.restricted`**
  (excluded from default `packages.<system>`, excluded from default
  `nix flake check`, and never pushed to public binary caches).
