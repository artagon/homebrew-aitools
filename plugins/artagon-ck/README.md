# artagon-ck

Agent skills and opt-in session warm-up hook for [ck](https://github.com/BeaconBay/ck) 0.8.1:
local semantic, hybrid, lexical, and regex code search across Claude Code, Codex,
Copilot, Cursor, Gemini CLI, and OpenCode.

## Install

```bash
brew install artagon/aitools/ck
apm install artagon/homebrew-aitools/plugins/artagon-ck
```

## Requirements

- `ck` 0.8.1 (`brew install artagon/aitools/ck`). The Intel macOS build has no
  embeddings (lexical and regex only); Linux needs glibc 2.39 or newer.
- `jq` for `ck-doctor.sh` and the opt-in warm-up hook.

## Skills

| Skill | Use |
| --- | --- |
| [`ck-search`](skills/ck-search/SKILL.md) | Search by concept, then confirm hits in source |
| [`ck-setup`](skills/ck-setup/SKILL.md) | Install, index, `.ckignore`, model hashes, MCP |
| [`ck-troubleshoot`](skills/ck-troubleshoot/SKILL.md) | Random scores, missing index, model download, glibc |

## Doctor

```bash
bash skills/ck-setup/scripts/ck-doctor.sh .
```

Read-only: version, embedding probe, lanes, model cache, index status, and warm-up
state. Exit 69 means `ck` is missing.

## Optional session warm-up hook

`hooks/hooks.json` wires `hooks/ck-warmup-hook.sh` on `SessionStart`. It exits
immediately with zero external forks unless `ARTAGON_CK_WARMUP=1` and an existing
index directory (`.ck/` or `CK_INDEX_DIR`) are present. All heavy probes,
debounce, locking, and `ck --index` run in a detached background worker.

Read [the setup reference](skills/ck-setup/references/setup.md#optional-session-warm-up)
before enabling: a missing configured model can still download. Warm-up
diagnostics are available in `ck-doctor.sh`; see
[safe recovery](skills/ck-setup/references/setup.md#inspecting-warm-up-state-and-recovering-a-blocked-guard)
for crash-left guards.

## License

MIT — see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE).
