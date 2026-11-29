---
name: qmd-troubleshoot
description: "Diagnoses and resolves qmd v2.9.0+ runtime, Metal GPU, macOS TCC LaunchAgent, SQLite vec0, MCP HTTP 403, and metadata/vector failures. Use when qmd crashes, hangs, rejects requests, or returns unexpected hits. Do not use for routine note searches (qmd-search) or initial installation (qmd-setup)."
license: MIT
compatibility: "Requires qmd CLI and host diagnostic tools for live triage; initial checks are strictly read-only and never delete indexes or caches without approval."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-25"
---

# `qmd` Troubleshooting (`qmd-troubleshoot`)

Skill marker: `artagon-qmd/qmd-troubleshoot/v1`.

Diagnose `qmd` v2.9.0+ failures systematically from read-only checks before changing state. Read [the troubleshooting reference](references/troubleshoot.md) for exact diagnostic commands, stuck-process recovery steps, and `qmd doctor` output interpretation.

## 1. Read-Only First Reads

Start with the read-only `qmd-doctor.sh` script shipped in the sibling `qmd-setup` skill (when the full plugin is installed) or run the individual read-only commands directly before proposing any mutation:

```bash
# If the sibling qmd-setup skill is installed alongside qmd-troubleshoot:
../qmd-setup/scripts/qmd-doctor.sh --json

# Standalone manual equivalent:
command -v qmd && qmd --version
env -u CI qmd doctor
env -u CI qmd status
lsof -nP -iTCP:8181 -sTCP:LISTEN
curl -sf http://127.0.0.1:8181/health
launchctl print "gui/$(id -u)/com.artagon.qmd-mcp" "gui/$(id -u)/com.artagon.qmd-refresh"
```

Also inspect `~/.local/state/qmd/{mcp,refresh}.{out,err}.log` and check whether `CI` or `QMD_METAL_KEEP_RESIDENCY` is set in the active environment.

## 2. Symptom Matrix

