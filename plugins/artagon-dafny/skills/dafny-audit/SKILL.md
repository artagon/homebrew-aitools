---
name: dafny-audit
description: "Runs deterministic Dafny soundness and anti-cheat audits using dafny-audit.sh, executing separate dafny verify and dafny audit commands, frozen specification-header SHA-256 checks, and static checks for verify-false, assume, axiom, decreases-star, and bodyless declarations. Use before trusting or merging any Dafny proof. Do not use for installing Dafny (dafny-setup) or interactive proof authoring (dafny-verify)."
license: MIT
compatibility: "Requires local dafny CLI on PATH (or --dafny-bin) plus standard POSIX utilities (awk, shasum/sha256sum); scripts/dafny-audit.sh is strictly read-only (mutations=none)."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Dafny Deterministic Soundness & Anti-Cheat Audit (`dafny-audit`)

Skill marker: `artagon-dafny/dafny-audit/v1`.

Audit Dafny proofs with deterministic anti-cheat checks so vacuous proofs,
trust assumptions, and silent specification weakening cannot pass undetected.

## 1. Why `dafny verify` and `dafny audit` Must Run Separately

In upstream `dafny-lang/dafny` (`AuditCommand.cs`), `dafny audit` intentionally
disables SMT verification (`Dafny program verifier did not attempt verification`)
and exits `0` even when reporting non-zero assumption findings
(`Dafny auditor completed with N findings`). A complete soundness gate MUST run:

1. Static/structural anti-cheat checks (comment- and string-stripped scan for
   `{:verify false}`, `assume`, `{:axiom}`, `{:extern}`, `decreases *`, and
   bodyless `method`/`lemma`/`function`/`predicate` declarations).
2. Frozen specification-header SHA-256 diff against an approved reference spec.
3. `dafny verify` (must exit `0` with `0 errors`).
4. Separate `dafny audit` (must exit `0` AND report `0 findings`).

## 2. Run the Bundled Deterministic Gate

Run [`scripts/dafny-audit.sh`](scripts/dafny-audit.sh) (resolved relative to
this `SKILL.md`):

```bash
# Audit a proof file alone:
scripts/dafny-audit.sh --file path/to/Proof.dfy --json

# Audit with a frozen reference specification header:
scripts/dafny-audit.sh --file path/to/Proof.dfy --frozen-spec path/to/SpecHeader.dfy --json

# Or pin the exact leading N lines by SHA-256 digest:
scripts/dafny-audit.sh --file path/to/Proof.dfy --spec-lines 12 --spec-sha256 "<64-hex>" --json
```

Pass `--solver-path /path/to/z3-4.16.0` when overriding a rolling `PATH` Z3.
`dafny-audit.sh` exits `0` ONLY when every enabled gate passes and emits
`"mutations": "none"`.

## 3. Role Separation (`dafny-auditor`)

Never let the authoring agent self-certify critical proofs. Delegate independent
read-only review to the `dafny-auditor` subagent, which enforces `mutations=none`
and inspects both `dafny-audit.sh` output and semantic non-vacuity
(`requires`/`ensures` satisfiability and `dafny find-dead-code`).

## 4. Missing-Tool Fallback

If `dafny` is missing from `PATH`, `dafny-audit.sh` exits `69` without modifying
files. Report the missing binary and route the user to `dafny-setup`. Never
fabricate verifier or auditor output.

## Harmless invocation

Example: `dafny-audit check Proof.dfy against SpecHeader.dfy without modifying any files`.

Run `scripts/dafny-audit.sh --file path/to/Proof.dfy --frozen-spec path/to/SpecHeader.dfy --json`,
report the static scan findings, spec-header SHA-256 match status, separate
`dafny verify` and `dafny audit` results, overall `PASS`/`FAIL`, and
`mutations=none`.

## Output contract

Return exact `dafny-audit.sh` JSON or summary fields (static findings,
`spec_header` SHA-256 status, `verify` exit code and summary, `audit` exit code
and finding count, overall verdict), `mutations=none`, and skill marker
`artagon-dafny/dafny-audit/v1`.
