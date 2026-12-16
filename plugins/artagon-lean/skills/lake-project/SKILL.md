---
name: lake-project
description: "Configures, builds, sandboxes, and debugs Lean 4 Lake projects (lakefile.toml, lake-manifest.json, lean-toolchain), Mathlib artifact caches, OS sandboxing, lean4#15880 cache integrity, and dual-lane Nix builds. Use when managing Lake dependencies, builds, or Nix integration. Do not use for tactic proving (lean-prove), installing elan/MCPs (lean-setup), or soundness audits (lean-audit)."
license: MIT
compatibility: "Requires local lake and lean binaries on PATH (via elan-init or artagon/formal-nix); optional Nix flake support for hermetic builds."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Lean 4 Lake Project & Cache Engineering (`lake-project`)

Skill marker: `artagon-lean/lake-project/v1`.

Manage Lean 4 Lake projects (`lakefile.toml`, `lakefile.lean`,
`lake-manifest.json` v1.3.0, and `lean-toolchain`), OS sandboxing, Mathlib
caches, and reproducible Nix workflows. Read
[the Lake CLI and Nix reference](references/lake-cli-and-nix.md) for full
subcommand flags, cache environment variables, and known 2026 gotchas.

## 1. Core Project Layout & Commands

- **`lean-toolchain`:** Pins the exact Lean release (e.g.
  `leanprover/lean4:v4.37.0` or `v4.35.0`). Never mix mismatched toolchain pins
  with prebuilt Mathlib `.ltar` caches.
- **`lakefile.toml` vs `lakefile.lean`:** Prefer declarative `lakefile.toml`
  unless custom facets or scripts require `lakefile.lean`. `lake translate-config`
  is lossy for comments and imperative code.
- **Core verification commands:**
  - `lake build` — build default targets
  - `lake test` / `lake lint` / `lake shake` — tests, linters, and unused imports
  - `lake env leanchecker --fresh <Module>` — fresh kernel replay (bundled in
    Lean 4 `v4.28.0+`; replaces archived `leanprover/lean4checker`)
  - `lake check` / `lake comparator` / `lake collect-axioms` — sandboxed replay,
    challenge-vs-solution verification, and axiom collection

## 2. Sandboxing & Cache Integrity (`lean4#15880`)

1. **OS build sandboxing:** Run untrusted builds or checks with
   `--sandbox` or `LAKE_SANDBOX=1` (`bwrap` on Linux, `sandbox-exec` Seatbelt on
   macOS: read-only filesystem outside `.lake` + cache and zero network).
2. **Guard against `lean4#15880` mid-build cache poisoning:** Modifying a `.lean`
   source file while `lake build` is running can cache the new `.olean` under
   the old hash. Never edit `.lean` files mid-build; before any release or
   soundness audit, run a clean build (`lake clean && lake build`) and verify
   with `lake env leanchecker --fresh`.
3. **Mathlib caches:** Use `lake exe cache get` (supports `--lake-cache` /
   `MATHLIB_USE_LAKE_CACHE`) only with upstream binary toolchains that preserve
   `Lean.githash` (`artagon/formal-nix#lean` interactive lane).
4. **Hermetic Nix lane:** Use `artagon/formal-nix#lean-hermetic`
   (`pkgs.leanPackages.buildLakePackage` with writable scratch dependency copies
   to guard against `nixpkgs#550523`).

## 3. Missing-Tool Fallback

If `lake` is missing from `PATH`, stop immediately, report `lake` unavailable,
and route the user to `lean-setup`.

## Harmless invocation

Example: `lake-project inspect lean-toolchain, lakefile.toml, and lake-manifest.json without running lake update or modifying files`.

Read `lean-toolchain`, `lakefile.toml`/`lakefile.lean`, and `lake-manifest.json`,
run read-only `lake --version` and `lake check-build`, summarize toolchain and
dependency pins, and report `mutations=none`.

## Output contract

Return observed toolchain/manifest pins, exact `lake` commands executed or
proposed, sandbox/cache integrity notes, and skill marker
`artagon-lean/lake-project/v1`.
