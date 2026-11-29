# tgrep troubleshooting reference

Evidence labels: **Local** means observed with `tgrep 1.2.6+` (`artagon/aitools/tgrep`).
**Upstream** means from the `microsoft/tgrep` documentation. **Contract** means
enforced by `hooks/tgrep-refresh-hook.sh`.

## First evidence

Run these from the repository root. All are read-only.

```bash
tgrep --version
tgrep status .
tgrep --stats [your flags] -- 'PAT' PATH
git log -1 --format='%cr %h'
apm list   # if apm is installed
```

## Reading `tgrep status`

| Output | Meaning |
| --- | --- |
| `No index found` | No `.tgrep/` at this path. Search runs as a full scan |
| `Index status for <root>` with `Server: not running` | On-disk snapshot. Fresh only as of `Updated:` |
| `Server status for <root>` with `Indexing: complete` | A server holds the index. Its first build is done; later edits may still be catching up (Upstream) |
| `Hidden coverage: complete` | Hidden non-ignored files were indexed too |
| `Hidden coverage: unavailable (queries scan)` | Incomplete checkpoint or legacy index; queries scan until rebuilt with `tgrep index .` |

`tgrep status` has no JSON output (Local). `.tgrep/meta.json` holds
`num_files`, `num_trigrams`, `created_at`, `updated_at` (epoch seconds), and
`root_path`. Run `tgrep status .` from the root. With
`--index-path .tgrep` and a subdirectory path, it prints the root index under
the subdirectory's name (Local), which misleads.

## Symptom table

### `warning: no index at <dir>/.tgrep - scanning every file`

- Cause: `tgrep` looks for `<PATH>/.tgrep` and does not walk up (Local).
- Fix: from the root, `tgrep --index-path .tgrep [flags] -- 'PAT' <dir>`.
- `tgrep` before 1.0 exits with `no index found` instead. Upgrade via
  `brew upgrade artagon/aitools/tgrep`.

### Slow search with `Brute-force search completed`

| Trigger | Evidence |
| --- | --- |
| `--no-ignore` or `-u` | Full scan bypasses trigram index |
| Incomplete coverage (`unavailable (queries scan)`) | Local: `warning: index lacks complete hidden-file coverage - scanning filesystem` |
| One named file | Local: `(1 file)`; harmless for one file |
| `-uu`, `-uuu`, `-a`, `--binary`, non-`auto` `-E`, `--no-index` | Upstream |

Fix: rebuild an incomplete index with `tgrep index .`. Keep the index when
scoping with `--index-path .tgrep <subdir>`, `-g GLOB` / `--iglob GLOB`, or
`-t TYPE` / `-T TYPE`. In `tgrep 1.2.6+`, `-g` uses the trigram index and does
not re-include gitignored files unless `--no-index` is passed.

### Upgrading from `tgrep 1.0.8` or an older `tgrep serve`

Neither `tgrep status` nor `tgrep serve` prints the running server's version.
Before upgrading `tgrep` (`brew upgrade artagon/aitools/tgrep`), stop any
running `tgrep serve` process for the repository, upgrade the binary, and run
`tgrep index .` once (which also removes `.git/` internals that `1.0.8` indexed).
Older binaries reject newer content-index formats; if you downgrade `tgrep`,
rebuild `.tgrep/` with the older binary.

A pattern with fewer than 3 literal characters cannot use trigrams and checks
every candidate. Lengthen the literal part.

### Exit 2

| stderr | Cause | Fix |
| --- | --- | --- |
| `--index-path: IO error ... No such file or directory` | A flag after `--` became a path (Local) | Put every flag before `--` |
| A path error | The path does not exist relative to the current directory | Run from the root |
| A regex error | Bad regex | Use `-F`, or fix the pattern |

### Output is a status report, not matches

The pattern was a subcommand word (`status`, `index`, `serve`, `search`,
`count-files`, `help`) with no `--` before it (Local). Add `--`.

### Missing or outdated hits

1. Compare `Updated:` in `tgrep status .` with the time of the edit.
2. Confirm the hit with `rtk rg -- 'PAT' FILE`.
3. Refresh explicitly: `tgrep index .` (or run
   `hooks/tgrep-refresh-hook.sh --event session-start --mode sync` from the
   plugin directory).
4. When a `tgrep serve` is running, `tgrep index .` does not update the
   server's in-memory index (Upstream). Wait for the watcher, or ask the
   user to restart the server.
5. Check that the flags match the index: `--exclude`, `--no-ignore`,
   `--max-filesize`, `--no-require-git`, `--index-path` (Upstream).

### Stuck `.tgrep/.refresh.lock` or `.tgrep/.indexing` (Contract)

The detached background worker writes `PID EPOCH TOKEN` to
`.tgrep/.refresh.lock/owner`, checks `.tgrep/.indexing`, and loops (up to 3
passes) while `.tgrep/.dirty` is newer than `.tgrep/.index-started`.

1. Inspect `.tgrep/.refresh.lock/owner` (and check `.tgrep/.indexing` if present).
2. Verify liveness: `kill -0 PID` and `ps -p PID -o comm=`.
3. When the PID is alive, wait; never break a lock held by a live process on a
   large tree.
4. When the PID is dead, the next refresh automatically reclaims the dead-owner
   lock, or with user approval remove `.tgrep/.refresh.lock/owner` and
   `rmdir .tgrep/.refresh.lock`, then run `tgrep index .`.
5. A lock with no `owner` file is in the spawn handoff window (up to 5 s). Wait
   before judging it.

### Hook fires twice

| Source pair | Fix |
| --- | --- |
| OpenAPM plugin `hooks/hooks.json` plus a manual settings hook | Remove the duplicate manual entry with user approval |
| Upstream `microsoft/tgrep` hook installed alongside `artagon-tgrep` | Remove the duplicate upstream hook so two `PostToolUse` refreshers do not race on `.tgrep/` |
| Git `post-*` plus an agent hook in the same second | Expected. The lock and debounce make the second run a no-op |

### Hook never fires

| Client | Check |
| --- | --- |
| all | `.tgrep/` exists at the repository root and `tgrep` is on `PATH`; the hook exits `0` silently without `.tgrep/` or on read-only tools (`Read`, `Grep`, MCP) |
| claude | `/hooks` lists the entry; `disableAllHooks` is not set; plugin enabled in `.claude/settings.json` |
| codex | `[features] hooks = true` (or legacy `codex_hooks = true`) in active `config.toml`; `.codex/hooks.json` present |
| cursor | `.cursor/hooks.json` contains `Write\|Shell` matcher and `.cursor/hooks/artagon-tgrep/hooks/tgrep-refresh-hook.sh` is executable |
| gemini | `.gemini/settings.json` contains `SessionStart` / `AfterTool` entries and hook script is executable |
| git | `post-checkout` / `post-merge` / `post-rewrite` hooks installed and `core.hooksPath` is not redirected |

## Recovery that needs approval

- `tgrep index --force .` (full rebuild)
- Deleting `.tgrep/`
- Stopping a `tgrep serve` the user started
- Changing any client config or running `apm install` / `apm uninstall`
