# `artagon-entire-graph`

Portable OpenAPM skills for
[`entireio/entire-graph`](https://github.com/entireio/entire-graph) (`v0.6.0`,
`MIT`) — deterministic, strictly local (`no_egress: true`) repository code
graph workflows across Claude Code, Codex, Copilot, Cursor, Gemini CLI, and
OpenCode.

## Install

```bash
brew install artagon/aitools/entire-graph
apm install artagon/homebrew-aitools/plugins/artagon-entire-graph
```

All skills support both standalone `entire-graph <verb>` and Entire CLI plugin
dispatch (`entire graph <verb>`, `entire-cli >= 0.10.0`), and defer to
repository search-lane guidance (`TOOLS.md` / `AGENTS.md`) when another graph
tool (such as `ripwire`) owns callers and impact. Installing or loading this
plugin registers **no** MCP servers, **no** hooks, and **no** background
processes, and **never** mutates `AGENTS.md`, `CLAUDE.md`, `.entire/`, or
`~/.claude*`.

## Skill Roster

| Skill | Per-Host Invocation Policy | Commands Covered | When to Use |
| --- | --- | --- | --- |
| [`entire-graph-search`](skills/entire-graph-search/SKILL.md) | Implicit + explicit across hosts | `query`, `def`, `neighbors`, `impact`, `explain` | Ranked plain-language code discovery, symbol definitions, direct callers/callees, blast-radius impact, and piped build-error symbol resolution |
| [`entire-graph-diff`](skills/entire-graph-diff/SKILL.md) | Implicit + explicit (`verify` prose-gated on explicit user command approval) | `diff`, `analyze`, `commit`, `checkpoint`, `snapshot`, `symbols`, `edges`, `snapshot-query`, `verify` | Entity-level semantic change analysis across Git revisions and bulk/offline NDJSON or SCIP graph exports |
| [`entire-graph-setup`](skills/entire-graph-setup/SKILL.md) | Explicit-only on Codex (`agents/openai.yaml` `allow_implicit_invocation: false`); read-only default + explicit operator write gate across hosts | `doctor`, `capabilities`, `health`, `index`, `agent-guide`, `setup` | Environment preflight, language/relation capability checks, committed-tree cache warming, health diagnostics, and opt-in repository activation |
| [`entire-graph-stats`](skills/entire-graph-stats/SKILL.md) | Implicit + explicit across hosts | `stats` (+ opt-in `entire-graph-statusline.sh`) | Local transcript report of observed locate follow-up rates vs grep/read exploration and the signed `v0.6.0` modeled token balance |

## Documentation & Provenance

- **Per-harness installation:** See
  [`skills/entire-graph-setup/references/install-harnesses.md`](skills/entire-graph-setup/references/install-harnesses.md).
- **Pinned upstream provenance:** Recorded in [`UPSTREAM.md`](UPSTREAM.md),
  [`upstream-manifest.json`](upstream-manifest.json), [`NOTICE`](NOTICE), and
  [`LICENSE`](LICENSE) (mirrored under
  `skills/entire-graph-stats/references/upstream/`).
