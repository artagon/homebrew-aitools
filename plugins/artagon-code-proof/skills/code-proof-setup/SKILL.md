---
name: code-proof-setup
description: "Runs passive clean-room MIT environment and checkout metadata diagnostics via code-proof-doctor.sh without invoking upstream mutating preflight.sh, verifies x86_64-linux cert lane eligibility, and explains artagon/formal-nix restricted package boundaries. Use when checking code-proof readiness or restricted opt-in setup. Do not use for running verification lanes (code-proof-workflow) or general Lean setup (lean-setup)."
license: MIT
compatibility: "Passive scripts/code-proof-doctor.sh requires only macOS/Linux Bash 3.2+ and writes zero files; optional restricted upstream toolchains require explicit opt-in via artagon/formal-nix legacyPackages.<system>.restricted."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Clean-Room Code-Proof Readiness & Restricted Boundary Setup (`code-proof-setup`)

Skill marker: `artagon-code-proof/code-proof-setup/v1`.

Inspect local prerequisites and optional user-installed checkout metadata
read-only before authorizing any restricted toolchain opt-in or build. Read
[the five-surface harness install and restricted-boundary guide](references/install-harnesses.md)
for Claude Code, OpenAI Codex, Antigravity (`agy`), GitHub Copilot CLI, and
Copilot cloud agent configuration and limits.

## 1. Passive Read-Only Preflight First (`scripts/code-proof-doctor.sh`)

Run the standalone clean-room MIT diagnostic script
([`scripts/code-proof-doctor.sh`](scripts/code-proof-doctor.sh), resolved
relative to this `SKILL.md`):

```bash
# Host prerequisite & platform eligibility check:
scripts/code-proof-doctor.sh --json

# Optional read-only metadata check on an existing user checkout:
scripts/code-proof-doctor.sh --checkout path/to/code-proof --json
```

**Critical safety rule:** `code-proof-doctor.sh` reads only tool availability,
platform architecture, and checkout filenames (`"mutations": "none"`,
`"invoked_upstream_preflight": false`). Upstream `code-proof`'s own
`preflight.sh` executes `lake build` in `breeze/lean` and compiles
`csyntax2sexp-rs` in `cert`; **NEVER** invoke upstream `preflight.sh` during
passive discovery or without explicit user approval inside an isolated writable
checkout.

On OpenAI Codex, `code-proof-setup` is explicit-only (`$code-proof-setup`) via
`agents/openai.yaml`.

## 2. Restricted-License Opt-In Boundary (`artagon/formal-nix`)

Upstream `facebookresearch/{code-proof,leanified-hoare-logic,proofcert}` carry
an Apache-2.0 license with a custom non-ML-training/evaluation rider:

- `plugins/artagon-code-proof/` is strictly clean-room **MIT** and ships ZERO
  copied Meta source files, prompts, or scripts.
- Restricted upstream packages are exposed **exclusively** under
  `artagon/formal-nix` `legacyPackages.<system>.restricted` (`lhl`,
  `x86_64-linux` `proofcert`, `code-proof`, `code-proof-shell`) with
  `meta.license.free = false`, excluded from default `nix flake check` and
  never pushed to public binary caches.
- Entering the restricted shell requires explicit operator acceptance of the
  upstream license terms (e.g., `NIXPKGS_ALLOW_UNFREE=1` / explicit
  `allowUnfreePredicate` with `--impure`).

## 3. Platform & Prerequisite Constraints

| Lane | Platform | Core Prerequisites |
| :--- | :--- | :--- |
| `breeze` | macOS / Linux (`arm64`, `x86_64`) | `bash`, `python3 >= 3.11`, `git`, `jq`, `elan` / Lean `v4.35.0` (offline after Lean install) |
| `flight` | macOS / Linux (`arm64`, `x86_64`) | Above + target language compiler/runtime (e.g. `clang`, `go`, `node`, `rustc`) + initial network fetch for Mathlib/FloatLib |
| `cert` | **Linux `x86_64` ONLY** | Above + `gcc` (`gcc -E`) + `rustc` (`csyntax2sexp-rs`) + `proofcert` |

Always export `ELAN_GITHUB_TOKEN_SOURCE=none` in isolated environments.

## Harmless invocation

Example: `code-proof-setup check whether this host can run breeze, flight, and cert lanes without running preflight.sh or modifying files`.

Run `scripts/code-proof-doctor.sh --json`, report platform `cert` eligibility,
missing prerequisites, and the `artagon/formal-nix` restricted opt-in boundary,
and report `mutations=none`.

## Output contract

Return `code-proof-doctor.sh --json` output, `x86_64-linux` `cert` eligibility,
restricted-license boundary summary, approval-gated next steps, and skill
marker `artagon-code-proof/code-proof-setup/v1`.
