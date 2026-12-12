# `artagon-agent-beacon`

These local-first [Agent Beacon](https://github.com/Asymptote-Labs/agent-beacon)
skills cover endpoint setup, stdio MCP registration, reviewed project memory,
dashboard lenses and session handoff between agents. Run
`brew info artagon/aitools/agent-beacon` to check the current CLI version.
The [source inventory](UPSTREAM.md) records the upstream release used to
adapt the skills.

## Installation

```bash
brew install artagon/aitools/agent-beacon
apm install artagon/homebrew-aitools/plugins/artagon-agent-beacon
```

Installing or loading this plugin registers **no** hooks, **no** MCP servers, and **no** background daemons, and never mutates `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.agents*`, or `~/.beacon*`. The `artagon/aitools/agent-beacon` build disables PostHog CLI telemetry (`BEACON_TELEMETRY=0`), interactive `beacon.sh` onboarding (`BEACON_ONBOARDING=0`), Beacon Cloud preselection (`BEACON_MANAGED_INGEST=0`), Beacon Intel network lookups (`BEACON_INTEL=0`), and startup update checks by default, blocks `beacon endpoint update` (`exit 2`), and binds all local services to loopback (`127.0.0.1`).

## Skill Roster

| Skill | Scope | Network |
| --- | --- | --- |
| [`beacon-setup`](skills/beacon-setup/SKILL.md) | `artagon/aitools/agent-beacon` hardening defaults, read-only diagnostics, opt-in local `beacon endpoint install`, stdio `beacon mcp serve`, and offline `rules` pack | None |
| [`beacon-memory-recall`](skills/beacon-memory-recall/SKILL.md) | Retrieve person-reviewed local project memory via local `beacon` MCP (`get_memory_context`, `search_memory`, `get_memory`) or CLI (`beacon memory list/show`) | None |
| [`beacon-memory-distill`](skills/beacon-memory-distill/SKILL.md) | Distill finished local traces into reviewed project memory (`beacon memory candidates create|approve|reject|supersede`) using [lesson quality rules](skills/beacon-memory-distill/references/lesson-quality.md) | None (optional opt-in evaluator only with explicit approval) |
| [`beacon-memory-promote`](skills/beacon-memory-promote/SKILL.md) | Preview and install approved local project memory as `.agents/skills/<slug>/SKILL.md` (`beacon memory skills preview|install`) | None |
| [`beacon-lens-create`](skills/beacon-lens-create/SKILL.md) | Author, lint (`--strict`), preview (`127.0.0.1:8766`), and install sandboxed single-file HTML lenses for the local dashboard (`127.0.0.1:8765`) | None |
| [`beacon-session-handoff`](skills/beacon-session-handoff/SKILL.md) | Continue a local session in another supported harness (`beacon handoff list --here`, `beacon handoff resume --launch auto`) without weakening approval prompts | None |

## Provenance

Upstream MIT attribution and `v1.3.68` digests are recorded in [`NOTICE`](NOTICE), [`LICENSE`](LICENSE), [`UPSTREAM.md`](UPSTREAM.md), and [`upstream-manifest.json`](upstream-manifest.json).
