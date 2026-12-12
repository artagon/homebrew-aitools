---
name: vale-language-server
description: Connect an editor to Vale LS or diagnose missing prose diagnostics from an existing Vale language server. Use for stdio startup, project configuration, and client language IDs. Do not use for one-off lint runs or general code completion.
---

# Vale language server

<!-- skill-marker: artagon-vale/vale-language-server/v1 -->

1. Run `vale-ls --help` and `vale --version`. If the server is missing,
   offer `brew install artagon/aitools/vale-ls`.
2. Start the executable `vale-ls` over stdio in the client's project root.
   For offline startup, set `installVale` and `syncOnStartup` to `false` in
   the client's `initializationOptions`. Some clients enable both by default.
   For Markdown diagnostics, check that the client sends `markdown` as the
   document language ID. In Claude Code, the upstream `vale-lsp` plugin
   provides the language mapping. Register it only when the user asks
   for the integration.
3. Confirm the active workspace and its `.vale.ini` or `_vale.ini`.
   Run `vale --output=JSON --no-exit <file>` from that root to compare the
   CLI alerts with editor diagnostics. Check the client's language ID and logs
   if the alerts differ. Use a disposable fixture to check configuration from
   scratch.
4. Report the Vale and Vale LS versions, project root, document language,
   and a verified rule ID and source line. Say which side produced any errors.

[Vale LS](https://github.com/vale-cli/vale-ls/tree/v0.6.0) ·
[Vale agent plugins](https://vale.sh/agents)
