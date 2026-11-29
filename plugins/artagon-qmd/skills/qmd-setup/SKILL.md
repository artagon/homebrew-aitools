---
name: qmd-setup
description: "Installs, configures, and tunes qmd v2.9.0+ on macOS Apple Silicon Metal and Linux, including attested Homebrew bottles, model profiles, collections, LaunchAgents, and multi-CLI MCP sync. Use when setting up qmd, sizing unified RAM parallelism, or wiring shared HTTP MCP. Do not use for searching notes (qmd-search) or diagnosing crashes (qmd-troubleshoot)."
license: MIT
compatibility: "Requires Homebrew (artagon/aitools) or Node >=22 for live setup; read-only preflight mutates zero host configs, trust files, or LaunchAgents."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-25"
---

# `qmd` Installation, Metal Tuning & Daemon Setup (`qmd-setup`)

Skill marker: `artagon-qmd/qmd-setup/v1`.

Install `artagon/aitools/qmd` (v2.9.0+), select local GGUF model profiles, optimize Apple Silicon Metal unified memory, curate non-TCC collections, and wire a shared loopback HTTP MCP daemon plus periodic refresh LaunchAgent. Read [the setup and tuning reference](references/setup-and-tuning.md) for complete `qmd-setup` flags, annotated `index.yml` and LaunchAgent plist templates, and Linux `systemd` equivalents, and read [the per-harness install and MCP guide](references/install-harnesses.md) for Claude Code, Codex, Antigravity, Copilot, and Kimi wiring and trust gates.

## 1. Read-Only Preflight First

Run the bundled read-only diagnostic script ([`scripts/qmd-doctor.sh`](scripts/qmd-doctor.sh), resolved relative to this `SKILL.md`) or equivalent manual checks before proposing changes:

```bash
scripts/qmd-doctor.sh --json
command -v qmd && qmd --version
env -u CI qmd status
env -u CI qmd doctor
```

Every install, config write, model download, LaunchAgent load, or MCP sync requires explicit user approval. On OpenAI Codex, `qmd-setup` is marked explicit-only (`$qmd-setup`) via `agents/openai.yaml`.

## 2. Attested Homebrew Installation (`artagon/aitools/qmd`)

```bash
brew tap artagon/aitools
brew trust --formula artagon/aitools/qmd
HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/qmd
```

Why the attested Homebrew bottle beats `npm install -g` or Bun on macOS:
- Pins Homebrew Node (`>=22`) + prebuilt `better-sqlite3` (`sqlite-vec` extension loading enabled), eliminating macOS system SQLite `SQLITE_OMIT_LOAD_EXTENSION` / Bun `no such module: vec0` failures.
- Prunes `@node-llama-cpp` to `mac-arm64-metal` on Apple Silicon (avoiding `npm ignore-scripts` failures and foreign prebuild bloat) and deletes `bun.lock`/`pnpm-lock.yaml` so `bin/qmd` selects Homebrew Node deterministically.
- Preserves upstream `bin/qmd` mitigations (`GGML_METAL_NO_RESIDENCY=1` on darwin and quiet MCP llama logging). On Linux, `brew install artagon/aitools/qmd` or Node `>=22` applies the same Node + `better-sqlite3` runtime.

## 3. Guided Fast Path (`qmd-setup`) vs Manual Steps

The `artagon/aitools/qmd` formula ships an opt-in `qmd-setup` helper. Preview with `--dry-run` before applying:

```bash
# Preview, then apply without --dry-run after approval:
qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor --dry-run
qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor
```

Key `qmd-setup` flags: `--model-profile default|qwen3`, `--pull`, `--install-skills [--all|--claude|--codex|--agy|--kimi|--grok|--copilot|--opencode|--gemini|--qwen|--shared]`, `--list`, `--install-launchagents [--skip-refresh] [--no-load] [--allow-tcc-paths] [--port 8181] [--refresh-interval 1800] [--parallelism N]`, `--uninstall-launchagents`, `--print-mcp`, `--doctor`, `--dry-run`, `-h|--help`. Standalone tap skill deployment also supports `scripts/install-agent-skills.sh --tool qmd`.

