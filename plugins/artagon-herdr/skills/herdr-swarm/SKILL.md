---
name: herdr-swarm
description: 'Use when launching, previewing, or closing coding agent swarms through herdr-swarm.sh, including a spawn blocked by an approval or trust dialog. Do not use for NTM/CAO, manually operated panes, messaging agents, or Herdr installation checks.'
---

# Herdr swarm

Skill marker: `artagon-herdr/herdr-swarm/v1`.

Launch a set of named agents in one Herdr workspace that the front door owns,
and remove it again without touching anything else.

Resolve `../../scripts/herdr-swarm.sh` relative to this physical SKILL.md.
Never use a script from a parent checkout or from PATH. Read
[the front door reference](references/front-door.md) before the first command.

## Why the rules are strict

A Herdr session has one socket and no caller check. Any command that falls
through to the default session can create, type into, or close the operator's
own panes. The front door therefore needs an explicit session outside a pane,
creates its own workspace, and records every pane it creates. That record is
the only proof of ownership, so cleanup can be safe.

These rules prevent mistakes. They are not isolation: an agent in a swarm can
still run `herdr` against any session of the same user.

## Procedure

1. Run `doctor --agents SPEC`. It is read-only. Stop on a `fail` line and
   report it.
2. Select the session. Inside a Herdr pane the inherited session is used.
   Outside a pane pass `--herdr-session NAME`. Use `default` only when the
   user names it: that is the operator's own session.
3. A named session must already run. If `doctor` reports
   `server_not_running`, or no session was started yet, give the operator
   the command to start it: `herdr --session NAME` in a terminal of their
   own, or `herdr --session NAME server` with no window. A session and its
   server belong to the operator: do not start, stop, or delete one
   yourself, and do not list the start command among the commands that you
   run. Run `spawn` only once the session runs; until then, show the full
   `spawn` command that you will use.
4. Spawn: `spawn SWARM --agents KIND=COUNT[:MODEL][@EFFORT],...`. The default
   layout gives each agent its own tab. Use `--layout tiled` for four agents
   or fewer when the user wants them side by side.
5. Know what `spawn` tells the agents. Each agent gets one briefing: its
   name, its peers, and how swarm messages work. A claude agent loads it at
   launch as an instruction file. Other kinds get it as a typed notice. The
   front door sees that the notice turn ended, not that the agent accepted
   it, so such an agent may refuse a message from a peer or answer it as
   plain text. Say both facts, kind by kind, before a launch whose agents
   must message each other. Pass `--no-brief` only when the user wants
   agents with no swarm instructions.
6. Read the result. `status=running` means every agent is ready, and
   `briefed=N` counts the briefed agents. Exit 7 means one of: an agent is
   `blocked` or `failed` (`status=partial`), an agent was not briefed, or an
   agent that got a notice was not seen to finish that turn. Read the
   warnings; they name the agent and the reason.
7. A blocked agent waits on its own dialog (folder trust, login, hook
   review). A directory that the agent CLI has not seen before usually stops
   at a trust dialog. Tell the user which agent and stop. Never answer a
   dialog and never add a flag that skips approvals.
   An agent CLI that asks before each command (Kimi) stops at its own prompt
   for every `reply` and `tell`. `permission-rule kimi` prints a rule for the
   agent's own configuration, with comments that say what it covers and what
   it does not. Show the whole output to the user and let the user decide and
   add it. Do not edit an agent's configuration yourself.
8. To end the swarm, run `cleanup SWARM --dry-run`, show the plan, then run
   `cleanup SWARM` after the user agrees. Cleanup closes each proven pane and
   never the workspace as a whole. Exit 5 means an agent is still active or
   its state is not known; pass `--force` only when the user accepts losing
   that turn. Exit 3 means ownership cannot be proven; follow the tracking
   skill.

## Harmless invocation

Example: `herdr-swarm preview claude=2,codex=1 for this repository; do not launch`.

Treat `inspect` and `preview` as skill modes. Run `doctor --agents SPEC`,
state the session rule that applies, list the agent names the spec produces
(`SWARM-KIND-N`), show the full `spawn` command that a launch would use, and
report `mutations=none`. Do not run `spawn`: a plan or a preview shows the
command, so the user can read it before anything starts.

## Output contract

Return the session target, the swarm name and run id, each agent with its
kind, pane id, and status, the record path, and every unresolved gate
(blocked or failed agents). For cleanup return what was removed, what was
preserved, and the exit code. A preview reports `mutations=none`.
