# Artagon Code Editing

Choose a tool by the evidence you have about the change. Use syntax for
repeated code patterns and a fresh content hash for a specific line or range.

| Skill | Best fit | Check before applying |
| --- | --- | --- |
| [ast-grep MCP](skills/ast-grep-mcp/SKILL.md) | Match a CLI pattern or YAML rule with the tap's Valhalla grammar. | An apply request updates every match in scope. |
| [ast-bro](skills/ast-bro/SKILL.md) | Inspect syntax and preview a rewrite with one binary. | Its bundled grammar can differ from the tap's grammar. |
| [Rust FS MCP](skills/rust-fs-mcp/SKILL.md) | Require an exact number of AST replacements. | File access follows the server's process permissions. |
| [Morfx](skills/morfx/SKILL.md) | Keep a proposed change in a reviewable stage. | Stages need a database and can outlive the source revision. |
| [TrueLine](skills/trueline/SKILL.md) | Carry a verified range between the CLI and MCP. | Refresh a stale range after another edit. |
| [Hashline](skills/hashline-preview/SKILL.md) | Preview an edit with a line and content hash. | A short hash can match more than one line. Check the surrounding text. |

Install the selected formula from its skill. Install the skills in a project
with OpenAPM from the project root.

```sh
apm install "$(brew --repository artagon/aitools)/plugins/artagon-code-editing" --target codex
```

Other targets include `claude`, `copilot`, `cursor`, `gemini`, `opencode`, and
`antigravity`. The native marketplaces also list this plugin. Loading the
skills starts no servers and registers no hooks. Use an approved project
connection for MCP. Keep previews scoped to the requested files and inspect
the diff before applying changes.
