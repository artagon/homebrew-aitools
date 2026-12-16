---
name: tla-model
description: "Authors and refines TLA+ and PlusCal specifications (Init, Next, TypeOK, safety invariants, fairness/liveness properties, and .cfg configs) gated by SANY, manyan -lint, and Apalache typechecking. Use when modeling distributed systems or state machines in TLA+. Do not use for installing toolchains (tla-setup), running flip tests or MCP checks (tla-check), or TLAPS proofs (tla-proof)."
license: MIT
compatibility: "Uses local TLA+ syntax/type checkers (tlasany, manyan -lint, apalache-mc typecheck, tlauc) when installed; authoring guidance works offline."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# TLA+ & PlusCal Specification Modeling (`tla-model`)

Skill marker: `artagon-tlaplus/tla-model/v1`.

Design clean, non-vacuous TLA+ and PlusCal specifications with explicit type
invariants, well-scoped `.cfg` model parameters, and early syntax/type gates.

## 1. Specification Modeling Discipline

1. **Always define `TypeOK` alongside domain invariants:** Explicitly specify
   every variable's domain so typos or out-of-range transitions fail immediately.
2. **Guarantee non-empty `Init`:** Never leave `Init` unsatisfiable
   (e.g., `x \in {}` or contradictory conjuncts) — empty `Init` passes TLC with
   `0` states and hides every safety bug!
3. **Avoid tautological invariants:** Express meaningful safety invariants over
   reachable state transitions, and plan a deliberate mutation ("flip test")
   that MUST break each invariant during `tla-check`.
4. **Separate safety from liveness:** Verify `Init /\ [][Next]_vars` safety
   invariants before adding weak/strong fairness (`WF_vars`, `SF_vars`) and
   temporal liveness properties.
5. **Use `.cfg` symmetry & constraints carefully:** Document `CONSTANTS`,
   `SYMMETRY`, and `CONSTRAINT` choices; remember `tlx` provides Lean 4-certified
   symmetry reductions while `SYMMETRY` can invalidate liveness properties in TLC.

## 2. Mandatory Syntax & Type Gates Before Checking

Run syntax, lint, and type checks before model checking:

```bash
# Classic SANY syntax + semantic + level check:
tlasany Spec.tla

# Fast native lint (no JVM):
manyan -lint Spec.tla

# Apalache Snowcat typecheck (when using Apalache type annotations):
apalache-mc typecheck Spec.tla

# Optional ASCII <-> Unicode conversion:
tlauc Spec.tla
```

For PlusCal algorithms embedded in comments, translate with `pcal.trans` before
running SANY and model checking.

## 3. Handoff to `tla-check` and `tla-proof`

- Hand finite-state exploration, budgeted `tla-mcp` checks, `tla-connect`
  model-based testing, and mandatory flip-testing to `tla-check` (and
  independent verification to `tla-auditor`).
- Escalate unbounded / parameterized inductive safety proofs to `tla-proof`.

## Harmless invocation

Example: `tla-model check syntax and type invariants of Protocol.tla without editing files`.

Run `tlasany Protocol.tla` (or `manyan -lint Protocol.tla` / `apalache-mc typecheck Protocol.tla`),
review `Init`, `Next`, `TypeOK`, and `.cfg` invariants, and report
`mutations=none`.

## Output contract

Return the syntax/lint/typecheck commands executed and exit codes, review of
`Init` non-emptiness and `TypeOK`/invariant strength, any edits proposed or
applied, and skill marker `artagon-tlaplus/tla-model/v1`.
