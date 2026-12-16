---
name: tla-proof
description: "Authors and verifies unbounded deductive TLA+ proofs with TLAPS (tlapm --strict --summary) and local tlapm-mcp stdio MCP tools (check, prove). Use when proving inductive invariants or temporal properties for infinite-state specs. Do not use for installing tools (tla-setup), finite-state checking (tla-check), or initial spec modeling (tla-model)."
license: MIT
compatibility: "Prefers local zero-network stdio MCP server tlapm-mcp (artagon/formal/tlapm-mcp) backed by TLAPS tlapm >=1.6.0-pre (artagon/formal/tlaps); falls back to local tlapm CLI."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# TLA+ Unbounded Deductive Proofs with TLAPS (`tla-proof`)

Skill marker: `artagon-tlaplus/tla-proof/v1`.

Prove unbounded inductive invariants and temporal properties in TLA+ using
TLAPS (`tlapm`) and its local zero-network `tlapm-mcp` stdio MCP server.

## 1. Deductive Proof Workflow (`tlapm-mcp` & `tlapm`)

1. **Pre-check finite instances first:** Confirm the inductive invariant passes
   bounded checking and flip-testing (`tla-check`) before spending proof effort.
2. **Use `tlapm-mcp` strict tools:**
   - `check`: runs `tlapm --summary` to summarize obligation counts and status.
   - `prove`: runs `tlapm --strict` on a targeted line or range and
     distinguishes `NO_OBLIGATIONS`, `PROOF_INCOMPLETE`, and `PROOF_FAILED` so
     omitted or vacuous obligations fail loudly.
3. **Structured hierarchical proofs:**
   - Decompose inductive proofs into `TypeOK /\ IndInv` with `SUFFICES`,
     `CASE`, `HAVE`, `TAKE`, and `USE DEF ...` steps.
   - Select appropriate bundled backends (`Z3`, `Isabelle2025`/Poly/ML, `Zenon`,
     `LS4` for propositional temporal logic `PTL`, or optional `--solver cvc5`).
4. **Hard soundness rules:**
   - Reject any proof containing `OMITTED` / `PROOF OMITTED`, unproved
     obligations, or `AXIOM` stubs added to bypass obligations.
   - Always pass `--strict` on final verification (`tlapm --strict --summary Spec.tla`).
   - Keep `--parser TLAPM` (default) instead of `--parser SANY` until TLAPS's
     SANY shell-splitting path bug (`xml.ml`/`system.ml`) is patched for paths
     containing spaces or shell metacharacters.

## 2. Missing-Server Fallback

- If `tlapm-mcp` is unavailable, run local `tlapm --strict --summary Spec.tla`
  directly.
- If `tlapm` is also missing, stop immediately, state that TLAPS is
  unavailable, and route the user to `tla-setup`. Never invent obligation
  counts or proof status.

## Harmless invocation

Example: `tla-proof summarize proof obligations for InductiveSpec.tla using tlapm --strict --summary without modifying files`.

Run `tlapm-mcp` `check` (or `tlapm --strict --summary InductiveSpec.tla`),
report proved/failed/omitted obligation counts, and report `mutations=none`.

## Output contract

Return the exact `tlapm-mcp` tool or `tlapm` CLI command executed, obligation
summary (`proved`, `failed`, `omitted`, `NO_OBLIGATIONS`/`PROOF_INCOMPLETE`),
`mutations=none` (when read-only), and skill marker `artagon-tlaplus/tla-proof/v1`.
