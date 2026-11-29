# `qmd` Setup, Metal Tuning & Daemon Reference

Guide marker: `artagon-qmd/setup-ref/v1`.

Grounded against `artagon/aitools/qmd` v2.9.0 on macOS Apple Silicon (Metal) and Linux.

## 1. Bundled `qmd-setup` CLI Contract

The `artagon/aitools/qmd` Homebrew formula installs an opt-in `qmd-setup` helper alongside `qmd`:

| Flag | Purpose |
| --- | --- |
| `--model-profile default\|qwen3` | Select `embeddinggemma-300M-Q8_0` (`default`) or `Qwen3-Embedding-0.6B-Q8_0` (`qwen3`) |
| `--pull` | Pre-download and GGUF-validate configured models into `~/.cache/qmd/models/` |
| `--install-skills [TARGETS]` | Symlink skills into selected clients (`--all`, `--claude`, `--codex`, `--agy`, `--kimi`, `--grok`, `--copilot`, `--opencode`, `--gemini`, `--qwen`, `--shared`) |
| `--list` | Standalone read-only action: list detected coding-agent CLIs without mutating |
| `--install-launchagents` | Install `com.artagon.qmd-mcp` and `com.artagon.qmd-refresh` LaunchAgents (`--skip-refresh`, `--no-load`, `--allow-tcc-paths`, `--port 8181`, `--refresh-interval 1800`, `--parallelism N`) |
| `--uninstall-launchagents` | Unload and remove `com.artagon.qmd-{mcp,refresh}` LaunchAgents |
| `--print-mcp` | Print loopback HTTP and stdio MCP registration stanzas (read-only) |
| `--doctor` | Run `env -u CI -u QMD_METAL_KEEP_RESIDENCY qmd doctor` and report readiness |
| `--dry-run` | Preview selected actions without mutating files or running `pull`/`doctor`/`launchctl` (combine with at least one action flag) |
| `-h, --help` | Print CLI usage |

Standalone tap skill installer parity: `scripts/install-agent-skills.sh --tool qmd`.

## 2. Annotated `~/.config/qmd/index.yml` Template

```yaml
global_context: "Personal and team technical Markdown knowledge bases."

models:
  embed: hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf
  rerank: hf:ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF/qwen3-reranker-0.6b-q8_0.gguf
  generate: hf:tobil/qmd-query-expansion-1.7B-gguf/qmd-query-expansion-1.7B-q4_k_m.gguf

collections:
  wiki:
    path: ~/projects/wiki
    pattern: "**/*.md"
    includeByDefault: true
    ignore:
      - ".obsidian/**"
      - "_templates/**"
      - "site/**"
      - "exports/**"
    context:
      "/": "Curated architecture notes, runbooks, and ADRs."
      "/security": "Security threat models and key-handling standards."

  reference-skills:
    path: ~/projects/skill-library
    pattern: "**/*.md"
    includeByDefault: false
    ignore:
      - "shared-cache/**"
      - "evals/**"
      - "scratch/**"
      - "openspec/changes/archive/**"
    context:
      "/": "Opt-in canonical agent skill references (scope explicitly with -c / collections)."
```

- Built-in exclusions already skip `node_modules`, `.git`, `.cache`, `vendor`, `dist`, and `build`; `ignore:` entries are additive.
- Keep TCC-protected directories (`~/Documents`, `~/Desktop`, `~/Downloads`) out of `collections:` whenever `com.artagon.qmd-refresh` runs unattended under `launchd`.
- Keep directories containing non-Markdown credentials, `.pem`/`.key` certs, or private vaults out of `index.yml`.

## 3. Unified Memory & Environment Matrix (macOS Apple Silicon)

`QMD_EMBED_PARALLELISM` caps both embed contexts (max `8`) and rerank contexts (`min(override, 4)`):

| Host Unified RAM | `QMD_EMBED_PARALLELISM` | Warm `qmd-mcp` Peak | Concurrent Refresh Peak | Notes |
| --- | --- | --- | --- | --- |
| `< 24 GiB` (e.g. 16 GiB) | `1` | ~4.6 GiB | ~1.8 GiB | Conserves RAM; reranking serializes to 1 ctx |
| `24–48 GiB` (e.g. 32 GiB) | `2` | ~7.0 GiB | ~2.9 GiB | Balanced default: 2× parallel reranking (20 docs/ctx), avoids ~11.3 GiB unset spike |
| `> 48 GiB` (64+ GiB) | `3` | ~9.3 GiB | ~4.1 GiB | Faster batch embed and 3× rerank concurrency |

