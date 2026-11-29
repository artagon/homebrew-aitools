# `qmd` Troubleshooting Reference

Guide marker: `artagon-qmd/troubleshoot-ref/v1`.

Grounded against `tobi/qmd` v2.9.0 and `artagon/aitools/qmd` on macOS Apple Silicon and Linux.

## 1. Read-Only Diagnostic Commands

| Check | Command | What It Verifies |
| --- | --- | --- |
| Full runtime & GPU audit | `env -u CI qmd doctor` | SQLite/`better-sqlite3`/`sqlite-vec`, GGUF magic validity, Metal GPU, `GGML_METAL_NO_RESIDENCY=1`, vector fingerprint reproduction |
| Index & pending count | `env -u CI qmd status` | DB path/size, collection count, indexed docs, embedded vectors, pending count, AST chunking, invalid-frontmatter caveats |
| Loopback listener | `lsof -nP -iTCP:8181 -sTCP:LISTEN` | Confirms listener is strictly bound to `127.0.0.1:8181` (not `0.0.0.0`) |
| HTTP liveness | `curl -sf http://127.0.0.1:8181/health` | Returns `{"status":"ok","uptime":...}` |
| LaunchAgent state | `launchctl print "gui/$(id -u)/com.artagon.qmd-mcp"` | PID, `runs`, `last exit code`, active env vars (`CI` absent, `QMD_EMBED_PARALLELISM`) |
| Refresh logs | `tail -n 50 ~/.local/state/qmd/refresh.out.log ~/.local/state/qmd/refresh.err.log` | Shows which `[i/N]` collection stalled or errored |
| Daemon logs | `tail -n 50 ~/.local/state/qmd/mcp.err.log` | Shows HTTP `403` Origin/Host rejections, query timings, or startup errors |
| TCC path check | `rg -n 'path:' ~/.config/qmd/index.yml` | Identifies `~/Documents`, `~/Desktop`, or `~/Downloads` in unattended refresh config |
| Trusted local configs | `qmd trust list` | Lists approved project-local `.qmd/index.yml` paths in `~/.config/qmd/trusted.json` |

## 2. Recovering a macOS `launchd` TCC-Hung Refresh

Why it happens: `qmd update` (v2.9.0) accepts only `--pull` and `--index <name>` — it has **no** collection filter and unconditionally scans every collection in `~/.config/qmd/index.yml`. When `launchd` executes `qmd update` without a GUI session, reading `~/Documents`, `~/Desktop`, or `~/Downloads` blocks inside macOS TCC indefinitely, and the child `node .../qmd update` process may ignore `SIGTERM`.

Recovery sequence (requires user approval):
1. Identify the stuck job and child PID:
   `launchctl print "gui/$(id -u)/com.artagon.qmd-refresh"` and `ps -ef | grep '[q]md update'`.
2. Stop the LaunchAgent job:
   `launchctl kill SIGTERM "gui/$(id -u)/com.artagon.qmd-refresh"`.
3. If the verified child `qmd update` PID remains stuck in TCC wait, terminate that exact PID (`kill -9 <PID>`).
4. Choose one long-term policy with the user:
   - **Recommended**: Remove TCC-protected paths (`~/Documents`, `~/Desktop`, `~/Downloads`) from `~/.config/qmd/index.yml` so unattended `com.artagon.qmd-refresh` runs reliably every 30 minutes.
   - **Alternative**: Unload `com.artagon.qmd-refresh` (`launchctl bootout "gui/$(id -u)/com.artagon.qmd-refresh"`) and run `env -u CI qmd update && env -u CI qmd embed --chunk-strategy auto` interactively, or grant macOS TCC folder access explicitly.
5. Confirm `com.artagon.qmd-mcp` is still healthy (`curl -sf http://127.0.0.1:8181/health`) and run a clean live `launchctl kickstart "gui/$(id -u)/com.artagon.qmd-refresh"` expecting `last exit code = 0`.

## 3. Interpreting `qmd doctor` Notices

Expected informational notices (`⚠`) on a healthy tuned setup:
- Non-default `XDG_CONFIG_HOME` / `XDG_CACHE_HOME` overrides (if set explicitly).
- `GGML_METAL_NO_RESIDENCY=1` active (intentional darwin crash mitigation).
- Non-default embedding model (e.g. intentional `Qwen3-Embedding-0.6B-Q8_0.gguf`).

Actionable failures in `qmd doctor`:
- **`QMD_METAL_KEEP_RESIDENCY=1` active**: Unset immediately to avoid `libggml-metal` SIGABRT 134 on exit.
- **Invalid GGUF magic / HTML file**: Proxy intercepted HuggingFace download; delete the bad file under `~/.cache/qmd/models/` (approval) and rerun `env -u CI qmd pull`.
- **Fingerprint mismatch / sampled vector reproduction failure**: Run `env -u CI qmd embed -f --chunk-strategy auto` (approval) to rebuild embeddings under the active model.
- **`--no-gpu` / `QMD_FORCE_CPU=1` warning on Apple Silicon Homebrew build**: Expected harmless notice because the formula trims `@node-llama-cpp` to `mac-arm64-metal` and loads it with `gpuLayers: 0`.

## 4. Safe Maintenance & Cleanup

- Preview before compacting: `env -u CI qmd cleanup --dry-run`.
- Compact safely alongside a warm daemon (WAL + `QMD_SQLITE_BUSY_TIMEOUT=120000` serialize writes): `env -u CI qmd cleanup`.
- After fixing invalid YAML `qmd.metadata` frontmatter in source files, run `env -u CI qmd update` and verify with `qmd collection metadata <name>`.
