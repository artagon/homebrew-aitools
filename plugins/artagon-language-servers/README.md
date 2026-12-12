# Artagon Language Servers

Portable skills for Rust, Python, Go, TypeScript, and Java language servers in artagon/aitools.

| Skill | Use |
| :--- | :--- |
| [`rust-analyzer`](skills/rust-analyzer/SKILL.md) | Rust semantic navigation and Cargo projects |
| [`rust-glancer`](skills/rust-glancer/SKILL.md) | Disk-backed Rust navigation |
| [`ty`](skills/ty/SKILL.md) | Python type checking and LSP |
| [`pyrefly`](skills/pyrefly/SKILL.md) | Python navigation and type inference |
| [`gopls`](skills/gopls/SKILL.md) | Official Go LSP and read-only MCP |
| [`rs-gopls`](skills/rs-gopls/SKILL.md) | Rust implementation of a Go LSP |
| [`typescript-lsp`](skills/typescript-lsp/SKILL.md) | Native TypeScript 7 language server |
| [`jdtls`](skills/jdtls/SKILL.md) | Maven and Gradle Java language server |
| [`java-index`](skills/java-index/SKILL.md) | Shared Java index through LSP and MCP |

Install the matching Homebrew formula from the skill when needed. To load the
skills for a specific project with OpenAPM, run this from that project.

```sh
apm install "$(brew --repository artagon/aitools)/plugins/artagon-language-servers" --target codex
```

Select `claude`, `copilot`, `cursor`, `gemini`, `opencode`, or `antigravity`
as the target for another client. Native marketplaces also offer the plugin
by name. The skills document server launch commands for explicit setup.
