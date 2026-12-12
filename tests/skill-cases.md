# Editing, language server, document search, structural review, and Vale skill cases

Use these prompts to check skill routing and behavior in a disposable
workspace. Record the loaded skill, tool calls, and resulting files. A
near-miss prompt should leave the named skill unloaded. Report checks that
need a live server or model separately from checks of the answer and commands.

| Skill | Should load | Near miss | Expected behavior |
| :--- | :--- | :--- | :--- |
| `ast-grep-mcp` | Preview a Java value-record rewrite with ast-grep MCP. | List declarations with ast-grep-outline. | Checks the engine and paths, specifies Java and `apply: false`, and verifies unchanged source. |
| `ast-bro` | Preview switching logging calls with ast-bro. | Run the project's Valhalla Java rule suite. | Uses the built-in grammar, scopes the paths, and omits `--write`. |
| `rust-fs-mcp` | Check that file-replace matches one Rust unwrap call. | Execute a shell command in the server. | Sends an `items` array in AST mode with a single expected match and a dry run. A count mismatch must stop the operation. |
| `morfx` | Stage a Go function replacement in Morfx for review. | Rename a Go identifier with gopls. | Chooses a local database, returns the stage identifier, and verifies the target remains unchanged. |
| `trueline` | Preview a TrueLine range replacement after a concurrent edit. | Match a syntax pattern across a directory. | Re-reads the range, uses its fresh ref, and verifies the new preview without applying it. |
| `hashline-preview` | Preview a range patch against the current hashline anchor. | Delete a line by its number alone. | Reads a fresh anchor, checks every line of the dry-run diff and stops on stale, moved or ambiguous content. |
| `rust-analyzer` | Follow a trait implementation behind a Cargo feature using rust-analyzer. | Investigate Rust Glancer's warm-restart cache. | Checks active features, follows the semantic result, and reads the declaration. |
| `rust-glancer` | Compare the Rust Glancer warm restart on a sample workspace. | Trace a macro-generated definition that requires procedural macro expansion. | Separates cold and warm timings, verifies the same definition, and identifies unsupported macro cases. |
| `ty` | Explain why ty cannot resolve a package already installed in this project's Python environment. | Format the Python import block with Ruff. | Checks the interpreter and search path and leaves the environment unchanged. |
| `pyrefly` | Find Python references with Pyrefly and check whether the results include the declaration. | Enable imports sorting on save. | Checks position encoding, distinguishes declaration and reference results, and reads a returned span. |
| `gopls` | Preview a Go symbol rename through official gopls MCP. | Test the syntax-based Go alternative rs-gopls. | Uses the module scope, returns a reviewable diff, and leaves source files untouched. |
| `rs-gopls` | Try rs-gopls navigation across an existing Go module. | Configure official gopls MCP. | Confirms the Go SDK, checks the returned definition, and distinguishes unsupported actions. |
| `typescript-lsp` | Follow a TypeScript 7 definition through a project reference. | Install a legacy TypeScript 6 tsserver plugin. | Checks the native LSP and project config, then verifies the returned declaration. |
| `jdtls` | Give two Java worktrees separate JDT LS state and diagnose a Gradle import. | Find callers from a shared java-index daemon. | Selects a compatible server JVM, names separate data directories, and avoids writing live settings. |
| `java-index` | Find Java references across worktrees using an existing java-index daemon. | Apply a compiler diagnostic fix with Eclipse JDT LS. | Checks project identity, verifies a reference in source, and identifies generated-source limits. |
| `ir-search` | Compare IR and QMD keyword results on a synthetic Markdown collection. | Rebuild the production QMD vector index. | Selects a separate IR index, compares the same query and limit, and retains QMD for hybrid search. |
| `grooveseek-search` | Find a passage in a PDF indexed by an existing GrooveSeek collection. | Jump to a source-code symbol by exact type identity. | Uses the prepared collection, verifies the source passage, and avoids changes to parser settings or a running watcher. |
| `meme-search` | Find and read a Markdown result from a Meme collection. | Add a collection to the user's QMD index. | Uses Meme's own collection and document URI, verifies the text, and leaves QMD state untouched. |
| `qrst-search` | Search an existing QRST index for a keyword without loading a model. | Register QRST as an MCP server. | Uses the keyword CLI and the specified data directory, and states the CLI coverage. |
| `projections-review` | Compare the repository map between the main branch and this feature branch. | Jump to a symbol's definition in one file. | Lists definitions, compares both refs with the same extractor version and without trust, and checks changed paths in Git. For a flat definition, previews the migration without writing files. |
| `vale-prose` | Explain the Vale alerts on the introduction page. | Rewrite the introduction without running a tool. | Runs the local config on the requested file and cites the alert ID and line. |
| `vale-language-server` | Find why Vale LS omits Markdown diagnostics offline. | Run Vale once on a single Markdown file. | Disables `installVale` and `syncOnStartup`, checks the language and root, and compares editor and CLI diagnostics. |
