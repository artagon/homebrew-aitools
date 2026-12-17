# Current Repository Inventory & Duplication Audit (`2026-12-17`)

## 1. Verified Active Scope

An audit of public `artagon/*` distribution repositories on `2026-12-17` shows packaging, agent plugins, Nix toolchains, and tap CI scattered across six active repositories (excluding one-off Java taps):

| Repository | Role Today | Verified Contents (`main`) | Pain Points |
| :--- | :--- | :--- | :--- |
| `artagon/homebrew-aitools` | AI tools tap + OpenAPM marketplace | `79` formulae, `7` macOS casks (`86` tools), `21` OpenAPM 4-harness plugins (`plugins/artagon-*`), 9-domain `docs/catalog/taxonomy.json` + 86 per-package cards + `scripts/assemble-readme.sh`, SLSA v1 + Sigstore `cosign` v3 pipeline | Hosts formal plugins (`artagon-dafny`, `artagon-lean`, `artagon-tlaplus`, `artagon-code-proof`) while their compilers live in `homebrew-formal`; bottle tags (`<formula>-<version>`) prevent clean repo-wide semver plugin tags; Pattern 3 `resource "artagon-plugins"` pins lag behind `HEAD`. |
| `artagon/homebrew-formal` | Formal verification Homebrew tap | `15` formulae (`apalache`, `dafny`, `manyan`, `tla-rs`, `tlaplus`, `tlaplus-tlx`, `tlapm-mcp`, `tlaps`, `tlauc`, `tree-sitter-{dafny,lean,quint,tlaplus,tlaplus-cfg}`, `z3@4.16`), 3-platform E2E matrix | Duplicates `scripts/{autobump,update-readme-bottles,update-tap-docs,verify-provenance}.sh`, `scripts/ci/*`, `rules/`, and 5 CI workflows (`tests`, `publish`, `sign-bottles`, `attest`, `autobump`). Lacks bundled `pkgshare/plugins/` staging and `assemble-readme.sh` cards. |
| `artagon/formal-nix` | Formal verification Nix flake | Multi-system root `flake.nix` (`aarch64-darwin`, `aarch64-linux`, `x86_64-linux`), auto-discovery (`lib/discover.nix`, `pkgs/`, `devshells/`, `checks/`, `templates/`, `restricted/`), Cachix `main`-only restricted-exclusion gate | Separate Nix entry point from `artagon/artagon-nix`; does not yet passively stage `artagon-*` plugins or setup docs into `$out/share/artagon/plugins/`. |
| `artagon/artagon-nix` | General Artagon Nix templates | Legacy git-submodule `templates/{java,c,cpp,rust}/`, `scripts/`, `docs/`; no root `flake.nix` | Uses git-submodule symlink workflow instead of native `nix flake init -t github:artagon/artagon-nix#<template>` outputs. |
| `artagon/artagon-workflows` | Shared CI/CD templates | Reusable workflow templates and linting configs | Not yet hosting the shared Homebrew tap CI/provenance engine or shared OpenAPM plugin validation workflow. |
| `artagon/aitools-skills` | Offline Homebrew skill registrar CLI | Rust CLI scanning `opt/*/INSTALL_RECEIPT.json` for `artagon/aitools` formulae | Hardcoded around `artagon/aitools` only; does not yet discover plugins bundled under `artagon/artagon` or Nix `$ARTAGON_PLUGINS_DIR` / `$NIX_PROFILES/share/artagon/plugins/`. |

## 2. Explicitly Out-of-Scope Repositories

The following one-off Java early-access taps are intentionally excluded from consolidation and remain untouched:

- `artagon/homebrew-jdkvalhalla` (`jdkvalhalla@26.rb`, `jdkvalhalla@27.rb`)
- `artagon/homebrew-jdk26ea` (`jdk26ea.rb`)
- `artagon/homebrew-jextract` (`jextract.rb`)

## 3. Concrete Duplication & Friction Findings

1. **Duplicated tap automation (~3,500+ LOC copied):** `homebrew-aitools` and `homebrew-formal` each carry independent copies of `scripts/autobump.sh`, `scripts/update-readme-bottles.sh`, `scripts/update-tap-docs.sh`, `scripts/verify-provenance.sh`, `scripts/ci/*`, `rules/*`, and `.github/workflows/{tests,publish,sign-bottles,attest,autobump}.yml`. Bug fixes (for example `%40`/`%2B` release asset decoding in `homebrew-formal#19` or card-driven catalog assembly in `homebrew-aitools#252`) require manual cross-repo porting.
2. **Broken package-to-plugin symmetry:** Formal compilers live in `homebrew-formal`, formal Nix packages live in `formal-nix`, and formal harness plugins live in `homebrew-aitools`. Installing a Homebrew formula or Nix package does not bundle its matching 4-harness plugin offline, and downstream `apm.yml` manifests must pin raw 40-character commit SHAs rather than semantic version ranges (`#^1.0.0`).
3. **No zero-prerequisite bootstrap path:** Users without Nix (or without Homebrew) have no neutral, zero-dependency plugin (`artagon-nix` / `artagon-homebrew`) that diagnoses the host and walks them through opt-in installation, configuration, and verification before running tool-specific setup skills.
4. **Why `ADR-0001`'s split constraint is now obsolete:** `ADR-0001` split `homebrew-formal` out of `homebrew-aitools` to avoid slow AI-tool CI builds and oversized downloads. Since then, `scripts/ci/plan-ci.sh` shards builds strictly by changed formula, GitHub Releases distribute per-formula bottles independently, and `docs/catalog/taxonomy.json` + `docs/packages/<name>/{card,cask-card}.md` + `scripts/assemble-readme.sh` scale cleanly across AI and Formal domains in one tap.
