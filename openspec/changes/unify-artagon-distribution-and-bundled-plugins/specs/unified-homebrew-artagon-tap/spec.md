# Spec Delta: `unified-homebrew-artagon-tap`

## ADDED Requirements

### Requirement: Consolidated Umbrella Tap (`artagon/homebrew-artagon`) with Card-Driven Catalog
`artagon/homebrew-artagon` MUST consolidate all `homebrew-aitools` (`79` formulae + `7` casks) and `homebrew-formal` (`15` formulae) packages into one tap while leaving one-off Java taps untouched. Every package MUST have a per-package card (`card.md` or `cask-card.md`) mapped to `docs/catalog/taxonomy.json` and verified by `scripts/assemble-readme.sh --check` under `/bin/bash` 3.2 and Bash 5+.

#### Scenario: Card-assembled catalog and formula-only `publish.yml` compatibility hold simultaneously
- **WHEN** a `Formula/*.rb`-only PR is processed by `tests.yml` and `publish.yml` (`brew pr-pull`), versus a docs/cards/cask PR touching `docs/*`, `README.md`, `ABOUT.md`, or `Casks/*`
- **THEN** `scripts/ci/plan-ci.sh` MUST shard bottle builds strictly by changed formula (preventing AI-CLI PRs from building heavy `.NET 10`/JDK/formal formulae) and skip `run_tap_docs_check` on `Formula/*.rb`-only PRs so `publish.yml` updates only `TAP_BADGES`, `TAP_INVENTORY`, `BOTTLE_PROVENANCE_TABLE`, and `ABOUT_INVENTORY` without deadlocking
- **AND** on docs/cask/script PRs and `push` to `main`, `run_tap_docs_check` MUST enforce 1:1 card parity, zero symlinks, and up-to-date `assemble-readme.sh --check` and `update-tap-docs.sh --check`

### Requirement: Passive Bundling of Semver-Pinned `artagon/artagon-plugins` into Homebrew `pkgshare`
Every formula in `artagon/homebrew-artagon` paired with a harness plugin MUST pin an immutable `artagon/artagon-plugins` semver release tarball (`url "https://github.com/artagon/artagon-plugins/archive/refs/tags/vX.Y.Z.tar.gz"` + literal 64-hex `sha256`), passively stage `pkgshare/plugins/artagon-<domain>/` and `pkgshare/apm/<formula>/` without symlinks, and print opt-in activation and `*-doctor.sh` instructions in `caveats` using fully qualified `artagon/artagon/<name>` names.

#### Scenario: Installing a formula bundles its plugin offline with zero live dotfile mutation
- **WHEN** a user runs `HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/artagon/<formula>`
- **THEN** Homebrew installs the verified bottle and passively stages the pinned `artagon-plugins@vX.Y.Z` plugin under `$(brew --prefix artagon/artagon/<formula>)/share/<formula>/plugins/artagon-<domain>/` plus `share/doc/<formula>/AGENTS.md`
- **AND** the install MUST NOT create or edit `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, `~/.hammerspoon`, `~/.homebrew/trust.json`, or `~/.sigstore`, while blocking upstream in-place self-updaters with `exit 2` and binding local services to `127.0.0.1`

### Requirement: Ref-Bound OIDC Provenance & Zero-Downtime `tap_migrations.json` Cutover
`artagon/homebrew-artagon` MUST sign all bottles exclusively via `.github/workflows/sign-bottles.yml@refs/heads/main` bound to `artagon/homebrew-artagon` (SLSA v1 + signed `bottle-lineage/v1` + keyless Sigstore `cosign` v3 + SPDX 2.3 + CycloneDX 1.6 SBOMs). Before retiring `artagon/homebrew-aitools` and `artagon/homebrew-formal`, both legacy taps MUST ship `tap_migrations.json` mapping every migrated formula and cask to `artagon/artagon` and preserve existing GitHub Releases read-only.

#### Scenario: Provenance verifier enforces tap identity and legacy taps redirect upgrades seamlessly
- **WHEN** `scripts/verify-provenance.sh --offline --require-cosign --all-tags` verifies a bottle from `artagon/homebrew-artagon` versus a cross-tap bundle from `artagon/homebrew-aitools` or `artagon/homebrew-formal`
- **THEN** valid `artagon/homebrew-artagon` bundles MUST exit `0` and cross-tap bundles MUST fail closed with a non-zero exit code
- **AND** users running `brew install` or `brew upgrade` against `artagon/aitools/<name>` or `artagon/formal/<name>` during the 60–90 day transition window MUST be transparently redirected via `tap_migrations.json` to `artagon/artagon/<name>` without breaking existing historic release attestations