| Symptom | Root Cause | Fix (Ask Before Mutating) |
| --- | --- | --- |
| `UntrustedTapError` on `brew install artagon/aitools/qmd` | Homebrew tap trust policy requires explicit formula/tap trust | Verify tap provenance, run `brew trust --formula artagon/aitools/qmd`, then `HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/qmd` |
| `LLM operations are disabled in CI` | Ambient `CI` env var set in shell, IDE, or LaunchAgent (`!!process.env.CI`) | Run `env -u CI qmd ...` and ensure `CI` is unset in LaunchAgent plists and shell wrappers |
| macOS `launchd` refresh hangs indefinitely; orphaned `node .../qmd update` ignores `SIGTERM` | TCC-protected folder (`~/Documents`, `~/Desktop`, `~/Downloads`) is in `~/.config/qmd/index.yml`, and `qmd update` scans all collections unconditionally | Stop `com.artagon.qmd-refresh` + terminate hung child PID (approval), remove TCC paths from unattended `index.yml` (or grant TCC access / update interactively), then re-test with `launchctl kickstart` |
| `libggml-metal` SIGABRT 134 (`GGML_ASSERT([rsets->data count] == 0)`) on exit/restart | `GGML_METAL_NO_RESIDENCY=1` missing or `QMD_METAL_KEEP_RESIDENCY=1` set, or `dist/cli/qmd.js` invoked directly | Unset `QMD_METAL_KEEP_RESIDENCY`, set `GGML_METAL_NO_RESIDENCY=1`, and invoke Homebrew `bin/qmd` wrapper |
| `no such module: vec0` / `SQLITE_OMIT_LOAD_EXTENSION` | Running under Bun (`bun:sqlite`) against macOS system SQLite | Switch to `artagon/aitools/qmd` (Homebrew Node + `better-sqlite3`), or install keg-only `brew install sqlite` if Bun is explicitly required |
| Unified RAM / VRAM spike (~11 GiB+) or multiple 2–3 GiB `qmd` processes | Auto-parallelism opens 4 embed + 4 rerank contexts, or clients spawn separate stdio `qmd mcp` servers | Use one shared loopback HTTP daemon (`127.0.0.1:8181`) and set `QMD_EMBED_PARALLELISM` (`1` <24 GiB, `2` 24–48 GiB, `3` >48 GiB); cap batches with `--max-docs-per-batch` / `--max-batch-mb` |
| HTTP `403` on `/mcp`, `/query`, or `/metadata` | DNS-rebinding `Origin`/`Host` guard rejected non-loopback header | Target `http://127.0.0.1:8181/mcp` or `http://localhost:8181/mcp`, drop spoofed `Origin`, or set `QMD_ALLOWED_ORIGINS`/`QMD_ALLOWED_HOSTS` only for trusted local origins |
| MCP `query` ignores collection scope and returns hits from all default collections | Payload used singular `"collection": "..."` instead of plural `"collections": ["..."]` | Change MCP payload to plural `"collections": ["<name>"]` (singular is silently ignored) |
| Bad semantic hits or vector fingerprint mismatch after changing embedding model | Switched `models.embed` (e.g. `embeddinggemma` -> `Qwen3-Embedding-0.6B`) without rebuilding vectors | Run `env -u CI qmd embed -f --chunk-strategy auto` and verify `qmd doctor` reports current fingerprint |
| Project-local `.qmd/index.yml` custom models, `update:` hooks, or external paths skipped under MCP | Non-interactive MCP skips untrusted local config extensions | Audit `.qmd/index.yml`, then approve with `qmd trust` (inspect/revoke via `qmd trust list` / `qmd trust revoke`) |
| Indexed docs missing from `--filter` queries | Invalid YAML `qmd.metadata` frontmatter (skipped for metadata index only) or key absent on those docs | Run `qmd status` + `qmd collection metadata <name>`, fix YAML frontmatter (or add `exists: false` branch for absent keys), then `qmd update` |
| Bloated `index.sqlite` or fragmented/stale `vec0` chunks | Accumulated edits, re-embeds, or deleted collections | Preview `qmd cleanup --dry-run`, then run `qmd cleanup` to repack `vec0` (<90% occupancy), prune orphans/cache, and vacuum |
| Corrupt GGUF model error (HTML proxy page or truncated download) | Download interrupted or intercepted by proxy | Confirm via `qmd doctor`, remove corrupt file under `~/.cache/qmd/models/` (approval), rerun `env -u CI qmd pull` (set `HF_ENDPOINT` if mirrored) |
| Large (>10 MB) or empty `.md` files absent from index | QMD skips files >10 MB and 0-byte `.md` files by design (and truncates result bodies at 262,144 chars) | Split oversized docs or inspect directly on disk |

## 3. Recovery Rules

- Never delete `~/.cache/qmd/index.sqlite`, `~/.cache/qmd/models/`, `~/.config/qmd/index.yml`, or LaunchAgent plists without explicit approval.
- Never `kill -9` an unknown PID; confirm the process belongs to `qmd update` / `com.artagon.qmd-refresh` first.
- After applying an approved fix, re-run the exact read-only check that exposed the failure (`qmd doctor`, `GET /health`, `launchctl print`, or the failing query).

## Harmless invocation

Example: `qmd-troubleshoot diagnose why com.artagon.qmd-refresh hung and check daemon health without mutating anything`.

Run the read-only first reads (`qmd doctor`, `qmd status`, `launchctl print`, log inspection, `index.yml` path check), map evidence to the exact symptom row, propose the fix, and report `mutations=none`.

## Output contract

Return the read-only diagnostic findings, matched symptom and verified root cause, exact proposed (or approved and applied) remediation commands, post-fix verification result, and skill marker `artagon-qmd/qmd-troubleshoot/v1`.
