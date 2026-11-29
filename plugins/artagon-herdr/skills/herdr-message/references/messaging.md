# Messaging reference

Guide marker: `artagon-herdr/messaging/v1`. Verified against Herdr 0.9.3.

## Delivery

The front door delivers a message with one `herdr agent prompt PANE TEXT`
call. `PANE` is the recorded pane id of the agent, never its name. Herdr types
the text and Enter as one submission. No raw key is sent.

Before it types, the front door:

1. resolves the agent from the run record and checks that the live terminal id
   of its pane equals the recorded one;
2. refuses an agent that is `blocked` (exit 4), or `working` or `unknown`
   (exit 5, unless `--allow-busy`);
3. writes the body to `messages/ID.md` and logs a `queued` event.

The message is logged before delivery so that the recipient can answer while
a waited send is still running.

A message arrives in the agent as pasted text. Observed with Claude Code
2.1.296: an agent with no briefing may answer the question and still refuse to
run the reply command. The briefing that `spawn` gives each agent tells it how
to treat a swarm message. See the front door reference, "The briefing".

## The envelope

```text
[herdr-swarm message id=ID nonce=NONCE swarm=SWARM from=SENDER to=RECIPIENT]
Subject: optional one line
BODY, or a pointer to the body file when the body is longer than 1500 characters

Reply contract: when you finish, end your answer with a paragraph of its own
(leave an empty line before it) that holds only DONE, BLOCKED, or CHANGES, then
a colon, then the message id.
To answer SENDER in writing, run: <front door> --state-dir DIR reply SWARM ID --status DONE --file <path>
```

- `ID` is `m<UTC stamp>-<8 hex>`. `NONCE` is 16 hex characters.
- A long body stays in its file. The prompt carries the absolute path, so a
  message never depends on the terminal paste size. The limit for a body is
  1 MiB.
- The reply command names the state directory by its absolute path, so it
  works from any working directory.

A **notice** uses `[herdr-swarm notice ...]` and has no reply contract. The
front door sends a notice to tell a sender that an answer exists, and to
deliver a briefing. A notice takes no reply, so answers cannot loop.

## What a message must not contain

The front door refuses, with exit 64, a body or subject that joins a status
word to a message id with a colon, for example `DONE:m20261012T014041Z-c5812679`.

Why: the agent UI echoes the prompt and may wrap it (observed), so that text
could land on a line of its own and read as the agent's answer. To point at an
earlier message, name its id without the status word, or use `--reply-to ID`.

## Sender identity

- A command sends as a swarm agent only when it runs in a recorded pane of the
  swarm's own server: the caller's `HERDR_PANE_ID` is a recorded pane, the
  caller's `HERDR_SOCKET_PATH` is the swarm's socket, and the live terminal id
  of that pane equals the record. The pane id alone proves nothing: `w1:p1`
  exists on every server.
- A swarm agent cannot claim another name.
- Any other caller sends as `operator`. So `from=operator` means "a caller
  that showed no pane of this swarm", not "the person who runs the swarm": an
  agent of another swarm, a script, or a swarm agent whose commands do not
  carry the pane variables gets the same name.
- Claude, Grok, Agy, and Kimi agents sent under their own names: their
  commands inherit the pane variables. A Codex agent's commands do not
  (observed with Codex 0.162.1: a shared app-server daemon runs them). `spawn`
  therefore passes a codex agent its pane variables as session-only launch
  settings, and such an agent then sent as `from=NAME` and replied as
  `by=NAME`. `status` shows `sender=launch` for it. After a server restart
  the settings are gone (`sender=launch-unverified`), and the agent may send
  as `operator` again.
- An agent can message `operator`. That stores the message and asks Herdr to
  show a notification. It types into no pane. The result is
  `status=delivered` when Herdr showed the notification to an attached client
  and `status=logged` when it did not. The operator reads stored messages
  with `inbox SWARM operator`.

The sender name is advisory, for `operator` and for an agent name alike. It
rests on three values of the caller's environment, which any process of the
same user can set. The terminal id check proves that the named pane is live;
it does not prove that the caller sits in it. The name prevents mistakes
between cooperating agents; it does not stop a forged sender. The briefing
therefore tells each agent to judge a request on its content, whoever it
names.

## Checking a message against the log

`verify SWARM ID NONCE` exits 0 and prints `result=LOGGED` when:

- the message log holds a `queued` event with that id and that nonce;
- no later event says that Herdr rejected the delivery or that it failed;
- for a swarm agent, the message is addressed to it.

It exits 3 otherwise (`UNKNOWN`, `NOT-DELIVERED`, or `NOT-FOR-YOU`). It
prints `body=FILE`, the stored body of the message, so the caller can compare
that file with the text it was shown. It reads the log only.

What it does not prove:

