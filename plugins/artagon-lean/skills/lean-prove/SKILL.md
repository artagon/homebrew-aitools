---
name: lean-prove
description: "Proves and refactors Lean 4 theorems iteratively using local-first lean-lsp-mcp and lean-probe stdio MCP servers for warm goal inspection, local search, multi-attempt tactics, and proof profiling. Use when authoring or repairing Lean 4 proofs. Do not use for installing Lean or MCP servers (lean-setup), Lake builds (lake-project), or soundness audits (lean-audit)."
license: MIT
compatibility: "Prefers local stdio MCP servers lean-lsp-mcp (artagon/aitools/lean-lsp-mcp) and lean-probe (artagon/aitools/lean-probe) backed by Lean 4 / Lake; falls back to local lake env lean CLI when MCP servers are absent."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Lean 4 Stateful Theorem Proving (`lean-prove`)

Skill marker: `artagon-lean/lean-prove/v1`.

Prove Lean 4 theorems using stateful warm-LSP and warm-REPL feedback instead of
repeated cold `lake build` invocations. Read
[the MCP tools and hardening reference](references/mcp-tools-and-hardening.md)
for full `lean-lsp-mcp` and `lean-probe` capabilities and offline defaults.

## 1. Fast Proving Loop (Stateful MCP First)

1. **Inspect local context and existing lemmas first:**
   - Use local search (`lean_local_search`) and file outlines
     (`lean_file_outline`, `lean_hover_info`) before writing new helper lemmas.
   - Respect Artagon's local-first hardening: remote search tools
     (`lean_leansearch`, `lean_leanfinder`, `lean_hammer_premise`, `lean_loogle`)
     are disabled by default unless the operator explicitly opted in.
2. **Iterate on proof goals in a warm session:**
   - Inspect exact tactic states via `lean_goal` / `lean_term_goal`
     (`lean-lsp-mcp`) or `lean_proof_state` / `lean_tactic` / `lean_close_proof`
     (`lean-probe`).
   - Test candidate tactic sequences rapidly with `lean_multi_attempt`
     (`lean-lsp-mcp`) or `lean_check` / `lean_check_target` (`lean-probe`)
     without editing the file until a tactic closes or advances the goal.
3. **Preserve theorem statements and ban shortcuts:**
   - Never weaken target theorem signatures or hypotheses to make a proof pass.
   - Never finish a proof with `sorry`, `admit`, `axiom`, `native_decide`,
     `@[implemented_by]`, `@[extern]`, `@[csimp]`, or `unsafe`.
   - Use `lean_profile_proof` and `lean_minimal_hypotheses` to trim slow or
     unused steps.
4. **Mandatory independent soundness handoff:**
   - Once diagnostics show zero errors, hand off to `lean-audit` (or the
     read-only `lean-auditor` subagent) to verify `#print axioms`,
     `lake env leanchecker --fresh`, and target statement fidelity.

## 2. Missing-Server Fallback

- If `lean-lsp-mcp` is unavailable, use `lean-probe` (warm REPL via
  `lean-probe check` / MCP) when a local REPL is staged.
- If neither `lean-lsp-mcp` nor `lean-probe` is connected, fall back to local
  CLI checks (`lake env lean path/to/File.lean` or `lake build <Target>`).
- If `lean` and `lake` are also missing, stop immediately, report what is
  unavailable, and route the user to `lean-setup`. Never invent goal states or
  compiler diagnostics.

## Harmless invocation

Example: `lean-prove inspect the open goal at line 42 of Proof.lean without editing the file`.

Query `lean_goal` and `lean_diagnostic_messages` (or `lean_proof_state` /
`lake env lean` fallback), summarize the exact goal hypotheses and target type,
and report `mutations=none`.

## Output contract

Return the exact MCP tools or CLI commands used, current goal or verification
status, any files modified (or `mutations=none`), next `lean-audit` gate
command, and skill marker `artagon-lean/lean-prove/v1`.
