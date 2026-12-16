# `lean-probe` (`artagon/aitools/lean-probe`) — Agent Guide

- **Kind:** Homebrew Formula (`Formula/lean-probe.rb`)
- **Upstream:** `https://github.com/epfl-lara/LeanProbe` (`MIT`)
- **Binaries:** `lean-probe` (CLI + `lean-probe mcp` stdio MCP server)
- **Passive assets:** `$(brew --prefix artagon/aitools/lean-probe)/share/lean-probe/skills/lean-probe/SKILL.md`

`lean-probe` provides fast Lean 4 proof-checking feedback and a warm-REPL stdio MCP server (`lean_check`, `lean_check_target`, `lean_status`, `lean_proof_state`, `lean_tactic`, `lean_close_proof`) backed by `LeanInteract`.

## Prerequisites & Local State

- **Lean 4 toolchain:** Install `elan-init` (`brew install elan-init`) or pass `--lake-path` / `LEAN_PROBE_LAKE_PATH`.
- **Pre-staged local REPL (offline default):** Provide a pre-built Lean REPL inside `.lake/packages/repl` or pass `--local-repl-path` / `LEAN_PROBE_LOCAL_REPL_PATH`.
- **Opt-in REPL download cache:** When `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1` is explicitly enabled, `LeanInteract` caches cloned REPL builds under `LEAN_INTERACT_CACHE_DIR` or `${XDG_CACHE_HOME:-$HOME/.cache}/lean-interact` (never inside the read-only Homebrew Cellar).

## Defaults: Upstream vs. Tap-Hardened

| Behavior | Upstream Default | Tap (`artagon/aitools`) Default |
| :--- | :--- | :--- |
| Missing local REPL | Clones `augustepoiroux/repl` from GitHub into `site-packages/lean_interact/cache` | Fails closed (`error_code: "lean_interact_start_failed"`) unless `LEAN_PROBE_ALLOW_REPL_DOWNLOAD=1` is set |
| `LeanInteract` module import | Calls `os.makedirs(DEFAULT_CACHE_DIR, exist_ok=True)` on import; logs Rich output to stdout | Zero filesystem writes on import; `RichHandler` routed to `stderr` so MCP stdio JSON-RPC stays uncorrupted |
| Automatic `lake build` | Configurable (`auto_build`) | Wrapper exports `LEAN_PROBE_AUTO_BUILD=0` by default |
| Telemetry & token isolation | Unset | Wrapper exports `DO_NOT_TRACK=1`, `ELAN_GITHUB_TOKEN_SOURCE=none`, `PYTHONNOUSERSITE=1`, `PYTHONUTF8=1` |
| Non-loopback `--host` & self-updaters | Unchecked | Wrapper rejects non-loopback `--host` and `update`/`self-update`/`upgrade` with `exit 2` (stopping flag scan at `--`) |

## Opt-In Setup & Agent Rules

1. **Install with attestation verification:**
   ```sh
   HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/lean-probe
   ```
2. **Register stdio MCP server explicitly:**
   ```sh
   "$(brew --prefix artagon/aitools/lean-probe)/bin/lean-probe" mcp
   ```
3. **Preview passive skill without mutating dotfiles:**
   ```sh
   lean-probe install-skill --print
   ```
4. **Upgrade strictly through Homebrew:** Run `brew upgrade artagon/aitools/lean-probe`.
