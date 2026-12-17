# Package Cards & `AGENTS.md` Guides

Every formula and macOS cask in `artagon/aitools` has a standalone package card (`docs/packages/<name>/card.md` for formulae; `docs/packages/<name>/cask-card.md` for casks) mapped to the 9-domain taxonomy in [`docs/catalog/taxonomy.json`](../catalog/taxonomy.json). [`scripts/assemble-readme.sh`](../../scripts/assemble-readme.sh) validates all cards and deterministically assembles the `README.md` catalog, taxonomy, Quick Start bundles, MCP Server Reference, bundled `pkgshare` table, `ABOUT.md` capability domains, and this index.

Tools with extra runtime configuration or opt-in hooks also ship an in-depth `AGENTS.md` guide alongside their card (and formulae install a short offline guide under `share/doc/<formula>/AGENTS.md`). Published bottles for `arm64_tahoe`, `arm64_linux` and `x86_64_linux` carry SLSA v1 and Sigstore provenance. Verify it with `HOMEBREW_VERIFY_ATTESTATIONS=1` or [`scripts/verify-provenance.sh`](../../scripts/verify-provenance.sh).

<!-- BEGIN PACKAGE_CARDS_AND_GUIDES -->
<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->

| Package | Kind | Domain | Sub-Domain | Card | Agent Guide |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `adrkit` | Formula | 8 (Governance, Hooks & Build) | Governance | [`card.md`](adrkit/card.md) | — |
| `agency-agents` | Formula | 5 (Skills, Personas & Design) | Persona Catalog | [`card.md`](agency-agents/card.md) | [`docs/packages/agency-agents/AGENTS.md`](agency-agents/AGENTS.md) |
| `agency-agents` | Cask | 9 (macOS Desktop Casks) | Desktop Agents & Design | [`cask-card.md`](agency-agents/cask-card.md) | [`docs/packages/agency-agents/AGENTS.md`](agency-agents/AGENTS.md) |
| `agent-beacon` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](agent-beacon/card.md) | — |
| `agent-mail` | Formula | 4 (Multi-Agent Runtime) | Messaging | [`card.md`](agent-mail/card.md) | — |
| `agent-skills` | Formula | 5 (Skills, Personas & Design) | Skill Catalog | [`card.md`](agent-skills/card.md) | [`docs/packages/agent-skills/AGENTS.md`](agent-skills/AGENTS.md) |
| `agent-tincan` | Formula | 4 (Multi-Agent Runtime) | Messaging | [`card.md`](agent-tincan/card.md) | [`docs/packages/agent-tincan/AGENTS.md`](agent-tincan/AGENTS.md) |
| `agenthooks` | Formula | 8 (Governance, Hooks & Build) | Security Hooks | [`card.md`](agenthooks/card.md) | — |
| `agentsync` | Formula | 5 (Skills, Personas & Design) | Skill Lifecycle | [`card.md`](agentsync/card.md) | — |
| `aitools-skills` | Formula | 5 (Skills, Personas & Design) | Skill Lifecycle | [`card.md`](aitools-skills/card.md) | — |
| `arize-phoenix` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](arize-phoenix/card.md) | — |
| `artagon-skills-eval` | Formula | 6 (Eval & OTel Observability) | Evaluation | [`card.md`](artagon-skills-eval/card.md) | [`docs/packages/artagon-skills-eval/AGENTS.md`](artagon-skills-eval/AGENTS.md) |
| `ast-bro` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](ast-bro/card.md) | — |
| `ast-grep-mcp` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](ast-grep-mcp/card.md) | — |
| `ast-grep-valhalla` | Formula | 1 (Code Search, AST & Editing) | Valhalla Java AST | [`card.md`](ast-grep-valhalla/card.md) | — |
| `autoswarm` | Formula | 4 (Multi-Agent Runtime) | Orchestration | [`card.md`](autoswarm/card.md) | — |
| `basic-memory` | Formula | 3 (Memory, Docs & Compression) | Agent Memory | [`card.md`](basic-memory/card.md) | — |
| `bd` | Formula | 4 (Multi-Agent Runtime) | Task Graphs | [`card.md`](bd/card.md) | — |
| `br` | Formula | 4 (Multi-Agent Runtime) | Task Graphs | [`card.md`](br/card.md) | — |
| `bv` | Formula | 4 (Multi-Agent Runtime) | Task Graphs | [`card.md`](bv/card.md) | — |
| `cairn` | Formula | 4 (Multi-Agent Runtime) | Orchestration | [`card.md`](cairn/card.md) | — |
| `ck` | Formula | 1 (Code Search, AST & Editing) | Code Search | [`card.md`](ck/card.md) | — |
| `claude-mem` | Formula | 3 (Memory, Docs & Compression) | Agent Memory | [`card.md`](claude-mem/card.md) | — |
| `codesearch` | Formula | 1 (Code Search, AST & Editing) | Code Search | [`card.md`](codesearch/card.md) | — |
| `deeptutor` | Formula | 7 (Coding Agents & Companions) | AI Companion | [`card.md`](deeptutor/card.md) | [`docs/packages/deeptutor/AGENTS.md`](deeptutor/AGENTS.md) |
| `deeptutor` | Cask | 9 (macOS Desktop Casks) | Desktop Agents & Design | [`cask-card.md`](deeptutor/cask-card.md) | [`docs/packages/deeptutor/AGENTS.md`](deeptutor/AGENTS.md) |
| `diagram-design` | Formula | 5 (Skills, Personas & Design) | Design Intel | [`card.md`](diagram-design/card.md) | [`docs/packages/diagram-design/AGENTS.md`](diagram-design/AGENTS.md) |
| `entire-graph` | Formula | 1 (Code Search, AST & Editing) | Code Graphs & Review | [`card.md`](entire-graph/card.md) | — |
| `fff-mcp` | Formula | 1 (Code Search, AST & Editing) | Code Search | [`card.md`](fff-mcp/card.md) | — |
| `ghostty` | Cask | 9 (macOS Desktop Casks) | Terminal & Automation | [`cask-card.md`](ghostty/cask-card.md) | — |
| `gopls` | Formula | 2 (Language Servers & Formal) | Go LSP | [`card.md`](gopls/card.md) | — |
| `grooveseek` | Formula | 3 (Memory, Docs & Compression) | Document Search | [`card.md`](grooveseek/card.md) | — |
| `hammerspoon` | Cask | 9 (macOS Desktop Casks) | Terminal & Automation | [`cask-card.md`](hammerspoon/cask-card.md) | — |
| `hashline` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](hashline/card.md) | — |
| `headroom-zantos` | Cask | 9 (macOS Desktop Casks) | AI Usage & Docs | [`cask-card.md`](headroom-zantos/cask-card.md) | [`docs/packages/headroom-zantos/AGENTS.md`](headroom-zantos/AGENTS.md) |
| `herdr` | Formula | 4 (Multi-Agent Runtime) | Workspaces | [`card.md`](herdr/card.md) | — |
| `hindsight` | Formula | 3 (Memory, Docs & Compression) | Agent Memory | [`card.md`](hindsight/card.md) | — |
| `hyperfine` | Formula | 8 (Governance, Hooks & Build) | Build & Perf | [`card.md`](hyperfine/card.md) | — |
| `inspect-ai` | Formula | 6 (Eval & OTel Observability) | Evaluation | [`card.md`](inspect-ai/card.md) | — |
| `ir` | Formula | 3 (Memory, Docs & Compression) | Document Search | [`card.md`](ir/card.md) | — |
| `java-index` | Formula | 2 (Language Servers & Formal) | Java LSP | [`card.md`](java-index/card.md) | — |
| `jdtls` | Formula | 2 (Language Servers & Formal) | Java LSP | [`card.md`](jdtls/card.md) | — |
| `kache` | Formula | 8 (Governance, Hooks & Build) | Build & Perf | [`card.md`](kache/card.md) | — |
| `langfuse-cli` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](langfuse-cli/card.md) | — |
| `lean-lsp-mcp` | Formula | 2 (Language Servers & Formal) | Lean 4 Proof MCP | [`card.md`](lean-lsp-mcp/card.md) | [`docs/packages/lean-lsp-mcp/AGENTS.md`](lean-lsp-mcp/AGENTS.md) |
| `lean-probe` | Formula | 2 (Language Servers & Formal) | Lean 4 Proof MCP | [`card.md`](lean-probe/card.md) | [`docs/packages/lean-probe/AGENTS.md`](lean-probe/AGENTS.md) |
| `magpie` | Formula | 7 (Coding Agents & Companions) | Subscription Gateway | [`card.md`](magpie/card.md) | — |
| `markdown-preview` | Cask | 9 (macOS Desktop Casks) | AI Usage & Docs | [`cask-card.md`](markdown-preview/cask-card.md) | — |
| `meme` | Formula | 3 (Memory, Docs & Compression) | Document Search | [`card.md`](meme/card.md) | — |
| `minijinja-cli` | Formula | 8 (Governance, Hooks & Build) | Templating | [`card.md`](minijinja-cli/card.md) | — |
| `mlflow` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](mlflow/card.md) | — |
| `morfx` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](morfx/card.md) | — |
| `nats` | Formula | 4 (Multi-Agent Runtime) | Event Bus | [`card.md`](nats/card.md) | — |
| `nats-server` | Formula | 4 (Multi-Agent Runtime) | Event Bus | [`card.md`](nats-server/card.md) | — |
| `omp` | Formula | 7 (Coding Agents & Companions) | Coding Agents | [`card.md`](omp/card.md) | — |
| `open-design` | Cask | 9 (macOS Desktop Casks) | Desktop Agents & Design | [`cask-card.md`](open-design/cask-card.md) | [`docs/packages/open-design/AGENTS.md`](open-design/AGENTS.md) |
| `openlit` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](openlit/card.md) | — |
| `openviking` | Formula | 3 (Memory, Docs & Compression) | Agent Memory | [`card.md`](openviking/card.md) | [`docs/packages/openviking/AGENTS.md`](openviking/AGENTS.md) |
| `paperclip` | Formula | 4 (Multi-Agent Runtime) | Orchestration | [`card.md`](paperclip/card.md) | [`docs/packages/paperclip/AGENTS.md`](paperclip/AGENTS.md) |
| `phoenix-cli` | Formula | 6 (Eval & OTel Observability) | Observability | [`card.md`](phoenix-cli/card.md) | — |
| `pi-agent-rust` | Formula | 7 (Coding Agents & Companions) | Coding Agents | [`card.md`](pi-agent-rust/card.md) | — |
| `printing-press-library` | Formula | 5 (Skills, Personas & Design) | CLI Catalog | [`card.md`](printing-press-library/card.md) | [`docs/packages/printing-press-library/AGENTS.md`](printing-press-library/AGENTS.md) |
| `projections` | Formula | 1 (Code Search, AST & Editing) | Code Graphs & Review | [`card.md`](projections/card.md) | — |
| `pyrefly` | Formula | 2 (Language Servers & Formal) | Python LSP | [`card.md`](pyrefly/card.md) | — |
| `python-minijinja` | Formula | 8 (Governance, Hooks & Build) | Templating | [`card.md`](python-minijinja/card.md) | — |
| `qmd` | Formula | 3 (Memory, Docs & Compression) | Document Search | [`card.md`](qmd/card.md) | — |
| `qrst` | Formula | 3 (Memory, Docs & Compression) | Document Search | [`card.md`](qrst/card.md) | — |
| `ripwire` | Formula | 1 (Code Search, AST & Editing) | Code Graphs & Review | [`card.md`](ripwire/card.md) | — |
| `rs-gopls` | Formula | 2 (Language Servers & Formal) | Go LSP | [`card.md`](rs-gopls/card.md) | — |
| `rust-analyzer` | Formula | 2 (Language Servers & Formal) | Rust LSP | [`card.md`](rust-analyzer/card.md) | — |
| `rust-fs-mcp` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](rust-fs-mcp/card.md) | — |
| `rust-glancer` | Formula | 2 (Language Servers & Formal) | Rust LSP | [`card.md`](rust-glancer/card.md) | — |
| `skillfile` | Formula | 5 (Skills, Personas & Design) | Skill Lifecycle | [`card.md`](skillfile/card.md) | — |
| `skillopt` | Formula | 5 (Skills, Personas & Design) | Skill Lifecycle | [`card.md`](skillopt/card.md) | — |
| `skillprism` | Formula | 5 (Skills, Personas & Design) | Skill Lifecycle | [`card.md`](skillprism/card.md) | — |
| `squeez` | Formula | 3 (Memory, Docs & Compression) | Token Compression | [`card.md`](squeez/card.md) | — |
| `tgrep` | Formula | 1 (Code Search, AST & Editing) | Code Search | [`card.md`](tgrep/card.md) | — |
| `tree-sitter-java-valhalla` | Formula | 1 (Code Search, AST & Editing) | Valhalla Java AST | [`card.md`](tree-sitter-java-valhalla/card.md) | — |
| `trueline-mcp` | Formula | 1 (Code Search, AST & Editing) | Safe Editing MCP | [`card.md`](trueline-mcp/card.md) | — |
| `ty` | Formula | 2 (Language Servers & Formal) | Python LSP | [`card.md`](ty/card.md) | — |
| `typescript` | Formula | 2 (Language Servers & Formal) | TypeScript LSP | [`card.md`](typescript/card.md) | — |
| `ui-ux-pro-max-cli` | Formula | 5 (Skills, Personas & Design) | Design Intel | [`card.md`](ui-ux-pro-max-cli/card.md) | [`docs/packages/ui-ux-pro-max-cli/AGENTS.md`](ui-ux-pro-max-cli/AGENTS.md) |
| `vale` | Formula | 8 (Governance, Hooks & Build) | Governance | [`card.md`](vale/card.md) | — |
| `vale-ls` | Formula | 2 (Language Servers & Formal) | Prose LSP | [`card.md`](vale-ls/card.md) | — |
| `waza` | Formula | 6 (Eval & OTel Observability) | Evaluation | [`card.md`](waza/card.md) | — |
| `worktrunk` | Formula | 4 (Multi-Agent Runtime) | Workspaces | [`card.md`](worktrunk/card.md) | — |
<!-- END PACKAGE_CARDS_AND_GUIDES -->

