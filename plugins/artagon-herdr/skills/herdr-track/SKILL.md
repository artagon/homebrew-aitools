---
name: herdr-track
description: 'Use when inspecting Herdr swarm/session status, unanswered messages, transcripts, resume IDs, or identity=unproven after a server restart. Do not use for reading one agent''s answer (herdr-message), launching/closing agents, or server upgrade diagnosis.'
---

# Herdr track

Skill marker: `artagon-herdr/herdr-track/v1`.

Report what a swarm and its Herdr session look like right now, from the run
record and live Herdr state together.

Resolve `../../scripts/herdr-swarm.sh` relative to this physical SKILL.md.
Read [the tracking reference](references/tracking.md) for the fields.

## Procedure

1. `list` shows the swarms recorded for this project and their status.
2. `sessions` shows every Herdr session, whether it runs, and which swarms
   of this project use it. A swarm that was created inside a pane is shown
   under the session that owns its socket.
3. `status SWARM` shows each agent: state, identity, native session
   reference, and the last message id. Add `--json` for scripts.
   Two states need the operator. `blocked`: the agent shows a dialog that
   only the user answers, in Herdr. `unknown`: Herdr cannot classify the
   screen, so the user looks at the pane. `idle`, `working`, and `done` need
   nothing from the operator. Name the two groups apart in your report;
   "which agents wait on me" asks for the first group only.
4. `inbox SWARM [AGENT]` shows each message, its delivery status, and its
   answer. With an agent it lists the messages sent to that agent.
5. `snapshot SWARM` saves `status.json` and one transcript per proven agent
   in a new directory and prints its path. It reads a pane only after the
   terminal id check. An agent that is gone is skipped. Exit 3 means Herdr
   reports a recorded agent under another terminal id; that agent has no
   transcript in the snapshot.
   Report the path. Do not paste transcripts into the conversation unless
   the user asks: they can hold private output.

These commands type into no pane and close nothing.

## Read the identity column

`identity=ok` means the live pane has the recorded terminal id.
`identity=unproven` with `state=gone` means the pane no longer exists or was
replaced. `identity=unproven-rebindable` with `state=restored` means Herdr
restarted and resumed the same agent. Messaging and cleanup refuse an
unproven agent on purpose: after a restart a recorded id alone does not prove
which conversation sits in the pane.

## After a Herdr server restart

A restart gives restored panes new terminal ids, so every agent shows
`unproven` and `cleanup` exits 3. Do not work around the refusal with raw
`herdr` close commands on recorded ids.

1. Run `status SWARM` and `sessions` and report what is live.
2. Run `rebind SWARM --dry-run`. It lists the agents that kept their name,
   pane id, and native session id. Those can be rebound safely.
3. When the user agrees, run `rebind SWARM`. Exit 3 means some agents stayed
   unproven; name them.
4. For an agent that cannot be rebound, the user closes its pane in Herdr or
   keeps it. When nothing can be rebound and the user agrees, run
   `cleanup SWARM --forget`. It marks the record stopped and changes nothing
   in Herdr. The agents keep running. `spawn` refuses the swarm name while a
   live agent still has one of its agent names, so the name is free only
   after those panes are closed.

## Harmless invocation

Example: `herdr-track inspect the review swarm; change nothing`.

Run `status`, `inbox`, and `sessions`. Report `mutations=none`.

## Output contract

Return the swarm status and target session, one line per agent with state and
identity, the agents that need the operator (`blocked` or `unknown`), pending
or unanswered messages, the snapshot path when one was taken, and any proof
that is missing. When you ran only the read-only commands, say that nothing
was changed.
