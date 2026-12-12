---
name: java-index
description: "Navigates Java with java-index LSP and MCP. Use for callers, implementations, or Spring and Quarkus config links across worktrees. Do not use for compiler diagnostics or refactoring."
compatibility: "Requires a JDK 21+ and a stdio LSP client or an existing java-index MCP connection. The tap's native relay supports Apple Silicon and Linux arm64 and x86-64."
---

# java-index

Skill marker: `artagon-language-servers/java-index/v1`.

1. Use the existing LSP or MCP connection for the intended repository and worktree. Check `jindex --version` when the native relay is installed. Confirm a known definition or caller before making broader impact claims.
2. Use the MCP worktree selector to query sibling worktrees intentionally. The shared index can answer definitions, references, implementations, and some Spring Boot or Quarkus configuration lookups. Check classpath coverage if a dependency or type is missing.
3. Treat uncertain overloads, complex generic inference, reflection, and generated code as gaps. Use JDT LS or the imported IDE for build-aware resolution, compiler diagnostics, completion, and refactor previews.

For requested setup, use `brew install artagon/aitools/java-index`. `jindex lsp` and `jindex mcp` use stdio and connect over a local Unix socket to a shared JVM daemon. The native relay starts a JVM when needed. For a dedicated process, use the tap's JVM launcher `java-index lsp --no-daemon`. On Intel macOS, the upstream JAR can run with `java -jar /absolute/path/to/java-index.jar lsp --no-daemon`. Make client changes only on explicit request.

[java-index v0.1.4 setup, classpath, and limitations](https://github.com/slgobinath/java-index/blob/v0.1.4/README.md)

## Harmless invocation

"Find callers of this Java method in the current worktree." Query the existing connection and confirm one result against its receiver type in source.

## Output contract

Return the worktree, connection mode, checked source locations, and any classpath or resolution gaps. Label results that still need compiler confirmation.