| Variable | `com.artagon.qmd-mcp` | `com.artagon.qmd-refresh` | Rationale |
| --- | --- | --- | --- |
| `QMD_LLAMA_GPU` | `metal` | `metal` | Pins `@node-llama-cpp/mac-arm64-metal` |
| `QMD_EMBED_PARALLELISM` | `1` / `2` / `3` | `1` / `2` / `3` | Bounds combined embed + rerank VRAM |
| `QMD_EMBED_CONTEXT_SIZE` | `2048` | `2048` | Fits 900-token chunks without doubling KV cache |
| `QMD_RERANK_CONTEXT_SIZE` | `4096` | *(unset)* | Fits 900-token chunk + Qwen3 rerank template |
| `QMD_EXPAND_CONTEXT_SIZE` | `2048` | *(unset)* | Transient context disposed after each expand call |
| `QMD_SQLITE_BUSY_TIMEOUT` | `120000` | `120000` | Serializes concurrent WAL refresh + MCP queries |
| `GGML_METAL_NO_RESIDENCY` | `1` | `1` | Prevents `libggml-metal` exit SIGABRT 134 |
| `QMD_HOST` | `127.0.0.1` | *(unset)* | Strict loopback bind |
| `CI` | **unset** | **unset** | Any truthy `CI` disables all local LLM ops |
| `QMD_METAL_KEEP_RESIDENCY` | **unset** | **unset** | Setting `1` fails `qmd doctor` and triggers exit crash |

## 4. LaunchAgent & Linux `systemd --user` Patterns

- **macOS `com.artagon.qmd-mcp.plist`** (`~/Library/LaunchAgents/`):
  - `ProgramArguments`: `["/usr/bin/env", "-u", "CI", "-u", "QMD_METAL_KEEP_RESIDENCY", "<BREW_PREFIX>/opt/qmd/bin/qmd", "mcp", "--http", "--host", "127.0.0.1", "--port", "8181"]` (foreground — omit `--daemon` so `launchd` supervises directly).
  - `RunAtLoad`: `true`, `KeepAlive`: `{"SuccessfulExit": false}`, `ThrottleInterval`: `10`, `ExitTimeOut`: `15`, `ProcessType`: `Background`.
  - Logs: `~/.local/state/qmd/mcp.out.log` and `~/.local/state/qmd/mcp.err.log`.
  - `EnvironmentVariables`: explicit `HOME`, `PATH`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, `QMD_CONFIG_DIR` (when set), plus the GPU/SQLite env table above (`CI` and `QMD_METAL_KEEP_RESIDENCY` absent).
- **macOS `com.artagon.qmd-refresh.plist`** (`~/Library/LaunchAgents/`):
  - `ProgramArguments`: `["/bin/bash", "-euo", "pipefail", "-c", "unset CI QMD_METAL_KEEP_RESIDENCY; '<BREW_PREFIX>/opt/qmd/bin/qmd' update && '<BREW_PREFIX>/opt/qmd/bin/qmd' embed --chunk-strategy auto"]` (never `exec` the first command — `exec` replaces `/bin/bash` and skips `embed`).
  - `StartInterval`: `1800`, `RunAtLoad`: `false`, `ProcessType`: `Background`, `Nice`: `10`, `LowPriorityIO`: `true`.
  - Logs: `~/.local/state/qmd/refresh.out.log` and `~/.local/state/qmd/refresh.err.log`.
  - `EnvironmentVariables`: explicit `HOME`, `PATH`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, `QMD_CONFIG_DIR` (when set), plus the refresh GPU/SQLite env table above (`CI` and `QMD_METAL_KEEP_RESIDENCY` absent).
- **Linux `systemd --user`**: Create `~/.config/systemd/user/qmd-mcp.service` (`ExecStart=%h/.linuxbrew/opt/qmd/bin/qmd mcp --http --host 127.0.0.1 --port 8181`, `Restart=on-failure`) plus `qmd-refresh.service` / `qmd-refresh.timer` (`OnUnitActiveSec=30m`, `Nice=10`, `IOSchedulingClass=idle`).

## 5. Per-Harness MCP Registration & Live Smoke Checks

Run `qmd-setup --print-mcp` to display ready-to-paste loopback HTTP MCP stanzas
(`http://127.0.0.1:8181/mcp`) for your harness, or follow
[the per-harness install guide](install-harnesses.md) to register `qmd` in each
client's native MCP configuration file with explicit user approval.

End-to-end live verification commands:

```bash
# 1. Health + strict loopback check:
lsof -nP -iTCP:8181 -sTCP:LISTEN
curl -sf http://127.0.0.1:8181/health

# 2. DNS-rebinding negative check (must return 403):
curl -s -o /dev/null -w '%{http_code}\n' -H 'Origin: http://evil.example' http://127.0.0.1:8181/mcp

# 3. Live MCP Streamable HTTP tools/list check (must return HTTP 200 with 5 tools):
curl -sf -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}' http://127.0.0.1:8181/mcp

# 4. Live LaunchAgent refresh check:
launchctl kickstart "gui/$(id -u)/com.artagon.qmd-refresh"
launchctl print "gui/$(id -u)/com.artagon.qmd-refresh" | rg 'state =|last exit code ='
```
