# Artagon Document Search

Portable skills for local document retrieval with ir, GrooveSeek, Meme, and QRST.

| Skill | Use |
| :--- | :--- |
| [`ir-search`](skills/ir-search/SKILL.md) | Markdown BM25 pilot and local hybrid retrieval |
| [`grooveseek-search`](skills/grooveseek-search/SKILL.md) | Mixed-format document retrieval |
| [`meme-search`](skills/meme-search/SKILL.md) | QMD-style Markdown search through CLI and MCP |
| [`qrst-search`](skills/qrst-search/SKILL.md) | Local keyword and vector search from the terminal |

Install the matching Homebrew formula from the skill when needed. To load the
skills for a specific project with OpenAPM, run this from that project.

```sh
apm install "$(brew --repository artagon/aitools)/plugins/artagon-document-search" --target codex
```

Select `claude`, `copilot`, `cursor`, `gemini`, `opencode`, or `antigravity`
as the target for another client. Native marketplaces also offer the plugin
by name. The skills document server launch commands for explicit setup.
