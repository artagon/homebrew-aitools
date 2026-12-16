---
name: tla-check
description: "Model-checks TLA+ specifications with budgeted tla-mcp stdio tools, native checkers (manyan, tlx, tla), JVM oracles (TLC, Apalache), tla-connect model-based testing, bundled structural ast-grep anti-cheat rules for TLA+, .cfg, and Quint with explicit --custom-languages allow, and mandatory invariant flip-testing via tla-flip-check.sh. Use when checking invariants, running structural pre-flight audits, debugging counterexamples, or running flip tests. Do not use for installing tools (tla-setup), initial spec drafting (tla-model), or TLAPS proofs (tla-proof)."
license: MIT
compatibility: "Prefers local zero-network stdio MCP server tla-mcp (artagon/formal/tla-rs) plus local checkers (manyan, tlx, tlc, apalache-mc); optional structural pre-flight scan requires ast-grep 0.51.3+ and tree-sitter-{tlaplus,tlaplus-cfg,quint}; scripts/tla-flip-check.sh runs read-only in an isolated mktemp -d sandbox."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# TLA+ Model Checking, Flip-Testing & MBT (`tla-check`)

Skill marker: `artagon-tlaplus/tla-check/v1`.

Explore TLA+ state spaces with budgeted local MCP calls and native/JVM
checkers, cross-check high-assurance specs differentially, validate invariant
strength via mutation flip-testing, and connect specs to real implementations
via `tla-connect` (see [the `tla-connect` MBT reference](references/tla-connect-mbt.md)).

## 1. Fast Budgeted Iteration (`tla-mcp` & Native Checkers)

1. **Validate syntax & enumerate invariants first:**
   - Call `tla-mcp` `validate_spec` and `list_invariants` (or local `tlasany` /
     `manyan -lint`).
2. **Always enforce explicit search budgets:**
   - `tla-mcp` `check_spec` requires explicit `max_states`, `max_depth`, and
     `max_seconds` (zero implicit unbounded defaults).
   - Start with small state bounds to catch shallow counterexamples fast, then
     scale up with native `manyan` or `tlx` (5x–40x faster than JVM TLC).
   - Inspect concrete counterexamples with `replay_scenario` (`tla-mcp`) or
     `-difftrace` / `-dumpTrace json` (`tlc` / `manyan`).
3. **Differential cross-check for high-assurance specs:**
   - Cross-check critical protocols across at least two engines (e.g.,
     `manyan`/`tlx` + JVM `tlc` or `apalache-mc check --smt-solver=z3|cvc5`)
     because individual model checkers can exhibit engine-specific bugs.
   - Never start `apalache-mc server` without understanding its wildcard bind
     guard (`exit 2` unless `APALACHE_ALLOW_WILDCARD_BIND=1`).

## 2. Mandatory Invariant Flip-Test (`scripts/tla-flip-check.sh`)

A passing model check proves nothing if `Init` is empty (`0` initial states) or
if the invariant is a tautology. Always run [`scripts/tla-flip-check.sh`](scripts/tla-flip-check.sh)
(resolved relative to this `SKILL.md`) against an intentional bug mutant:

```bash
scripts/tla-flip-check.sh \
  --spec path/to/Spec.tla \
  --cfg path/to/Spec.cfg \
  --mutant path/to/SpecMutant.tla \
  --invariant SafetyInv \
  --json
```

`tla-flip-check.sh` runs strictly inside an isolated `mktemp -d` cleaned up by
an `EXIT` trap (`"mutations": "none"` on the repository) and enforces:
1. Baseline parses cleanly, passes (`exit 0`), and generates `>= 1` distinct
   initial state (`Init` non-empty).
2. Mutant parses cleanly (syntax/parse errors are REJECTED, never miscounted as
   invariant violations).
3. Mutant fails with an explicit named violation of `--invariant` AND a
   concrete counterexample trace.

## 3. Structural Pre-Flight Audit (`assets/ast-grep-rules/`)

Before running expensive model checks, scan `.tla`, `.cfg`, and `.qnt`/`.quint`
files structurally using the bundled rule pack under `assets/ast-grep-rules/`
(with positive/negative test cases under `assets/ast-grep-tests/`):

- **TLA+ (`tlaplus`, `expandoChar: "_"`):** `tlaplus-no-assume`,
  `tlaplus-no-axiom`, `tlaplus-no-trivial-invariant` (`Inv == TRUE`, `[]TRUE`,
  `<>TRUE`), and `tlaplus-no-proof-omitted` (`PROOF OMITTED`).
- **TLC config (`tlapluscfg`, symbol `tree_sitter_tlaplus_cfg`):**
  `tlapluscfg-no-check-deadlock-false` (`CHECK_DEADLOCK FALSE`).
- **Quint (`quint`, `expandoChar: "_"`):** `quint-no-assume` and
  `quint-no-trivial-invariant` (`val inv = true`, `always(true)`).

Always pass explicit per-invocation `--custom-languages allow` (NEVER auto-trust
custom grammars or write global trust state). Note that `tlapluscfg` uses an
alphanumeric language key (`languageSymbol: tree_sitter_tlaplus_cfg`) and TLA+
metavariables must include an ASCII letter (`$_X` / `$$$_X`):

```bash
# Combine formal-ast-grep-config customLanguages with ruleDirs in a temp sgconfig.yml, then scan:
ast-grep scan \
  --config path/to/combined-sgconfig.yml \
  --custom-languages allow \
  path/to/specs/

# Verify the bundled rule test suite:
ast-grep test \
  --config path/to/combined-sgconfig.yml \
  --custom-languages allow
```

## 4. Role Separation (`tla-auditor`) & Missing-Server Fallback

- Delegate independent verification to the read-only `tla-auditor` subagent
  (allowlisted solely to `validate_spec`, `list_invariants`, `check_spec`,
  `replay_scenario`, and read-only CLI checks).
- If `tla-mcp` is unavailable, fall back to local CLI checkers (`manyan`, `tlx`,
  `tla`, `tlc`, `apalache-mc`). If no TLA+ checker is installed, stop
  immediately and route the user to `tla-setup`. Never invent state counts or
  traces.

## Harmless invocation

Example: `tla-check validate Counter.tla, run a budgeted check, and execute tla-flip-check.sh without modifying workspace files`.

Call `validate_spec` + `check_spec` (or local `tlc`/`manyan`) and
`scripts/tla-flip-check.sh --json`, report initial-state count, distinct states,
and named mutant counterexample, and report `mutations=none`.

## Output contract

Return the checker/MCP tool used, explicit budgets, initial-state and distinct
state counts, `tla-flip-check.sh` verdict, `mutations=none` (if read-only), and
skill marker `artagon-tlaplus/tla-check/v1`.
