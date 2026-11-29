---
name: ck-troubleshoot
description: "Diagnose ck failures, stale or missing indexes, flat or incorrect search scores, model downloads, and platform limitations. Use ck-setup for first-time installation or indexing."
---

# ck troubleshoot

Skill marker: `artagon-ck/ck-troubleshoot/v1`.

Read [the troubleshooting reference](references/troubleshoot.md) for the
checks behind each row. Diagnose before you change anything; every fix that
deletes or rebuilds needs approval.

## First reads

1. The doctor (`../ck-setup/scripts/ck-doctor.sh` relative to this SKILL.md) on the
   project root.
2. `ck --status-json .` from the root: `index_exists`, `total_chunks`,
   `embedded_chunks`.

## Symptoms

| Symptom | Cause | Fix |
| --- | --- | --- |
| `--sem`/`--hybrid` results look random, scores flat | binary without embeddings (Intel macOS, doctor `embeddings: no`): zero vectors | use `--lex`/`--regex`; label semantic results `UNAVAILABLE` |
| "no index" / `index_exists: false` | not indexed, or `CK_INDEX_DIR` points elsewhere | check `CK_INDEX_DIR`; `ck --index .` (approval) |
| recent edits missing | stale chunks | a semantic search refreshes; else `ck --index .` |
| `embedded_chunks` far below `total_chunks` | indexing interrupted | `ck --index .` again |
| model download fails or hangs | offline or proxy | pre-seed the cache on a trusted network (ck-setup) |
| model hashes differ from the record | cache changed | stop; re-seed from a trusted network; do not search |
| index very large | `.ckignore` misses build output (add lines; never replace the file) | add patterns, `ck --clean . && ck --index .` (approval) |
| ck will not start on Linux | glibc older than 2.39 | upgrade the host, or `cargo install --locked ck-search --version 0.8.1` (approval) |
| errors after `--switch-model` | partial rebuild | `ck --clean . && ck --index .` (approval) |

## Rules

- Never delete `.ck/` or the model cache without approval.
- After a fix, rerun the command that showed the symptom.

## Harmless invocation

Example: `ck-troubleshoot why do my ck results look random`.

Run the doctor and `ck --status-json .`; map to one row. Report
`mutations=none`.

## Output contract

Return the reads with their output, the matched row, the fix proposed or
applied with approval, and the re-check result.
