# fff setup reference

Guide marker: `artagon-fff/setup-ref/v1`.

Verified against `artagon/aitools/fff-mcp` `0.11.0` (`Formula/fff-mcp.rb`).

## Install & Upgrade

```bash
brew install artagon/aitools/fff-mcp
brew upgrade artagon/aitools/fff-mcp
```

`fff-mcp --version` prints `fff-mcp 0.11.0`. The Homebrew wrapper in `artagon/aitools/fff-mcp` automatically injects `--no-update-check` on server runs so startup update checks stay disabled by default.

## Flags

| Flag | Effect |
| --- | --- |
| `PATH` | Root directory to serve (defaults to current working directory) |
| `--no-update-check` | Disable startup update check (injected automatically by `artagon/aitools/fff-mcp`; safe to pass explicitly) |
| `--frecency-db FILE` | Enable frecency ranking backed by `FILE` |
| `--history-db FILE` | Accepted path flag (paired with `--frecency-db` in `--healthcheck`) |
| `--max-cached-files N`, `FFF_MAX_CACHED_FILES` | Cap files held in memory; overflow files use temporary mmaps |
| `--no-content-indexing` / `--content-indexing` | Cache filenames only (slower `grep`) vs filenames and content |
| `--no-watch` | Disable filesystem watcher |
| `--no-warmup` | Skip initial cache warmup |
| `--healthcheck` | Validate configuration offline and exit `0` |
| `--idle-timeout-secs N` | Exit after `N` idle seconds |
| `--log-file`, `--log-level` | Configure server logging |
| `--follow-symlinks` | Follow symbolic links during scan |
| `--enable-home-scan`, `--enable-root-scan` | Allow serving `$HOME` or `/` (never enable unprompted) |

## Offline Healthcheck

```bash
STATE="${XDG_STATE_HOME:-${HOME}/.local/state}/fff"
fff-mcp --healthcheck --no-update-check \
  --frecency-db "${STATE}/frecency.db" --history-db "${STATE}/history.db" "${PWD}"
```

Prints `All checks passed.` and exits `0` offline. Note that `--healthcheck` creates missing parent directories of `--frecency-db` / `--history-db` (without creating DB files); use a `mktemp -d` directory when probing with zero host filesystem changes.

## Stdio MCP Registration

Show the registration command and obtain user approval before modifying any client configuration:

```bash
STATE="${XDG_STATE_HOME:-${HOME}/.local/state}/fff"
mkdir -p "${STATE}"
claude mcp add fff -s user -- fff-mcp --no-update-check --frecency-db "${STATE}/frecency.db"
codex mcp add fff -- fff-mcp --no-update-check --frecency-db "${STATE}/frecency.db"
```

Remove with `claude mcp remove fff -s user` or `codex mcp remove fff`.
