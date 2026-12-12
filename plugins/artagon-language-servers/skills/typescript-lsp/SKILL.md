---
name: typescript-lsp
description: "Navigates TypeScript and JavaScript with the native TypeScript 7 stdio server. Use for definitions, references, hover, or client compatibility checks. Do not use for legacy tsserver plugin setup."
compatibility: "Requires native TypeScript 7 and a client that can launch a custom stdio LSP. The tap build supports macOS 12+ and Linux on arm64 and x86-64."
---

# TypeScript LSP

Skill marker: `artagon-language-servers/typescript-lsp/v1`.

1. Use the existing TypeScript 7 LSP connection. Check that the client's binary reports `tsc --version` as 7.x and that the workspace loads the correct `tsconfig.json` or `jsconfig.json`.
2. Open a file in the target project. Test go-to-definition across an import, then check hover or references. Verify the returned file and range, especially in a workspace with path aliases, project references, or generated declarations.
3. For a newly configured client, choose the native LSP route. A client wired to legacy `tsserver` needs its own TypeScript 7 integration or a custom LSP command. Use the project's existing TypeScript 6 tooling if a required legacy `tsserver` plugin blocks migration.

For requested setup, use `brew install artagon/aitools/typescript`. Launch `tsc --lsp --stdio` from the installed formula. Keep client changes project-local and make them only on explicit request.

The native binary starts without Node. Upstream's automatic type acquisition can invoke npm. It defaults to on in `jsconfig.json` and inferred projects, and off in `tsconfig.json`. In configured projects, the top-level `"typeAcquisition": {"enable": false}` disables it. Upstream provides no LSP launch flag for it.

[TypeScript 7 release](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/) · [v7.0.2 launch](https://github.com/microsoft/typescript-go/blob/typescript/v7.0.2/cmd/tsgo/lsp.go) · [Configured defaults](https://github.com/microsoft/typescript-go/blob/typescript/v7.0.2/internal/tsoptions/tsconfigparsing.go#L901-L921) · [Inferred defaults](https://github.com/microsoft/typescript-go/blob/typescript/v7.0.2/internal/project/project.go#L416-L432)

## Harmless invocation

"Use the TypeScript LSP to find where this imported type is declared." Follow the definition with the existing connection and read the declaration.

## Output contract

Return the TypeScript version, selected project, verified file and range, and any client or project-resolution limitation that affected the result.
