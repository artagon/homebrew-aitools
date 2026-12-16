---
name: dafny-verify
description: "Authors, verifies, stabilizes, and compiles Dafny specifications and proofs using dfyconfig.toml, Boogie/Z3 flags, assertion isolation, complexity measurement, and target backends. Use when writing or debugging Dafny specs, loop invariants, lemmas, or verified builds. Do not use for installing Dafny (dafny-setup) or independent anti-cheat soundness audits (dafny-audit)."
license: MIT
compatibility: "Requires local dafny CLI with pinned Z3 solver (artagon/formal/dafny or formal-nix#dafny); optional backend toolchains (dotnet, jdk, node, go, python3, rustc) for dafny build."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-16"
---

# Dafny Specification, Proof & Build Workflow (`dafny-verify`)

Skill marker: `artagon-dafny/dafny-verify/v1`.

Write, resolve, verify, stabilize, and compile Dafny specifications and proofs
while preserving frozen specification contracts. Read
[the Dafny CLI and backends reference](references/dafny-cli-and-backends.md) for
`dfyconfig.toml` options, solver flags, exit codes, and target backend maturity.

## 1. Specification Discipline & Non-Vacuity

1. **Freeze specification headers first:** Keep `requires`, `ensures`,
   `modifies`, `reads`, and pure specification `function` / `predicate`
   signatures unchanged during proof authoring (annotation-only edits inside
   method/lemma bodies).
2. **Test satisfiability before proving:** Confirm preconditions are not
   contradictory (e.g., an executable witness or non-vacuity lemma) and run
   `dafny find-dead-code` to expose unreachable branches.
3. **Never bypass the verifier:** Never insert `{:verify false}`, `assume`,
   `{:axiom}`, `decreases *`, or bodyless `lemma`/`method` stubs to silence
   failures.

## 2. Iterative Verification Loop

1. **Fast parse & type gate (zero SMT cost):**
   ```bash
   dafny resolve --find-project path/to/File.dfy
   ```
2. **Scoped verification with bounded time/resource budgets:**
   ```bash
   dafny verify --verification-time-limit 30 --cores 4 --filter-symbol MyMethod path/to/File.dfy
   ```
3. **Pinpoint failing assertions:** Re-run failing methods with
   `--isolate-assertions` and `--resource-limit <N>` to separate individual VC
   failures and identify Z3 quantifier blowups.
4. **Check proof brittleness:** Run `dafny measure-complexity --mutations 5 path/to/File.dfy`
   on critical lemmas to detect random-seed sensitivity before landing.
5. **Independent audit gate:** After `dafny verify` reports `0 errors`, always
   hand off to `dafny-audit` (or the read-only `dafny-auditor` subagent) to run
   separate `dafny verify` + `dafny audit` plus frozen spec-header checks.

## 3. Project Configuration (`dfyconfig.toml`) & Builds

- Prefer `dfyconfig.toml` (`includes`, `excludes`, `[options]` with
  `enforce-determinism = true`) over legacy `/compile:` switches (which are
  incompatible with `dfyconfig.toml`).
- Multi-target compilation: `dafny build -t cs|java|js|go|py|rs|cpp -o out path/to/Main.dfy`.
- Always pass explicit `--solver-path` if the host has rolling `z3 5.x` on `PATH`
  without a bundled `z3-4.16.0`.

## 4. Missing-Tool Fallback

If `dafny` is missing from `PATH`, stop immediately, report that `dafny` is not
installed, and route the user to `dafny-setup`. Never fabricate verification
results or verifier output.

## Harmless invocation

Example: `dafny-verify resolve and check a single method in Foo.dfy without modifying source files`.

Run `dafny resolve path/to/Foo.dfy` and `dafny verify --filter-symbol MyMethod path/to/Foo.dfy`,
report exact exit code and verified/error counts, and report `mutations=none`.

## Output contract

Return the exact `dafny` commands executed, exit codes (`0` success, `2`
parse/resolve, `3` compile, `4` verification), verified/error counts, any
specification-preservation notes, and skill marker `artagon-dafny/dafny-verify/v1`.
