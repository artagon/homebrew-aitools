---
name: herdr-message
description: 'Use when sending tasks, questions, or stop requests to Herdr swarm agents, waiting for one message''s completion, or reading one agent''s answer. Do not use for launching agents, swarm/session overviews, or incoming herdr-swarm envelopes (herdr-peer).'
---

# Herdr message

Skill marker: `artagon-herdr/herdr-message/v1`.

Deliver a message to a swarm agent and find out, with evidence, whether the
agent finished it.

Resolve `../../scripts/herdr-swarm.sh` relative to this physical SKILL.md.
Read [the messaging reference](references/messaging.md) before the first send.
The command table is in
[the front door reference](references/front-door.md).

## Why submission is not completion

Herdr reports the state of an agent, not the state of a turn. `idle` can
belong to an earlier turn, and `unknown` proves nothing. So the front door
keeps three facts apart: the prompt was submitted, the agent settled, and the
agent answered this message. Only the third one is completion.

## Procedure

1. Check the target with `status SWARM`. The agent must show `identity=ok`.
2. Prepare the message. Put a long task in a file. Send only content the user
   approved. Never put a credential in a message: bodies are stored on disk
   and typed into another model's context. Do not join DONE, BLOCKED, or
   CHANGES to a message id with a colon in the text; the front door refuses
   that with exit 64, because an echoed prompt could then read as an answer.
3. Preview with `send SWARM AGENT --file PATH --dry-run`. It prints the exact
   prompt and changes nothing.
4. Send. Use `ask` when the user wants the answer now: it sends, waits, and
   exits 0 only with a DONE or CHANGES answer. Use `send` to hand off work
   and return. Use `broadcast` for every agent or one `--kind`. Each one
   prints `message=ID nonce=NONCE` for a delivery. Keep the id: `wait
   --message` needs it, and your report names it.
5. Read the exit code:
   - 4: the agent is blocked on a dialog. Nothing was typed. Tell the user to
     answer the dialog in Herdr.
   - 5: the agent is working or its state is unknown. Nothing was typed. Wait
     with `wait SWARM AGENT`, then send. Use `--allow-busy` only on request.
   - 6: the delivery is unconfirmed, or the agent settled with no answer.
     Run `read SWARM AGENT` first. Do not send the same message again until
     you know what the agent did with it.
6. Check the answer with `wait SWARM AGENT --message MSG`. It reports the
   evidence: `reply-file by=NAME` (a written answer, and who ran `reply`) or
   `completion-line` (the agent wrote the completion line on a line of its
   own). Then verify the work itself: an agent's own DONE is a claim, not
   proof.
7. When an agent answers a question and does not follow the reply contract,
   it may not have taken the message as a request. Check `status SWARM` and
   the briefing file of that agent (see the front door reference, "The
   briefing"). Report it; do not send the message again and again.

## Harmless invocation

Example: `herdr-message preview a review prompt for review-codex-1; do not deliver`.

Run `send ... --dry-run` and report the message id, sender, recipient, the
agent state, and `mutations=none`. Do not deliver.

## Output contract

Return the message id and nonce, sender and recipient, the delivery status
(`submitted`, `settled`, `stalled`, `timeout`, `rejected_blocked`), the answer
with its evidence type or `completion=unverified`, and the reply file path
when one exists.

Say whether the work itself was checked. A DONE is the agent's own claim.
Until a test, a diff, or the file confirms it, report it as a claim and name
the check that is still open. Say this also in a plan, before anything is
sent: the user who asks "tell me when it has finished" wants finished work,
not a finished turn.
