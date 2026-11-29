# artagon-tgrep

Agent skills and zero-fork index refresh hooks for
[`tgrep`](https://github.com/microsoft/tgrep), a trigram-indexed regex search
with ripgrep-style flags.

## Install

```bash
brew install artagon/aitools/tgrep
apm install artagon/homebrew-aitools/plugins/artagon-tgrep
```

## Skills

| Skill | Use it to |
| --- | --- |
| [`tgrep-search`](skills/tgrep-search/SKILL.md) | Choose `tgrep` or another search tool, and run indexed searches with correct scoping |
| [`tgrep-setup`](skills/tgrep-setup/SKILL.md) | Install `tgrep`, build an index, inspect state, and activate OpenAPM refresh hooks |
| [`tgrep-troubleshoot`](skills/tgrep-troubleshoot/SKILL.md) | Fix stale results, slow full scans, `no index at` warnings, stuck locks, and hook issues |

## Verified behavior (`tgrep` 1.2.6+)

| Command | Index used | Observed |
| --- | --- | --- |
| `tgrep -F -- 'project::root' .` from repository root | yes | Trigram query plan (`AND(...)`) |
| `tgrep --index-path .tgrep -F -- 'project::root' <subdir>` | yes | Subtree scoped with root index |
| `tgrep -g 'src/**' -F -- 'project::root' .` | yes | Positive globs preserve ignore rules in indexed mode |
| `tgrep --iglob '*.SH' -F -- 'project::root' .` | yes | Case-insensitive glob filtering |
| `tgrep -F -- 'project::root' <subdir>` | no | Warns `no index at .../<subdir>/.tgrep` and scans |
| `tgrep --no-ignore -F -- 'project::root' .` | no | Full brute-force scan |
| `tgrep -c status <subdir>` | n/a | Runs `status` subcommand instead of search; always put `--` before pattern |

Exit codes: `0` match, `1` no match, `2` error.

## Hooks

`hooks/hooks.json` registers `hooks/tgrep-refresh-hook.sh` on `SessionStart`
and `PostToolUse` (`Edit|Write|Bash`). It exits 0 silently with zero external
forks on read-only tool calls or repositories without an existing `.tgrep/`
directory, and never creates a new index. Heavy status checks, debouncing,
locking, and `tgrep index` run inside a detached background worker.

Install for any supported harness via OpenAPM:

```bash
apm install artagon/homebrew-aitools/plugins/artagon-tgrep --target <claude|codex|copilot|cursor|gemini|opencode>
```

## License

MIT — see [`LICENSE`](LICENSE).
