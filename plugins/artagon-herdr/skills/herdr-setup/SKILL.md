---
name: herdr-setup
description: 'Use when installing or diagnosing Herdr readiness for agents, integrations, dedicated swarm sessions, terminal compatibility, or server restart needs. Do not use for config edits, marketplace plugins, remote machines, or launching swarms.'
---

# Herdr setup

Skill marker: `artagon-herdr/herdr-setup/v1`.

Establish that Herdr, a session, and the agent integrations are ready, and
say exactly what is missing when they are not.

Resolve `../../scripts/herdr-swarm.sh` relative to this physical SKILL.md.
Read [the setup reference](references/setup.md) for commands and facts.

## Procedure

1. Learn the installed CLI. `herdr --version`, then `herdr --help`. The
   installed binary is the authority for syntax; documentation can describe
   another version. Never run bare `herdr` to explore: it opens the terminal
   UI.
2. Run the front door check: `herdr-swarm.sh doctor --agents SPEC` with the
   kinds the user wants, for example `claude=1,codex=1`. Add
   `--herdr-session NAME` to check one session. It is read-only.
3. Read the result line by line:
   - `fail jq` or `fail herdr`: the tool is missing or older than 0.9.0.
   - `fail target ... server_not_running`: the named session has no server.
     Give the user the start command from the reference. Do not start it.
   - `fail agent KIND`: that agent's executable is not on PATH.
   - `warn integration`: the Herdr integration for that kind is missing or
     outdated. Without it Herdr still runs the agent, but it cannot resume
     the conversation after a restart and state detection is weaker.
4. Check sessions with `herdr session list --json` and integrations with
   `herdr integration status`.
5. Install an integration only when the user asks, one target at a time:
   `herdr integration install TARGET`. It writes a hook into that agent's own
   configuration directory, so say which directory before you run it.
6. Report what is ready and what the user must do. Never stop or delete a
   session, and never stop a server: that ends every agent in it.

## Harmless invocation

Example: `herdr-setup inspect; list what is ready and change nothing`.

Run `doctor`, `herdr session list --json`, and `herdr integration status`.
Report `mutations=none`.

## Output contract

Return the herdr version, each session with its running state, each requested
agent kind with executable and integration status, the first blocking problem
with the exact command that fixes it, and who must run that command.
