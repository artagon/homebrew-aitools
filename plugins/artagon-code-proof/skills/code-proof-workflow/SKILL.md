---
name: code-proof-workflow
description: "Guides clean-room multi-lane code verification workflows across breeze (LHL), flight (multi-language semantics), and x86_64-linux cert (CompCert Csem) lanes, enforcing LEDGER.md approximation tracking, untouched-source difftest and replay bug confirmation, and restricted-license separation. Use when planning, executing, or reviewing code-proof lanes. Do not use for passive readiness checks (code-proof-setup) or standalone Lean proving (lean-prove)."
license: MIT
compatibility: "Clean-room MIT orchestration guidance; executing upstream restricted lanes requires user-opted packages under artagon/formal-nix legacyPackages.<system>.restricted and Lean 4.35.0."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Clean-Room Code-Proof Multi-Lane Workflow (`code-proof-workflow`)

Skill marker: `artagon-code-proof/code-proof-workflow/v1`.

Select, structure, and audit three-lane formal verification (`breeze`, `flight`,
`cert`) with explicit trust-base disclosure and untouched-source empirical
confirmation. Read [the lanes and trust-base reference](references/lanes-and-trust-base.md)
for full lane comparisons, required artifacts, and restricted-license boundaries.

## 1. Choose the Right Lane

1. **`breeze` (Minutes, any language, offline after Lean install):**
   - Models a focused set of functions in Leanified Hoare Logic (`wp` sequential
     or `sc` sequentially consistent).
   - Every modeling simplification or unmodeled language feature MUST be logged
     in `LEDGER.md`.
   - Any alleged bug MUST be confirmed via native differential testing
     (`difftest/`) and a deterministic reproduction script (`replay.*`) run
     against **untouched** original source code.
2. **`flight` (Days to weeks, multi-language semantics):**
   - Mechanically translates target source (e.g., C, C++, Go, Java, Python,
     Rust, TypeScript, etc.) into tested Lean semantics (`semantics/`),
     extending semantics on demand against the pinned compiler/interpreter.
   - Requires explicit human approval of pinned statements (`STATUS.md`,
     `TRUST.md`) and initial network access for Mathlib/FloatLib Lake deps.
3. **`cert` (Days to weeks, sequential C on `x86_64-linux` ONLY):**
   - Extracts sequential C into CompCert `Csem` (`csyntax2sexp-rs`, `gcc -E`,
     `rustc`) and proves absence of undefined behavior plus functional
     postconditions or client contracts.
   - **Hard platform constraint:** `cert` is supported ONLY on **`x86_64-linux`**.
     Fail closed on macOS or `aarch64-linux` rather than approximating `cert`.
   - Completion gates on `./check.sh` (`lake build`, zero `sorry`, standard
     axioms `{propext, Classical.choice, Quot.sound}`, kernel replay, and
     re-extraction).

## 2. Mandatory Disclosure & Soundness Invariants

- **Explicit lane, scope, and trust-base disclosure:** Every summary MUST name
  the lane (`breeze`, `flight`, `cert`), exact functions/files covered, and
  trust-base exclusions (for `cert`: signed overflow wrapping in `Csem`,
  termination, stack overflow, unmodeled concurrency, and compiler binaries).
- **Zero unconfirmed bug reports:** Never report a bug from model failure alone;
  require passing `difftest/` + `replay.*` against untouched source code.
- **No silent upstream `preflight.sh`:** Never execute upstream `preflight.sh`
  during passive exploration (it runs `lake build` and compiles
  `csyntax2sexp-rs`). Run `code-proof-doctor.sh --json` first and obtain
  explicit user approval before running builds inside an isolated checkout.
- **Restricted-license separation:** Point operators to
  `artagon/formal-nix` `legacyPackages.<system>.restricted` for opt-in
  restricted upstream packages (`facebookresearch/{code-proof,leanified-hoare-logic,proofcert}`);
  never copy restricted files into MIT repositories or public caches.
- **Independent audit handoff:** Delegate final review to the read-only
  `code-proof-auditor` subagent.

## Harmless invocation

Example: `code-proof-workflow review LEDGER.md, difftest/, and replay.* for a breeze verification without modifying files or running preflight.sh`.

Run `code-proof-doctor.sh --json` (read-only), inspect `LEDGER.md`,
`difftest/`, `replay.*`, and Lean axiom cleanliness, and report `mutations=none`.

## Output contract

Return the chosen lane (`breeze`, `flight`, or `cert`), host `x86_64-linux`
eligibility, `LEDGER.md` / `difftest/` / `replay.*` status, explicit trust-base
boundaries, `mutations=none` (if read-only), and skill marker
`artagon-code-proof/code-proof-workflow/v1`.
