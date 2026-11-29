# Setup reference

Guide marker: `artagon-herdr/setup/v1`. Verified against Herdr 0.9.3 on macOS
on 2026-10-11, unless a line says otherwise.

## What Herdr is

Herdr is a terminal workspace manager for coding agents. A persistent server
owns workspaces, tabs, and panes. Each agent runs in a real terminal pane.
Herdr detects whether an agent is `idle`, `working`, `blocked`, `done`, or
`unknown`, and exposes the same control surface as a CLI and a local JSON
socket. It ships no MCP server.

## Read-only checks

```bash
herdr --version
herdr status                    # client and server versions, protocol, socket
herdr session list --json       # every session and whether it runs
herdr integration status        # one line per agent integration
herdr config check              # validate config.toml
herdr plugin list               # installed marketplace plugins
```

`herdr status --json` must show `"endpoint_compatible": true` and
`"restart_needed": false` under `server` (observed fields; the plain
`herdr status` prints the same facts as text).

## Sessions

- The default session socket is `~/.config/herdr/herdr.sock`. A named session
  uses `~/.config/herdr/sessions/NAME/herdr.sock`.
- Herdr picks a session in this order: the CLI option `--session NAME`,
  `HERDR_SOCKET_PATH`, `HERDR_SESSION`, then the default session.
- A command against a session with no server fails with
  `server_not_running`.
- Start a named session in a terminal with `herdr --session NAME`. Start it
  without a terminal with `herdr --session NAME server`. Stop it with
  `herdr session stop NAME`; that ends every pane in it.
- `herdr session list --json` gives each session's `socket_path`.
  `herdr --session default` selects the default socket (observed).
- Use a named session for swarms. It keeps the swarm front door, and your own
  mistakes, away from the panes you work in. It is not isolation: sockets
  belong to the user, and `--session NAME` is a global option, so an agent in
  one session can still run `herdr` against another. Isolation needs an
  operating-system sandbox or another user.

On macOS, a server that starts outside the login session may not reach the
Keychain (Herdr issue 966 reports this for a server started over SSH). Start
the server from a normal terminal window when agents log in through the
Keychain. This was not tested here for a background job.

## Integrations

`herdr integration install TARGET` writes a small hook into the agent's own
configuration directory. Targets in 0.9.3: pi, omp, claude, codex, copilot,
devin, droid, kimi, opencode, kilo, hermes, qodercli, qwen, cursor,
mastracode, antigravity-cli, grok, letta.

- The hook reports the agent's native session id. Herdr uses it to resume the
  conversation after a server restart.
- The agent kind for `agy` is the integration target `antigravity-cli`.
- `herdr agent start --kind` accepts more kinds than have an integration
  (for example gemini). Such an agent runs, but is not resumed.
- The hooks act only inside a Herdr pane (`HERDR_ENV=1`).

## Inside a pane

Herdr sets `HERDR_ENV=1`, `HERDR_PANE_ID`, `HERDR_TAB_ID`,
`HERDR_WORKSPACE_ID`, `HERDR_SOCKET_PATH`, `HERDR_SESSION`, and
`HERDR_BIN_PATH` in a pane (observed in a named session). A script uses these
to know that it runs inside Herdr and which pane it is. A pane id such as
`w1:p1` exists on every server, so a script that must know its server compares
the socket path too. `--env KEY=VALUE` on `workspace create`, `tab create`,
and `pane split` adds a variable to the new pane.

An agent CLI that sees a directory for the first time may stop at its own
folder-trust dialog (observed with Claude Code in a new directory, and with
Agy in a subdirectory of a project that it already trusted). Herdr then
reports the agent as `blocked`. The user answers that dialog.

An agent CLI that is not logged in may start and then take no turn (observed
with Kimi: "OAuth provider requires login"; `kimi -p` failed the same way
outside Herdr). Logging in is the user's step. After `kimi login` the same
agent worked.

An agent CLI that asks before it runs a command shows its own prompt when it
wants to run a swarm command (observed with Kimi in its mode `manual`). Herdr
reports the agent as `blocked` until the user answers. To end these prompts
for the confined swarm messaging commands only, run `herdr-swarm.sh
permission-rule kimi` and add the printed rule to `~/.kimi-code/config.toml`.
That is a permission, so it is your step: the front door only prints the
rule. Run `kimi doctor` afterwards to check the file.

Read the front door reference first, section "A permission rule for an agent
that asks". Two facts about Kimi Code's rule matching, read in its source and
checked with its glob library, matter for every allow rule that you keep
there, not only for this one:

- A rule is matched against the whole command line. A rule that ends in `*`
  also matches a second command chained after the first.
- A command that starts with `./` is matched like the same command without
  it, so an executable file of that name below the agent's working directory
  is approved too.

A third fact was observed, in the mode `manual`: Kimi wrote files in its
working tree with no prompt. So a rule that allows a script of that tree
allows whatever the agent writes into that script. `permission-rule` prints
no rule when the front door lies in a tree where the agents work.

The commands that an agent runs may not see the pane variables. Observed with
Codex 0.162.1: a `codex` that starts with no argument hands its commands to a
shared app-server daemon (`codex app-server ... --managed-daemon`), so they
held no `HERDR_*` variable. `spawn` passes a codex agent its pane variables as
session-only launch settings; started that way it ran its own Codex server.
The commands of Claude, Grok, Agy, and Kimi agents inherit the pane
variables.

## Terminal notes

Observed with Ghostty 1.3.1 on macOS and a U.S. keyboard layout:

- Kitty graphics work, and Herdr enables them by default (`terminal.kitty_graphics`).
- Option acts as Alt by default on the U.S. layouts, so `alt` chords work.
  Another layout needs `macos-option-as-alt = true` in the Ghostty config.
- `ui.toast.delivery = "terminal"` shows Herdr notifications as Ghostty
  desktop notifications.
- No default Ghostty key binding uses `ctrl+b`, `ctrl+space`, or `ctrl+alt`.

Inside tmux, Herdr cannot pass images through (Herdr issue 5116). Do not nest
Herdr in tmux when a plugin needs images.

## Activating this plugin

Install via OpenAPM (`apm install artagon/homebrew-aitools/plugins/artagon-herdr`)
or load locally with your harness:

| CLI | Local or APM activation |
| --- | --- |
| Claude Code | `apm install artagon/homebrew-aitools/plugins/artagon-herdr --target claude` or `claude --plugin-dir "$PWD/plugins/artagon-herdr"` |
| Codex CLI | `apm install artagon/homebrew-aitools/plugins/artagon-herdr --target codex` |
| Copilot / Cursor / Gemini / OpenCode | `apm install artagon/homebrew-aitools/plugins/artagon-herdr --target <target>` |

A persistent install writes provider-managed state. Ask before you run one.
