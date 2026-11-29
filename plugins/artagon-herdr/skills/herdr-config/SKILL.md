---
name: herdr-config
description: 'Use when reading or changing Herdr config.toml: keybindings, plugin actions, popups, notifications, session restore, pane tuning, or reload failures. Do not use for plugin installation, remote hosts, swarm operations, or tmux/terminal configuration.'
---

# Herdr config

Skill marker: `artagon-herdr/herdr-config/v1`.

Change `~/.config/herdr/config.toml` without breaking a running Herdr, and
know which settings matter.

Read [the config reference](references/config.md) for the verified keys.

## Why a candidate file first

Herdr falls back to defaults for a section it cannot parse. A bad edit to the
live file can silently drop the user's key bindings in a session full of
running agents. A candidate copy, checked before it replaces the live file,
removes that risk.

## Procedure

1. Read the live file and print the reference: `herdr --default-config`.
   Key names come from the installed version, not from a blog post or an
   older guide.
2. Write the full candidate to a scratch path, outside the config directory.
   Keep every existing key and comment. Change only what the user asked for.
3. Validate the candidate: `HERDR_CONFIG_PATH=<candidate> herdr config check`.
   It reports unknown sections, invalid values, invalid key strings, and
   duplicate bindings. Fix every finding. `config: ok` is required.
4. Back up the live file next to it with a dated name, then copy the
   candidate over it.
5. Run `herdr config check` on the live file, then `herdr server reload-config`.
6. Read the reload result. A `status` of `partial` lists keys that need a
   server restart in `diagnostics` (observed for
   `session.startup_per_agent_delay_ms`). Upstream Herdr documentation names `applied` as
   the status of a complete reload; that value was not observed here, so
   treat a result with no diagnostics as complete. Report the keys; do not
   restart the server yourself, because a restart ends every pane process.
7. Tell the user that an attached client picks up key and UI changes with
   `prefix+shift+r` or on the next attach.

## Choosing settings

- Add to the defaults instead of replacing them. A second prefix keeps the
  user's habits; a new prefix breaks them.
- A prefix-free chord such as `ctrl+alt+h` is taken by Herdr before the pane
  sees it. Say what the pane loses.
- Check a key against the defaults before you bind it. `prefix+b` is
  `toggle_sidebar`.
- Leave `experimental.pane_history` off: it writes pane output, including
  any printed secret, to disk.

## Harmless invocation

Example: `herdr-config preview a second prefix and terminal notifications; do not apply`.

Write the candidate, run `config check` on it, show the diff against the live
file, and report `mutations=none`.

## Output contract

Return the keys changed with old and new values, the backup path, the
`config check` result, the reload status with diagnostics, and any key that
waits for a server restart.
