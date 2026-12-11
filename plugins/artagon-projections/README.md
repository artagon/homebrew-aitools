# Artagon Projections

Use [projections-review](skills/projections-review/SKILL.md) to compare codebase
structure across Git revisions. Install the CLI and add the skill from the
project where you want to use it.

```sh
brew install artagon/aitools/projections
apm install "$(brew --repository artagon/aitools)/plugins/artagon-projections" --target codex
```

Select `claude`, `copilot`, `cursor`, `gemini`, `opencode`, or
`antigravity` for another client. The skill describes optional project-scoped
MCP setup and starts with commands that do not execute repository code.

[GitHub Next Projections](https://github.com/githubnext/projections/tree/v0.4.0)
