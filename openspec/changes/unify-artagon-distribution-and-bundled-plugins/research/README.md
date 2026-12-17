# Research Index: Unified Artagon Distribution & Bundled Harness Plugins

This directory stores durable, zero-PII architectural evidence backing the OpenSpec change `unify-artagon-distribution-and-bundled-plugins`.

## Documents

1. [`01-current-repo-inventory-and-duplication.md`](01-current-repo-inventory-and-duplication.md) — Verified GitHub repository inventory, duplication audit across `homebrew-aitools`, `homebrew-formal`, `formal-nix`, `artagon-nix`, `artagon-workflows`, and `aitools-skills`, and explicit exclusion of legacy one-off Java taps.
2. [`02-adr-0003-unified-distribution-and-bundled-plugins.md`](02-adr-0003-unified-distribution-and-bundled-plugins.md) — Proposed **ADR-0003** superseding `ADR-0001` (while preserving `ADR-0002` restricted-license invariants) in favor of the 4-repository Variant 1 topology: `artagon/artagon-plugins` (semver 4-harness marketplace), `artagon/homebrew-artagon` (unified Homebrew tap), `artagon/artagon-nix` (unified multi-system Nix flake), and `artagon/artagon-workflows` (shared CI and provenance engine).
3. [`03-beads-execution-plan.md`](03-beads-execution-plan.md) — Phased Beads epic and task DAG (`U1`–`U6`) with dependency edges, acceptance gates, zero-downtime `tap_migrations.json` rollout checkpoints, and legacy repo archival criteria.
