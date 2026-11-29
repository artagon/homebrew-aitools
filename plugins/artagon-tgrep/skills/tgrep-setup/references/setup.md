# tgrep setup reference

## Install tgrep

| Platform | Command |
| --- | --- |
| macOS / Linux (Homebrew tap) | `brew install artagon/aitools/tgrep` (tested: `tgrep 1.2.6+`) |
| Other | Follow the install section of `https://github.com/microsoft/tgrep` |

`tgrep --version` must print `1.2.6` or later.

## Index lifecycle

| Command | Effect |
| --- | --- |
| `tgrep status .` | Read-only. Prints `Files`, `Trigrams`, `Created`, `Updated`, `Server`, `Hidden coverage`, or `No index found` |
| `tgrep index .` | Builds or refreshes `.tgrep/` incrementally; files are checked by mtime |
| `tgrep index --force .` | Full rebuild |
| `tgrep index --exclude DIR .` | Leaves a directory out; use the same `--exclude` for `serve` |
| `tgrep serve .` | Long-running server that watches the tree; the user starts and stops it |

`.tgrep/meta.json` holds the same facts as JSON (`num_files`, `num_trigrams`,
`created_at`, `updated_at`, `root_path`, `complete`). `tgrep status` prints
text only. Keep `.tgrep/` in `.gitignore`.

## OpenAPM hook activation (`hooks/tgrep-refresh-hook.sh`)

`artagon-tgrep` ships a self-contained, fail-open, zero-fork-fast-path hook at
`hooks/tgrep-refresh-hook.sh` declared in `hooks/hooks.json`:

- **Events:** `SessionStart` and `PostToolUse` (`matcher: "Edit|Write|Bash"`).
- **Zero-fork fast paths:** Exits `0` silently with zero external forks on
  read-only tools (`Read`, `Grep`, `Glob`, MCP) and in repositories without an
  existing `.tgrep/` directory. It never initializes a missing `.tgrep/` index.
- **Background refresh:** Writes `.tgrep/.dirty` in the foreground, then
  offloads `tgrep status`, 5-second debounce (`TGREP_REFRESH_DEBOUNCE_SEC`),
  atomic lock + dead-PID reclaim, and `tgrep index` to a detached fd-closed
  worker (up to 3 passes while `.dirty` is newer than `.index-started`).

### Installing hooks via OpenAPM (`apm`)

Preview and install for the user's chosen harness with explicit approval:

```bash
# Project scope (recommended)
apm install artagon/homebrew-aitools/plugins/artagon-tgrep --target <claude|codex|copilot|cursor|gemini|opencode>

# Remove cleanly
apm uninstall artagon/homebrew-aitools/plugins/artagon-tgrep
```

### Target-specific notes

| Target | Deployed hook location | Notes |
| --- | --- | --- |
| `claude` | `.agents/plugins/artagon-tgrep/hooks/hooks.json` + `.claude/settings.json` | Native plugin; do not also add a manual `.claude/settings.json` hook or events fire twice |
| `copilot` | `.agents/plugins/artagon-tgrep/hooks/hooks.json` + `.github/copilot/settings.json` | Native plugin in project scope |
| `codex` | `.codex/hooks.json` + `.codex/hooks/artagon-tgrep/hooks/tgrep-refresh-hook.sh` | Requires `[features] hooks = true` (or legacy `codex_hooks = true`) in `config.toml` |
| `cursor` | `.cursor/hooks.json` + `.cursor/hooks/artagon-tgrep/hooks/tgrep-refresh-hook.sh` | Translates `Edit\|Write\|Bash` to `Write\|Shell` |
| `gemini` | `.gemini/settings.json` + `.gemini/hooks/artagon-tgrep/hooks/tgrep-refresh-hook.sh` | Translates `SessionStart` and `AfterTool` |
| `opencode` | Skills only | Run `tgrep index .` manually when needed |

### Manual synchronous refresh

To trigger the hook synchronously in a repository that already has `.tgrep/`:

```bash
tgrep index .
```

### Optional Git hooks

For checkout/merge/rebase updates in a repository with `.tgrep/`, an operator
may wire `tgrep index .` into `post-checkout`, `post-merge`, and `post-rewrite`
Git hooks (project scope only; `post-commit` does not change the working tree).
