---
name: lean-audit
description: "Runs deterministic Lean 4 soundness and anti-cheat audits using lean-audit.sh, checking strict #print axioms allowlists (propext, Classical.choice, Quot.sound), lake env leanchecker --fresh, lake comparator statement fidelity, stale .olean guards, bundled structural ast-grep anti-cheat rules with explicit --custom-languages allow, and static scans for sorry, admit, axiom, implemented_by, extern, csimp, unsafe, and native_decide. Use before trusting or merging Lean proofs. Do not use for installing Lean (lean-setup) or interactive proving (lean-prove)."
license: MIT
compatibility: "Requires local lean (and lake for project/leanchecker/comparator gates) on PATH plus POSIX awk; optional --structural scan requires ast-grep 0.51.3+, jq, and tree-sitter-lean grammar; scripts/lean-audit.sh is strictly read-only (mutations=none)."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Lean 4 Deterministic Soundness & Anti-Cheat Audit (`lean-audit`)

Skill marker: `artagon-lean/lean-audit/v1`.

Audit Lean 4 proofs deterministically so hidden axioms, compiler-trust hooks,
stale `.olean` artifacts (`lean4#15880`), and target-statement drift cannot
slip past review.

## 1. Mandatory Soundness Gates (`scripts/lean-audit.sh`)

Run [`scripts/lean-audit.sh`](scripts/lean-audit.sh) (resolved relative to this
`SKILL.md`):

```bash
# Audit a standalone proof file + theorem axiom allowlist + frozen challenge spec:
scripts/lean-audit.sh \
  --file path/to/Proof.lean \
  --theorem my_target_theorem \
  --challenge-file path/to/Challenge.lean \
  --json

# Audit inside a Lake project with fresh kernel replay + comparator + stale-.olean guard:
scripts/lean-audit.sh \
  --file MyProj/Proof.lean \
  --project-dir path/to/project \
  --module MyProj.Proof \
  --theorem MyProj.my_target_theorem \
  --challenge-file Challenge.lean \
  --use-comparator \
  --json
# Audit with bundled structural ast-grep rules (explicit --custom-languages allow):
scripts/lean-audit.sh \
  --file path/to/Proof.lean \
  --structural \
  --json

# Or pass an explicit formal-ast-grep-config sgconfig.yml path:
scripts/lean-audit.sh \
  --file path/to/Proof.lean \
  --ast-grep-config "$(formal-ast-grep-config --path)" \
  --json
```

`lean-audit.sh` enforces six read-only gates (`"mutations": "none"`):

1. **Static anti-cheat scan (comment/string-stripped):** Rejects `sorry`,
   `sorryAx`, `admit`, `axiom`, `@[implemented_by]`, `@[extern]`, `@[csimp]`,
   `unsafe`, and `native_decide`.
2. **Optional structural `ast-grep` scan (`--structural` / `--ast-grep-config`):**
   Runs the bundled `assets/ast-grep-rules/` pack via `tree-sitter-lean` with
   explicit `--custom-languages allow` (fail-closed if unavailable).
3. **Strict `#print axioms` allowlist:** Runs an isolated probe inside
   `mktemp -d` (cleaned up via `EXIT` trap) and accepts ONLY axioms in
   `{propext, Classical.choice, Quot.sound}` (or zero axioms). Rejects
   `sorryAx`, `Lean.ofReduceBool`, `Lean.trustCompiler`, and custom axioms.
4. **Target-statement fidelity & `lake comparator`:** Verifies every required
   `theorem`/`lemma`/`def` signature from `--challenge-file` matches `--file`
   verbatim (modulo comments/whitespace), and optionally runs `lake comparator`.
5. **Stale `.olean` guard (`lean4#15880`):** Fails closed if a Lake project's
   `.olean` artifact is missing or older than the `.lean` source (pass
   `--clean-sandbox-build` to run `lake clean && lake build` inside an isolated
   `mktemp -d` copy without mutating the repository).
6. **Fresh kernel replay:** Runs `lake env leanchecker --fresh` in the Lake
   project so all transitive `.olean` declarations are re-verified from scratch.

## 2. Structural `ast-grep` Rule Pack (`assets/ast-grep-rules/`)

This skill bundles eight Tree-sitter structural anti-cheat rules under
`assets/ast-grep-rules/` (`lean-no-sorry`, `lean-no-admit`, `lean-no-axiom`,
`lean-no-implemented-by`, `lean-no-extern`, `lean-no-csimp`, `lean-no-unsafe`,
and `lean-no-native-decide`) with positive/negative test cases under
`assets/ast-grep-tests/`. Parsing the Lean 4 CST via `tree-sitter-lean`
(`expandoChar: "_"`) ignores line comments (`--`), nested block comments
(`/- ... -/`), and string literals.

Always pass explicit per-invocation `--custom-languages allow` (NEVER auto-trust
custom grammars or write global trust state):

```bash
# Run a standalone structural scan against Lean source files:
ast-grep scan \
  --config path/to/combined-sgconfig.yml \
  --custom-languages allow \
  path/to/Proof.lean

# Run the bundled rule test suite (with ruleDirs + testConfigs + customLanguages):
ast-grep test \
  --config path/to/combined-sgconfig.yml \
  --custom-languages allow
```

`lean-audit.sh --structural` (or `--ast-grep-config PATH` /
`FORMAL_AST_GREP_CONFIG`) renders an ephemeral `sgconfig.yml` inside `mktemp -d`
(cleaned up via `EXIT` trap), passes `--custom-languages allow`, and fails
closed (`exit 69`) if `ast-grep`, `jq`, or `tree-sitter-lean` is unavailable.

## 3. Role Separation (`lean-auditor`)

Delegate independent final verification to the read-only `lean-auditor`
subagent rather than self-grading edited proofs.

## 4. Missing-Tool Fallback

If `lean` (or `lake` when `--project-dir` / `--use-comparator` is requested) is
missing from `PATH`, `lean-audit.sh` exits `69` with zero writes. Route the
user to `lean-setup` and never fabricate axiom or kernel-checker output.

## Harmless invocation

Example: `lean-audit check Proof.lean theorem add_comm_nat against Challenge.lean without modifying files`.

Run `scripts/lean-audit.sh --file Proof.lean --theorem add_comm_nat --challenge-file Challenge.lean --json`,
report every gate outcome and detected axiom set, and report `mutations=none`.

## Output contract

Return exact `lean-audit.sh` results (static scan, `#print axioms` list,
statement/comparator check, stale `.olean` status, `leanchecker --fresh` exit
code, overall `PASS`/`FAIL`), `mutations=none`, and skill marker
`artagon-lean/lean-audit/v1`.
