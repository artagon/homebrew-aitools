# artagon-herdr

Herdr guidance, destructive-command guard hook, and shell front door for owned
agent swarms across Claude Code, Codex, Copilot, Cursor, Gemini CLI, and OpenCode.

[Herdr](https://herdr.dev) is a terminal workspace manager for coding agents.
This plugin provides:

- Eight skills covering Herdr setup, configuration, marketplace plugins, remote
  access, and owned swarms.
- `scripts/herdr-swarm.sh`, which launches agents in one Herdr workspace,
  delivers messages between them, tracks sessions, and cleans up only what it
  created.
- `hooks/herdr-guard.sh`, a zero-fork-fast-path `PreToolUse` hook that asks for
  confirmation before a Bash command stops or deletes a Herdr session/server,
  closes a pane/tab/workspace, or types into a pane.

## Install

```bash
apm install artagon/homebrew-aitools/plugins/artagon-herdr
```

## Skills

| Skill | Use it to |
| --- | --- |
| [`herdr-setup`](skills/herdr-setup/SKILL.md) | Check Herdr, sessions, and agent integrations |
| [`herdr-config`](skills/herdr-config/SKILL.md) | Change `config.toml` safely; verified keys |
| [`herdr-plugins`](skills/herdr-plugins/SKILL.md) | Review and install marketplace plugins, pinned |
| [`herdr-remote`](skills/herdr-remote/SKILL.md) | Reach Herdr over SSH; known limits |
| [`herdr-swarm`](skills/herdr-swarm/SKILL.md) | Launch and clean up a swarm |
| [`herdr-message`](skills/herdr-message/SKILL.md) | Send, ask, broadcast, and verify answers |
| [`herdr-peer`](skills/herdr-peer/SKILL.md) | Answer a swarm message as the recipient agent |
| [`herdr-track`](skills/herdr-track/SKILL.md) | Status, sessions, message log, transcripts, restart recovery |

## Guard Hook

`hooks/hooks.json` registers `hooks/herdr-guard.sh` on `PreToolUse` (`Bash`).
The script exits silently with zero external forks on non-`herdr` commands, and
requires confirmation when a command runs any of:

| Verbs | Why it asks |
| --- | --- |
| `server stop`, `session stop`, `session delete` | Ends every agent and pane in it |
| `pane close`, `tab close`, `workspace close` | Can close your own work; swarm panes close with `herdr-swarm.sh cleanup` |
| `pane send-keys`, `pane send-text`, `pane run`, `agent send-keys`, `agent prompt` | Types into a pane and can answer an agent's dialog; swarm agents get messages with `herdr-swarm.sh send` |

It detects `herdr` behind variable assignments, `env`, `sudo`, `rtk`, `rtk proxy`,
compound commands, and `\uXXXX` JSON escapes, and adapts verdicts across Claude
Code, Copilot, Cursor (`ask`), Codex (`deny` fallback when `turn_id` is present),
and Gemini CLI (`BeforeTool` `ask`). It fails open when `jq` is missing.

## Front door

```bash
./scripts/herdr-swarm.sh --herdr-session swarm doctor --agents claude=2,codex=1
./scripts/herdr-swarm.sh --herdr-session swarm spawn review --agents claude=2,codex=1
./scripts/herdr-swarm.sh status review
./scripts/herdr-swarm.sh ask review claude-1 --file task.md --timeout 600000
./scripts/herdr-swarm.sh cleanup review --dry-run
./scripts/herdr-swarm.sh cleanup review
```

Outside a Herdr pane, `spawn` and `doctor` require `--herdr-session NAME`. Later
commands read the session from the run record under `<project>/.herdr-swarm/`.
See [`skills/herdr-swarm/references/front-door.md`](skills/herdr-swarm/references/front-door.md)
for every command, agents spec, state layout, and exit code.

## Safety rules of the front door

- Creates its own workspace and never uses the caller's or the focused pane.
- Verifies recorded pane and terminal IDs before typing into, reading, or closing
  a pane.
- Never sends raw keys, stops/deletes sessions/servers, or edits agent config.
- Cleanup closes only panes proven by the run record.

Run swarms in a dedicated Herdr session that holds none of your own panes; use an
OS sandbox when you need a real isolation boundary.

## Requirements

`bash` 3.2 or later, `jq`, and `herdr` 0.9.0 or later.

## License

MIT — see [`LICENSE`](LICENSE).
