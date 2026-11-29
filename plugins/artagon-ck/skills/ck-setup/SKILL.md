---
name: ck-setup
description: "Install or configure ck, build or relocate indexes, manage embedding caches and .ckignore, or register its MCP server. Use ck-troubleshoot for stale indexes, failed downloads, or bad results."
---

# ck setup

Skill marker: `artagon-ck/ck-setup/v1`.

Read [the setup reference](references/setup.md) for the install matrix, index
locations, model provenance commands, and MCP registration. Based on the ck
agent guide (BeaconBay/ck, Apache-2.0; see `NOTICE`).

## Check first

Run the doctor: resolve `scripts/ck-doctor.sh` relative to this
SKILL.md, then `bash DOCTOR [PROJECT_ROOT]`. It reports the `ck` version, the
embedding probe, model cache, index status, and token-free warm-up
lock/debounce/recovery state, and changes
nothing. Exit 69: no `ck`.

## Steps (each needs the user's approval)

1. Install: `brew install artagon/aitools/ck` (macOS arm64 and x86-64, Linux
   with glibc 2.39 or newer). On Intel macOS the upstream binary has no
   embeddings: only `--lex` and `--regex` are useful there.
2. Ignore: an existing `.ckignore` is the user's; never overwrite it. Compare
   it with `ck --print-default-ckignore` and propose additions. Without one,
   print the default, review it, and create `.ckignore` (approval). Add `.ck/`
   to `.gitignore`; never commit `.ck/`.
3. Index: `ck --index .` from the project root. The first semantic index
   downloads the default model (`bge-small`) into
   `${XDG_CACHE_HOME:-~/.cache}/ck/models`. `CK_INDEX_DIR` moves the index out
   of the tree. `ck --switch-model MODEL .` rebuilds with another model.
4. Model provenance: pre-seed the cache on a trusted network, then record and
   later verify its hashes with standard tools (the reference has the exact
   commands); upstream pins no model hash.
5. MCP (optional): register `ck --serve` with the CLI's own command, working
   directory at the project root (reference). This edits the CLI's config.
6. Warm-up (optional): enable `ARTAGON_CK_WARMUP=1` for the approved session.
   The packaged hook refreshes existing indexes only. A nonempty model cache
   cannot prevent downloads of a missing configured model; ck has no offline
   mode. Read the reference before enabling it. A crash-left recovery guard
   needs operator recovery only after all relevant processes are quiescent.

Never index `$HOME` or outside the workspace.

## Harmless invocation

Example: `ck-setup check ck in this repository`.

Run the doctor. Report its JSON and `mutations=none`.

## Output contract

Return the doctor JSON, each step proposed or run with its exact command, and
what still needs approval.
