---
name: jdtls
description: "Navigates Java with Eclipse JDT LS in Maven and Gradle builds. Use for dependency-aware definitions, diagnostics, and refactor previews. Do not use for shared indexing with java-index."
compatibility: "Requires jdtls, a JDK 25+ server JVM, and a stdio LSP client. Project Java settings come from the build."
---

# Eclipse JDT LS

Skill marker: `artagon-language-servers/jdtls/v1`.

1. Identify the Maven reactor or Gradle build root in the current worktree. Use the existing JDT LS connection and wait for project import to finish before relying on cross-module results.
2. Verify navigation with a known symbol in another module or dependency. Use definitions, references, implementations, and diagnostics to investigate the request. Review any workspace edit and confirm the result with the project's build when changes are requested.
3. When results are incomplete, check the server JVM, project JDK, import status, and build root. Server JDK 25+ and the build's target Java version are independent. Use an existing IntelliJ MCP connection where the IntelliJ project is already imported, or confirm candidates in source and build output.

For requested setup, use `brew install artagon/aitools/jdtls`. Give `JDTLS_STATE` a dedicated absolute cache path for this worktree. In the client's stdio process, launch `jdtls -configuration "$JDTLS_STATE/config" -data "$JDTLS_STATE/data"`. The tap selects its OpenJDK for the server. Set `JDTLS_JAVA_HOME` only to select another compatible server JVM. Use separate data directories for different worktrees and concurrent instances. Keep client changes project-local and make them only on explicit request.

[Eclipse JDT LS wrapper and transports](https://github.com/eclipse-jdtls/eclipse.jdt.ls#running-from-command-line-with-wrapper-script) · [Milestone builds](https://download.eclipse.org/jdtls/milestones/)

## Harmless invocation

"Find the implementation of this Java interface in the Maven reactor." Query the existing connection and check the returned declaration after import.

## Output contract

Return the worktree, project import status, verified locations, and relevant server or build JDK details. Identify any unresolved dependencies that limit the result.
