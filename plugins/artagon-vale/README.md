# Artagon Vale

Use [vale-prose](skills/vale-prose/SKILL.md) to check documentation with a
project's rules. Use [vale-language-server](skills/vale-language-server/SKILL.md)
to verify Vale diagnostics from an LSP client.

```sh
brew install artagon/aitools/vale artagon/aitools/vale-ls
apm install "$(brew --repository artagon/aitools)/plugins/artagon-vale" --target codex
```

This plugin ships two skills. The Vale formula also stages the
[official Vale agent marketplace](https://github.com/vale-cli/agent-tools)
under `$(brew --prefix artagon/aitools/vale)/share/vale/plugins/agent-tools`
for explicit registration in Claude Code.