Manual equivalent (for interactive customization):
1. Configure `~/.config/qmd/index.yml` (`models`, `collections`, `context`, `ignore`).
2. Pre-fetch models: `env -u CI qmd pull`.
3. Index and embed with AST-aware chunking: `env -u CI qmd update && env -u CI qmd embed --chunk-strategy auto`.

## 4. Model Profiles & Apple Silicon Metal Optimization

| Profile | Embedding Model (`~/.cache/qmd/models/`) | Disk / VRAM per Ctx | Paired Local Models |
| --- | --- | --- | --- |
| `default` | `embeddinggemma-300M-Q8_0.gguf` | ~300 MB / ~150 MB | `Qwen3-Reranker-0.6B-Q8_0` (~640 MB / ~1000 MB/ctx) + `qmd-query-expansion-1.7B-q4_k_m` (~1.1 GB) |
| `qwen3` | `Qwen3-Embedding-0.6B-Q8_0.gguf` | ~640 MB / ~1190 MB | Same reranker + expander; 119 languages/CJK + higher accuracy; auto-selects Qwen3 prompt |

- YAML `models.*` in `index.yml` overrides `QMD_*_MODEL` env vars. After switching embedding models, run `env -u CI qmd embed -f --chunk-strategy auto`. Keep all three models local (avoid paid `typesafe:*` remote rerankers).
- **`QMD_EMBED_PARALLELISM` caps BOTH embed (max 8) and rerank (`min(N, 4)`) contexts** (source-verified):
  - `< 24 GiB` unified RAM: `QMD_EMBED_PARALLELISM=1`
  - `24–48 GiB` unified RAM (e.g. 32 GiB M2 Pro): `QMD_EMBED_PARALLELISM=2` (caps warm `qmd-mcp` peak to ~7.0 GiB vs ~11.3 GiB unset while keeping 2× parallel reranking across 40 candidates)
  - `> 48 GiB` unified RAM: `QMD_EMBED_PARALLELISM=3`
- Idle auto-unload: `createStore()` disposes contexts and weights after 5 min (`300_000 ms`, `disposeModelsOnInactivity: true`), dropping warm RSS (~3–4 GiB) back to ~300 MB.
- Pin `QMD_LLAMA_GPU=metal`, `GGML_METAL_NO_RESIDENCY=1`, `QMD_SQLITE_BUSY_TIMEOUT=120000`, `QMD_HOST=127.0.0.1`, and keep **`CI` unset**.
- **Do NOT set `sudo sysctl iogpu.*`** (macOS dynamic ~67% wired ceiling already gives generous headroom and resets on reboot) and **do NOT set `QMD_METAL_KEEP_RESIDENCY=1`** (zero gain, fails `qmd doctor`, re-exposes `libggml-metal` exit SIGABRT 134).

## 5. Curated Collections & macOS TCC Rule

- Set `includeByDefault: true` for primary wikis/docs/notes; set `includeByDefault: false` (`qmd collection exclude <name>`) for large reference/skill repos so default queries stay focused.
- Add hierarchical `qmd context add` labels (`/` global + collection roots + key subdirs).
- Add `ignore:` globs for cache/build/archive/worktree bloat (`shared-cache/**`, `.obsidian/**`, `_templates/**`, `site/**`, `exports/**`, archive/evidence/eval dirs) and never index directories containing secrets, certificates, or keys.
- **macOS TCC rule**: Keep `~/Documents`, `~/Desktop`, and `~/Downloads` **out of** unattended `launchd`-refreshed `~/.config/qmd/index.yml`. `qmd update` takes zero collection filters and scans every configured collection unconditionally, so any TCC-gated folder hangs background `launchd` refreshes indefinitely (unless TCC access is explicitly granted or updates run interactively).
- Always embed with `qmd embed --chunk-strategy auto` to enable bundled tree-sitter AST chunking (TS/TSX/JS/Py/Go/Rust).

