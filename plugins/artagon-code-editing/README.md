# Artagon Code Editing

Start with ast-grep for repeated syntax patterns and Hashline for a specific
line. Choose TrueLine when an edit needs to verify an entire range.

| Skill | Best fit | Check before applying |
| --- | --- | --- |
| [ast-grep MCP](skills/ast-grep-mcp/SKILL.md) | Match a CLI pattern or YAML rule with the tap's Valhalla grammar. | An apply request updates every match in scope. |
| [ast-bro](skills/ast-bro/SKILL.md) | Inspect syntax and preview a rewrite with one binary. | Its bundled grammar can differ from the tap's grammar. |
| [Rust FS MCP](skills/rust-fs-mcp/SKILL.md) | Require an exact number of AST replacements. | File access follows the server's process permissions. |
| [Morfx](skills/morfx/SKILL.md) | Keep a proposed change in a reviewable stage. | Stages need a database and can outlive the source revision. |
| [TrueLine](skills/trueline/SKILL.md) | Verify the entire range with one reference in the CLI and MCP. | Refresh a stale range after another edit. |
| [Hashline](skills/hashline-preview/SKILL.md) | Preview an edit with a line and content hash. | A text range patch checks only its first line. Check each line of the diff. |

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
