---
name: vale-prose
description: Lint Markdown, documentation, or prose in source comments with Vale. Use for project style rules, vocabulary, or Vale CLI and MCP diagnostics. Do not use for general rewriting or source-code linting.
---

# Vale prose lint

<!-- skill-marker: artagon-vale/vale-prose/v1 -->

1. Run `vale --version`. If missing, tell the user about
   `brew install artagon/aitools/vale` and install only on request.
2. Find the project's `.vale.ini` or `_vale.ini`. Use `vale ls-config`
   from the project directory to confirm the active configuration. Read the
   matching syntax sections, `StylesPath`, vocabulary, and configured packages.
3. Start with the requested files and existing style assets.

   ```sh
   vale --output=JSON --no-exit docs/guide.md
   ```

   `--no-exit` helps collect alerts for review. Use Vale's regular exit status
   for a CI gate. Treat configuration or parser failures as failed checks.
4. Confirm each rule, severity, and source span before editing. Keep examples,
   quotes, and domain terms intact. Ask before changing rule severity or adding
   vocabulary exemptions.

`vale sync` can fetch packages and write to the configured styles directory.
Review release URLs and run it only when the user requests setup or package
updates. For an explicitly requested local MCP client, use command `vale`
with args `["mcp"]` and set its working directory to the project.

Report the config, files, and alerts by severity. Show the rule ID, file, and
line for actionable examples. If you edited prose, rerun the same check.

[Vale CLI reference](https://docs.vale.sh/cli) ·
[Vale agent tools](https://vale.sh/agents)
