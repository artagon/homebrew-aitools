# Tracking reference

Guide marker: `artagon-herdr/tracking/v1`. Verified against Herdr 0.9.3.

## What is tracked

| Source | Read with | Holds |
| --- | --- | --- |
| Run record | `status`, `list` | Target session and socket, workspace id, agents, pane and terminal ids, how each agent was briefed |
| Live agents | `status` | State, completion counter, native session reference |
| Message log | `inbox` | Every message event and answer of the current run |
| Herdr sessions | `sessions` | Session names, running or not, which swarms of this project use them |
| Transcripts | `snapshot` | Recent output of each proven agent |
| Briefings | `briefings/AGENT.md` | The text an agent loaded at launch |

`sessions` matches a swarm to a session by the session name, or by the socket
path for a swarm that was created inside a pane.

`snapshot` reads a pane only after the terminal id check, and by its pane id.
An agent that is gone is skipped. A recorded pane with another terminal id is
skipped too, and the command exits 3.

## `status --json` fields

```json
{
  "swarm": "review",
  "run_id": "run-20261012T001301Z-ff143204",
  "status": "running",
  "target": {"mode": "session", "name": "swarm", "socket": "/…/sessions/swarm/herdr.sock"},
  "workspace_id": "w3",
  "server_reachable": true,
  "agents": [
    {
      "name": "review-claude-1",
      "kind": "claude",
      "pane_id": "w3:p1",
      "recorded_status": "ready",
      "live": true,
      "state": "idle",
      "completion_seq": 3,
      "agent_session": {"agent": "claude", "kind": "id", "value": "…"},
      "last_message_id": "m20261012T001629Z-aa66f6f2"
    }
  ]
}
```

- `status`: `spawning`, `running`, `partial` (an agent was blocked or failed
  at start), or `stopped`.
- `live`: the recorded pane holds an agent with the recorded terminal id now.
  `false` means the identity is unproven.
- `state`: Herdr's `idle`, `working`, `blocked`, `done`, or `unknown`;
  `restored` when the pane holds the same agent with a new terminal id;
  `gone` when it does not; `unreachable` when the server did not answer.
  Observed once after finished turns: one agent showed `done`, and the agent
  in the focused pane showed `idle`.
- `completion_seq`: a counter that Herdr raises as the agent changes state
  (observed: it rose by more than one for one turn). A higher value after a
  send means something happened. It does not say which turn ended.
- `agent_session`: the agent's own session reference, reported by the Herdr
  integration. Herdr uses it to resume the conversation after a restart.
  Agents without an integration show none.
- `briefing`: how the agent got its briefing. `launch`: an instruction file
  at start. `notice`: a typed notice. `none`: no briefing. `launch-unverified`:
  a launch briefing before a `rebind`; whether the resumed agent loaded it
  again is not known. The plain `status` line shows it as `briefing=`.
- `sender_identity`: how the front door can name this agent as a sender.
  `pane`: its commands inherit the pane variables. `launch`: a codex agent
  that got them as launch settings. `none`: they could not be passed, so the
  agent sends as `operator`. `launch-unverified`: a `launch` agent after a
  `rebind`; Herdr resumes it without those settings. `unknown`: a record from
  before this field. The plain `status` line shows it as `sender=`.

## The message log

`messages.jsonl` is append-only. Each line is one event:

| Event | Meaning |
| --- | --- |
| `queued` | The message was written and is about to be delivered |
| `submitted` | Herdr accepted the prompt |
| `settled` | A waited send saw the agent settle |
| `stalled`, `timeout` | The delivery is unconfirmed |
| `rejected_blocked`, `failed` | Herdr refused or failed the prompt |
| `delivered` | A message to `operator` was stored and Herdr showed a notification |
| `logged` | A message to `operator` was stored; no notification was shown |
| `reply` | A written answer was recorded. `by` names who ran `reply`: the recipient, or `operator` |
| `completed` | `wait --message` found the completion line |

`inbox` shows the first event's sender, recipient, and subject, the latest
delivery event, and the latest answer. `inbox SWARM` lists every message.
`inbox SWARM AGENT` lists the messages sent to that agent, so the answer to a
message appears in the swarm view and in the recipient's view. The sender
gets a notice when it was ready for input.

A new run of a swarm name starts with an empty log. The last run's record and
messages move to `history/`.

## States that need the operator

| State | Meaning | Who acts |
| --- | --- | --- |
| `blocked` | The agent shows an approval or question dialog | The user, in Herdr |
| `unknown` | Herdr cannot classify the screen | The user looks at the pane. `herdr agent explain TARGET` explains the detection state (from the CLI help; not run here) |
| `gone` | The pane was closed or replaced | See restart handling |
| `partial` swarm | An agent did not start cleanly | The user fixes the dialog or runs cleanup |

## Restart handling

Observed on Herdr 0.9.3 with a Claude agent: after a server restart the
workspace id, the pane id, the agent name, and the native session id stay the
same, and the pane gets a new terminal id. Herdr resumes the agent when it has
a conversation to resume; an agent that never received a prompt did not come
back.

Because the terminal id changed, the record proves nothing until it is
rebound:

- `send`, `wait`, and `read` exit 3 for those agents;
- `cleanup` exits 3 and removes nothing;
- `status` shows `state=restored identity=unproven-rebindable` for an agent
  that can be rebound, and `state=gone identity=unproven` for the others.

`rebind SWARM` accepts an agent only when a live agent has the recorded name,
the recorded pane id, and the recorded native session id. It then stores the
new terminal id. Preview with `rebind SWARM --dry-run`. Exit 3 means at least
one agent stayed unproven:

- an agent with no native session reference (no Herdr integration);
- an agent that Herdr did not resume;
- a pane that now hosts a different conversation.

For those, the user closes the pane in Herdr or keeps it. `cleanup --forget`
then retires the record without touching Herdr. The agents keep running, and
`spawn` refuses the swarm name while a live agent still has one of its agent
names.

Herdr resumes a claude agent with `claude --resume ID`, without the
launch-time briefing option (observed). `rebind` therefore marks such an agent
`briefing=launch-unverified`. In one run with Claude Code 2.1.296 the resumed
agent still answered from its briefing, and two resumed agents exchanged a
message and a written reply. One run is not a guarantee: after a restart,
check with a harmless message before you rely on messages between agents.

Right after a restart a resumed agent can be `unknown` for a short time. A
send to it is refused with exit 5. Run `wait SWARM AGENT` first.

`status`, `list`, `sessions`, and `rebind` refuse an option that they do not
know, so a mistyped `--dry-run` never runs the real `rebind`.