## 6. Shared Loopback HTTP MCP Daemon, Refresh & Multi-CLI Sync

Run **one** shared loopback HTTP daemon so all AI clients share a single warm model in RAM (instead of 2–3 GiB per stdio client):
- **`com.artagon.qmd-mcp`** (LaunchAgent): runs `/usr/bin/env -u CI -u QMD_METAL_KEEP_RESIDENCY $(brew --prefix artagon/aitools/qmd)/bin/qmd mcp --http --host 127.0.0.1 --port 8181` in the **foreground** (omit `--daemon`), `RunAtLoad=true`, `KeepAlive.SuccessfulExit=false`, `ThrottleInterval=10`, `ExitTimeOut=15`, `ProcessType=Background`, logs in `~/.local/state/qmd/mcp.{out,err}.log`, explicit `HOME`/`PATH`/`XDG_*` (plus `QMD_CONFIG_DIR` when set), `CI` and `QMD_METAL_KEEP_RESIDENCY` unset.
- **`com.artagon.qmd-refresh`** (LaunchAgent): `StartInterval=1800`, `RunAtLoad=false`, `ProcessType=Background`, `Nice=10`, `LowPriorityIO=true`, runs `unset CI QMD_METAL_KEEP_RESIDENCY; qmd update && qmd embed --chunk-strategy auto`, logs in `~/.local/state/qmd/refresh.{out,err}.log`. SQLite WAL + `QMD_SQLITE_BUSY_TIMEOUT=120000` + sidecar embed locks keep refreshes safe alongside live MCP queries.
- **Per-harness MCP registration**: Run `qmd-setup --print-mcp` to display ready-to-use stanzas pointing to `http://127.0.0.1:8181/mcp`, then add the `qmd` server entry to each chosen harness config file with explicit user approval (see [the per-harness install guide](references/install-harnesses.md)).

## 7. End-to-End Verification Checklist

1. `env -u CI qmd doctor` & `env -u CI qmd status` (exit `0`, Metal GPU + `GGML_METAL_NO_RESIDENCY=1`, valid GGUFs, `0 pending embedding`).
2. `lsof -nP -iTCP:8181 -sTCP:LISTEN` (strict `127.0.0.1:8181`) and `curl -sf http://127.0.0.1:8181/health` (HTTP `200`).
3. Spoofed-Origin negative check: `curl -s -o /dev/null -w '%{http_code}\n' -H 'Origin: http://evil.example' http://127.0.0.1:8181/mcp` returns `403`.
4. Live MCP `POST http://127.0.0.1:8181/mcp` (`tools/list` and `status` return HTTP `200`).
5. Live refresh test: `launchctl kickstart gui/$(id -u)/com.artagon.qmd-refresh` -> `launchctl print` confirms `last exit code = 0` and clean `refresh.{out,err}.log`.
6. Confirm `/mcp` lists `qmd` connected in each configured harness.

## Harmless invocation

Example: `qmd-setup audit qmd installation, GPU settings, and daemon readiness without changing any config`.

Run `scripts/qmd-doctor.sh --json` (read-only: audits `qmd` version, ambient `CI`/`QMD_METAL_KEEP_RESIDENCY`, RAM tier, `index.yml` TCC paths, `qmd status`/`qmd doctor`, `http://127.0.0.1:8181/health`, and `launchd` services without writing files), plus read-only `qmd-setup --list`, `qmd-setup --print-mcp`, or `qmd-setup --model-profile qwen3 --pull --install-launchagents --install-skills --doctor --dry-run`; report exact proposed next commands and `mutations=none`.

## Output contract

Return preflight output, chosen model profile and `QMD_EMBED_PARALLELISM` rationale for host RAM, TCC collection audit, exact commands or config patches requiring approval, verification commands, and skill marker `artagon-qmd/qmd-setup/v1`.
