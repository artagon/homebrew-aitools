---
name: herdr-remote
description: 'Use when connecting to or operating Herdr on another host through SSH or herdr --remote, including saved machines, remote server persistence, clipboard limits, and access from another device. Do not use for local swarms or SSH/tmux/mosh issues unrelated to Herdr.'
---

# Herdr remote

Skill marker: `artagon-herdr/herdr-remote/v1`.

Help the user reach a Herdr server on another host and avoid the known traps.

Read [the remote reference](references/remote.md) before you advise. Most of
it comes from the Herdr documentation and issue tracker, not from a test on
this workstation. Say so when you rely on it, and check the installed CLI
with `herdr machine --help` first.

## Procedure

1. Ask what the user wants: look at a remote session, drive remote agents
   from scripts, or reach agents from a phone. Pick the path from the table
   in the reference.
2. Check the local state. `herdr machine list --json` and
   `herdr machine status --json` are read-only and never ask for a password.
3. Review the SSH host entry with the user before a machine is added. The
   alias that Herdr uses must not carry port forwards, and it needs real
   host-key checking. The reference explains why.
4. Add, rename, enable, disable, or remove a machine only when the user asks.
   `herdr machine add` prepares the remote server and can offer to replace an
   incompatible one; never accept that for the user, because it ends the
   remote panes.
5. `herdr machine reconnect` needs the user's SSH authentication in their own
   terminal. Give them the command; do not run it.
6. Agents, credentials, integrations, and plugins live on the remote host.
   Install integrations there, and log each agent in there.
7. State the limit plainly: the swarm front door in this plugin targets local
   sessions only. For remote agents use `herdr --machine LABEL ...` by hand
   after you confirm that flag in the installed CLI.

## Harmless invocation

Example: `herdr-remote inspect my saved machines; change nothing`.

Run `herdr machine list --json` and `herdr machine status --json`. Report
`mutations=none`.

## Output contract

Return the chosen connection path and why, the SSH entry changes you
recommend, each command for the user to run with the host it runs on, which
statements were verified locally and which come from documentation, and the
known issues that apply.
