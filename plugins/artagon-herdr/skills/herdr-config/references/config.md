# Config reference

Guide marker: `artagon-herdr/config/v1`. Keys verified against
`herdr --default-config` for Herdr 0.9.3. Lines marked "(docs)" come from the
Herdr documentation and were not tested here.

## Contents

- Files and commands
- A working baseline
- Keys by section
- Key bindings
- Who owns a setting
- Settings to leave off

## Files and commands

| Item | Value |
| --- | --- |
| Config file | `~/.config/herdr/config.toml` (`HERDR_CONFIG_PATH` overrides it) |
| Print defaults | `herdr --default-config` |
| Validate | `herdr config check` |
| Apply | `herdr server reload-config`, or `prefix+shift+r` in a client |
| Reset keys | `herdr config reset-keys` (backs up the file first) |

`herdr config check` exits 1 and prints one line per problem:

```text
unknown config section [no_such_section]; ignoring section
invalid keybinding: keys.prefix = "not-a-key+++"; ignoring prefix
prefix+h: kept keys.focus_pane_left, disabled keys.split_vertical
```

## A working baseline

Every key below passed `config check` and a live reload on 0.9.3.

```toml
[server]
headless_cols = 200          # default 120; size when no client is attached
headless_rows = 60           # default 40

[session]
startup_per_agent_delay_ms = 250   # default 100; needs a server restart

[keys]
prefix = ["ctrl+b", "ctrl+space"]  # keep the default, add a second prefix
focus_agent = "prefix+alt+1..9"
switch_workspace = "prefix+shift+1..9"
clear_pane = "prefix+ctrl+k"
last_pane = "prefix+;"
resize_pane_left = "ctrl+shift+alt+left"
resize_pane_down = "ctrl+shift+alt+down"
resize_pane_up = "ctrl+shift+alt+up"
resize_pane_right = "ctrl+shift+alt+right"

[[keys.command]]
key = "prefix+t"
type = "popup"
command = "exec \"${SHELL:-sh}\""
width = "80%"
height = "80%"
description = "scratch shell"

[ui]
status_indicators = "symbols"      # distinct glyphs per agent state
agent_panel_sort = "priority"      # attention queue instead of by space
show_agent_labels_on_pane_borders = true
window_title = "{hostname}: {workspace} · {terminal_title}"
right_click_passthrough_modifier = "alt"

[ui.toast]
delivery = "terminal"              # off | herdr | terminal | system
```

A wide headless size matters for swarms: a script that reads a pane with no
client attached gets lines wrapped at the headless width.

## Keys by section

| Section | Keys worth knowing |
| --- | --- |
| top level | `onboarding` |
| `[theme]` | `name`, `auto_switch`, `dark_name`, `light_name`, `[theme.custom]` |
| `[terminal]` | `default_shell`, `shell_mode` (auto, login, non_login), `new_cwd`, `kitty_graphics` (default true) |
| `[update]` | `channel`, `version_check`, `manifest_check` |
| `[keys]` | `prefix` (string or list), one key per action, `[[keys.command]]` |
| `[server]` | `headless_cols`, `headless_rows` |
| `[worktrees]` | `directory` (default `~/.herdr/worktrees`) |
| `[ui]` | sidebar width keys, `mouse_capture`, `copy_on_select`, `pane_borders`, `pane_scrollbars`, `tab_bar_position`, `tab_bar_right`, `window_title`, `agent_panel_sort`, `status_indicators` |
| `[ui.sidebar.agents]` | `rows`, `rows_by_agent`; custom `$tokens` from pane metadata |
| `[ui.toast]` | `delivery`, `delay_seconds` |
| `[ui.sound]` | `enabled`, sound paths, per-agent `[ui.sound.agents]` |
| `[session]` | `resume_agents_on_restore` (default true), `startup_per_agent_delay_ms` |
| `[remote]` | `manage_ssh_config` (default true) |
| `[experimental]` | `allow_nested`, `pane_history`, input-method keys |
| `[advanced]` | `scrollback_limit_bytes` (default 10000000 for each pane) |

## Key bindings

- `prefix+KEY` needs the prefix. A chord without `prefix+` is direct and is
  taken before the pane sees it.
- A binding accepts one string or a list of strings.
- Indexed bindings use a range: `prefix+1..9`.
- Custom commands use `[[keys.command]]` with `type`: `shell` (detached),
  `pane` (temporary pane), `popup` (modal terminal), or `plugin_action`.
- A plugin action is bound by its qualified id, `PLUGIN_ID.ACTION_ID`. List
  the ids with `herdr plugin action list`.

```toml
[[keys.command]]
key = "prefix+alt+r"
type = "plugin_action"
command = "persiyanov.reviewr.toggle"
description = "reviewr: toggle review pane"
```

Default bindings that a new key must not take: `prefix+b` (toggle sidebar),
`prefix+c` (new tab), `prefix+n`/`prefix+p` (next and previous tab),
`prefix+v` and `prefix+minus` (splits), `prefix+x` (close pane), `prefix+z`
(zoom), `prefix+r` (resize mode), `prefix+s` (settings), `prefix+q` (detach),
`prefix+w` (workspace picker), `prefix+g` (go to), `prefix+e` (edit
scrollback), `prefix+h/j/k/l` (focus), `prefix+1..9` (switch tab).

## Who owns a setting

(docs) With `herdr --remote` or a saved machine, the client and the server
each read their own config file:

| Owner | Settings |
| --- | --- |
| Client | `[theme]`, `[ui]`, `keys.*`, sound, toast delivery |
| Server | `[terminal]`, `[worktrees]`, `[session]`, `[server]`, `[advanced]`, integrations, plugins, `[[keys.command]]` commands |
| Both | `terminal.kitty_graphics`: the server parses, the client draws |

This explains "I reloaded and nothing changed": the key belongs to the other
side, or it needs a restart.

## Settings to leave off

- `experimental.pane_history = true` writes pane output to
  `session-history.json` in plain text.
- `experimental.allow_nested = true` lets Herdr start inside a Herdr pane;
  the outer session takes the prefix first.
- Do not live-handoff a server that systemd supervises (docs: Herdr issue
  4972 reports that the new server and every pane are killed).