- Who sent the message. The line says `sender=unproven`.
- That the text in front of the caller is the message. The id and the nonce
  are not secret inside the swarm: every agent can read the log, `send`
  prints them, and each transcript shows them. A peer can copy an envelope
  line and put another body under it. Compare with the stored body file.
- That no one wrote the log by hand. Any process of the user can.

So `verify` rejects text that comes from outside the user's account, such as
a web page that imitates an envelope. It does not make a message trusted.

## Completion evidence

| Evidence | How it appears | Strength |
| --- | --- | --- |
| `reply-file by=NAME` | `reply` was run; `messages/ID.reply.md` exists. `NAME` is who ran it | A written result. `by=operator` means the operator wrote it, not the agent |
| `completion-line` | A line of the agent output holds only `DONE:ID`, `BLOCKED:ID`, or `CHANGES:ID` | The agent claims a result |
| none | The agent settled and wrote neither | `UNVERIFIED`, exit 6 |

Rules for the completion line:

- It stands alone on its line. Leading spaces, one space after the colon, a
  short bullet glyph that the agent UI draws, and a clock time that the UI
  draws at the right edge (`12:00 AM`) are allowed.
- A status word inside other text does not count: `NOT_DONE:ID`,
  `I will write DONE:ID later`, and `PONG DONE:ID` are not completion lines.
- The contract asks for a paragraph of its own because a UI that renders
  Markdown joins a line to the text before it. Observed with Grok: an answer
  and its marker on two lines appeared as `PONG DONE:ID`, and the completion
  was not found. With the empty line before it, it was.
- The last completion line for the id decides. `BLOCKED:ID` is exit 4.
- The search covers the last 400 lines of the pane. An answer that scrolled
  further away is not found; use `reply` for long work.

`wait --message ID` reports the evidence. Both forms are claims by the agent.
Check the work itself (tests, diff, file) before you report it as done.

## Failure handling

| Case | Exit | What happened | Next step |
| --- | --- | --- | --- |
| Agent blocked | 4 | Nothing was typed | The user answers the dialog in Herdr |
| Agent working or unknown | 5 | Nothing was typed | `wait`, then send; `--allow-busy` on request |
| `agent_prompt_stalled` | 6 | The text reached the pane; no turn was seen to start | `read` the agent; do not resend blindly |
| Timeout | 6 | The agent may still work | `read`, then `wait` again |
| Settled at a dialog | 4 | The turn stopped at a dialog. Often it is the recipient's own prompt to run `reply` (observed with Kimi) | The user answers it in Herdr; then `wait --message`. `permission-rule kimi` prints a rule that ends these prompts (front door reference) |
| Identity mismatch | 3 | Nothing was typed | See the tracking reference |
| Settled, no answer | 6 | No evidence | `read`; then send a new message that asks for a written reply |
| Marker in the body | 64 | Nothing was typed | Remove the status word, or use `--reply-to` |

The front door never sends a message a second time. After exit 6 the message
may already be in the agent's context.

## Messages between agents

An agent in a swarm pane runs the same front door:

```bash
<front door> tell SWARM codex-1 --file question.md --wait --timeout 180000
<front door> reply SWARM ID --status DONE --file answer.md
<front door> inbox SWARM
```

- `tell --wait` prints `answer=STATUS message=ID reply_file=PATH` when the
  recipient answered in writing during the wait.
- An agent keeps these commands plain: one command in a call, nothing chained
  to it, and a body with brackets, single quotes, or other special characters
  in a file that it passes with `--file`.
- A kimi agent gets the confined form in its briefing and in each reply
  contract: `<front door> --state-dir DIR --confined reply ...`. A confined
  call works only from a proven agent of that swarm, runs only `reply`,
  `tell`, `verify`, and `inbox`, refuses `--allow-busy`, and reads a body
  file only from `DIR/swarms/SWARM/outbox`. Kimi's CLI asks before each
  command; only the confined form can run without a prompt, and only when the
  operator added the rule that `permission-rule kimi` prints. The front door
  reference states what that rule covers and what it does not.
- An agent may run a waiting `tell` as a background task and end its turn
  before the answer arrives (observed with Agy). An `ask` to that agent then
  returns `UNVERIFIED` at first. The answer still arrives: read `inbox`, or
  wait for the agent's own written report.
- `reply` records the answer. It sends a notice to the sender only when the
  sender is ready for input. A busy sender is not interrupted; its waited send
  prints the answer.
- A message takes one answer. A second `reply` to the same id is exit 64.
  Of two replies that run at the same time, one is kept and the other is
  refused.
- The recipient of a message can answer it. The operator can answer in its
  place; the log and `wait` then show `by=operator`.
- `inbox SWARM` and `inbox SWARM RECIPIENT` show the answer next to the
  message. `inbox SWARM SENDER` lists what was sent to the sender, so there
  the answer shows as a notice, when one was delivered.
- Nothing limits how many messages two agents exchange. A reply cannot start
  a loop, but two agents that keep sending new messages can. Watch `inbox`.
