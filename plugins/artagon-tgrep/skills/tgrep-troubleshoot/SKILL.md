---
name: tgrep-troubleshoot
description: "Diagnose stale, missing, or slow tgrep results, index failures, stuck refresh locks, and duplicate or missing hook runs. Use tgrep-setup for first-time setup or hook installation."
---

# tgrep troubleshoot

Skill marker: `artagon-tgrep/tgrep-troubleshoot/v1`.

Read [references/troubleshoot.md](references/troubleshoot.md) for full symptom
details and recovery steps.

## Procedure

1. Capture the failing command, exit code, and stderr.
2. Collect read-only evidence from the repo root:
   - `tgrep --version` and `tgrep status .`
   - The search with `--stats` before `--`
   - Installed APM packages (`apm list`) and active hook config for the client
3. Match one row:

| Symptom | Cause | Fix |
| --- | --- | --- |
| `warning: no index at <dir>/.tgrep` | Subdirectory without `--index-path` | `tgrep --index-path .tgrep [flags] -- 'PAT' <dir>` |
| `Hidden coverage: unavailable (queries scan)` | Incomplete or 1.0.8 index | `tgrep index .` |
| `Brute-force search completed` and slow | `--no-ignore`, `-u`, `-a`, `--binary`, or single file | Drop flag, or scope with `-g GLOB` or `-t TYPE` |
| Positive `-g` misses ignored file | Indexed globs respect `.gitignore` | Add `--no-index` or use `rtk rg -uu` |
| Exit 2 IO error naming a flag | Flag placed after `--` | Move flags before `--` |
| Output is `No index found` or `Index status for ...` | Subcommand pattern without `--` | Add `--` before pattern |
| Missing hit in recently edited file | Index lags edit or debounce window active | Confirm with `rtk rg`; refresh via `tgrep index .` |
| Stale server after tgrep upgrade | Older `tgrep serve` still running | Ask user to stop `tgrep serve`, then `tgrep index .` |
| `No index found` | Never indexed | `tgrep-setup`, with approval |
| Lock present for minutes | Refresh process died | Step 4 |
| Hook fires twice | Duplicate settings/plugin or manual hook alongside OpenAPM plugin | Remove duplicate entry (`apm uninstall` or remove manual hook with approval) |
| Hook never fires | Codex flag off, `.tgrep/` missing, or `tgrep` not on `PATH` | Check `tgrep status .`, `apm list`, and client hook config |

4. Stuck lock: check `.tgrep/.refresh.lock/owner` (`PID EPOCH TOKEN`). Verify
   with `kill -0 PID` and `ps -p PID -o comm=`. Remove the lock directory only
   after proving the recorded PID is dead, or run `tgrep index .` directly.
5. Re-verify with the original command.

Never delete `.tgrep/`, run `tgrep index --force .`, or edit client configs
without approval.

## Harmless invocation

Example: `tgrep-troubleshoot diagnose only; change nothing`.

Run `tgrep --version` and `tgrep status .`. Report `mutations=none`.

## Output contract

Return the symptom, proving evidence, applied or proposed fix with required
approval, and verification result.