For example, after installing OpenViking, read
`$(brew --prefix artagon/aitools/openviking)/share/doc/openviking/AGENTS.md`
offline or run `brew info artagon/aitools/openviking`. The `aitools-skills`
formula also installs a guide.

Before upgrading Beads to 1.4.0, follow the
[backup and migration instructions](../../README.md#4-multi-agent-orchestration-messaging--workspaces).
Each shared database needs one designated operator for the schema change.

Compare [editing tools](../../README.md#editing-tool-comparison) for AST rewrites,
count-checked replacements, and line or range references.
See the [language server reference](../../README.md#language-server-reference)
for editor launch commands and the [Markdown search pilot](../../README.md#markdown-search-pilot)
for the QMD alternatives.

See [Bundled Agent Skills & Plugins](../../README.md#bundled-agent-skills--plugins)
for the 21 repo-hosted OpenAPM plugins and passive `pkgshare` bundles.
The [code editing](../../plugins/artagon-code-editing/README.md),
[language server](../../plugins/artagon-language-servers/README.md),
[document search](../../plugins/artagon-document-search/README.md),
[Projections](../../plugins/artagon-projections/README.md), and
[Vale](../../plugins/artagon-vale/README.md) plugins provide tool-specific
skills. Vale also stages the [official agent marketplace](../../README.md#vale-agent-plugins).

For tap-wide hardening, bottle provenance, and maintenance invariants, see [`docs/agent-context.md`](../agent-context.md).
