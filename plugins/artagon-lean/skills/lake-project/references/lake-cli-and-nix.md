# Lake CLI, Sandboxing, Cache Env Vars, and Nix Dual-Lane Reference

## 1. Lake Subcommands

| Category | Commands |
| :--- | :--- |
| Project & deps | `lake new`, `lake init`, `lake translate-config`, `lake update`, `lake resolve-deps`, `lake self-check` |
| Build & profile | `lake build`, `lake query`, `lake check-build`, `lake exe`, `lake lean`, `lake env`, `lake clean`, `lake samply` |
| Soundness & QA | `lake test`, `lake lint`, `lake shake`, `lake check`, `lake comparator`, `lake collect-axioms` |
| Cache & LSP | `lake cache get\|put\|add\|stage\|clean`, `lake pack\|unpack`, `lake serve`, `lake setup-file` |

## 2. Critical Flags & Environment Variables

| Flag / Variable | Purpose |
| :--- | :--- |
| `--sandbox` / `LAKE_SANDBOX=1` | OS sandbox (`bwrap` on Linux, `sandbox-exec` on macOS), zero network |
| `--packages=<file>` | Override `lake-manifest.json` paths (used by Nix `buildLakePackage`) |
| `--no-cache` / `LAKE_NO_CACHE=1` | Disable artifact cache lookup/writes |
| `--rehash` / `--reconfigure` | Force recomputation of build hashes or Lake config |
| `ELAN_GITHUB_TOKEN_SOURCE=none` | Prevent `elan v4.5+` from calling `gh auth token` |
| `LAKE_CACHE_DIR` | Override local Lake artifact cache directory |
| `MATHLIB_USE_LAKE_CACHE=1` | Route `lake exe cache get` through Lake's native artifact cache |

## 3. Dual-Lane Nix Strategy (`artagon/formal-nix`)

- **Lane A (`#lean` interactive):** `pkgs.elan` (`ELAN_GITHUB_TOKEN_SOURCE=none`)
  preserving `Lean.githash` so `lake exe cache get` restores Mathlib in seconds.
- **Lane B (`#lean-hermetic` CI):** `pkgs.leanPackages.buildLakePackage` with
  writable scratch copies for dependency trees (avoiding `nixpkgs#550523`
  read-only store write errors) plus `lake env leanchecker --fresh`.
- **Mid-build cache race (`lean4#15880`):** Never edit `.lean` files while
  `lake build` is in flight; run clean builds before signing or auditing.
