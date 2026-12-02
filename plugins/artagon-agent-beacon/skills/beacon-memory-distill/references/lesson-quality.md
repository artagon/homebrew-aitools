# Writing a Beacon Memory Lesson

A memory is read by a future agent that has never seen the original session, often in a different harness, at the start of an unrelated task. Write for that reader.

## Shape

| Field | Rule |
| --- | --- |
| `--title` | Imperative, specific, under 80 characters. It serves as the search hit and promoted skill description, so name the tool, file, or error. |
| `--kind` | One of the five kinds below. |
| `--applicability` | Starts with "when", "before", or "after". Names a concrete trigger a future agent recognizes, such as a file path, command, or error string. |
| body | 3–10 lines. First, what to do. Then why, in one sentence from the trace. Then how to confirm it worked. Put exact commands and paths in backticks. |
| `--tag` | 2–4 lowercase tags: subsystem, tool, and harness only when harness-specific. |
| `--reason` | Who reviewed it and which trace event numbers support it. |

## Kinds

- `workflow`: a procedure with a required order. Example: "Build the embedded hooks binary before `go test ./...` in `cli/beacon`."
- `correction`: a user correction that generalizes across future sessions. Example: "Use `testenv.SetHome` instead of `t.Setenv(\"HOME\")` so tests remain portable."
- `debugging_pattern`: a symptom pointing to a non-obvious root cause. Example: "`pattern hooks.bin: no matching files` means the embedded hooks binary has not been built."
- `gotcha`: a silent trap or misleading error message. Example: "`ocb` requires `collector-builder/dist` to exist before running `builder --config builder.yaml`."
- `convention`: an established project rule demonstrated in the trace, not a personal preference. Example: "Keep `url` lines literal-versioned immediately above `sha256` for `scripts/autobump.sh`."

## Good Example

```text
Title: Build the embedded hooks binary before running cli/beacon tests
Kind: workflow
Applicability: when running go test in cli/beacon on a fresh checkout
Tags: build, testing, cli

Run `make build-hooks-current` in `cli/beacon` before `go test ./...`.
The package embeds `hooks.bin`, and a fresh checkout fails with
`pattern hooks.bin: no matching files found` (trace events 14-19).
Confirm with `go build ./...`, which should exit 0 before running tests.
```

## Not a Memory

- A summary of what happened ("The agent fixed the flaky test") — state what to do next time.
- A one-off fact ("PR 612 was merged on Tuesday").
- Anything true only on one machine, temporary branch, or single day.
- Speculation unsupported by trace events. If you cannot cite the event numbers, omit it.
- A restatement of `README.md`, `AGENTS.md`, or `CLAUDE.md`. Memory is for lessons not yet captured in docs.

## Pre-Presentation Checklist

- Every claim cites exact trace event numbers you read.
- Zero secrets, tokens, credentials, internal hostnames, customer data, or PII appear in any field.
- The lesson is actionable for an agent with zero context from the original session.
- It does not duplicate an existing approved memory (checked with `beacon memory list --json -q`).
