# About — Artagon AI Tools Homebrew Tap (`artagon/aitools`)

## Overview

`artagon/aitools` is a curated Homebrew tap shipping developer CLIs, local MCP servers, memory and context databases, multi-agent orchestration platforms, design intelligence & OpenAPM skill catalogs, skill lifecycle compilers, evaluation harnesses, AI learning companions, OpenTelemetry collectors, subscription-first coding-agent gateways, JDK 28 Valhalla-aware AST analyzers, and macOS native desktop casks for AI coding agents. Published bottles target macOS (`arm64_tahoe`) and Linux (`arm64_linux`, `x86_64_linux`; see [`README.md`](README.md) for per-formula platform coverage) with ref-bound SLSA v1 provenance, signed build lineage, keyless Sigstore `cosign` v3 bundles, and SPDX 2.3 + CycloneDX 1.6 SBOMs.

Live formula and macOS cask definitions, upstream versions, SHA-256 checksums, and bottle provenance links live in [`Formula/*.rb`](Formula), [`Casks/*.rb`](Casks), and [`README.md`](README.md).

## Design Guarantees

- **Zero live dotfile or agent-config mutation**: `brew install`, `brew upgrade`, and `brew uninstall` never edit `~/.claude*`, `~/.codex*`, `~/.gemini*`, `~/.config/*`, `~/.hammerspoon`, or shell profiles; bundled skills, plugins, hooks, and templates stage passively under `pkgshare` for explicit opt-in, while macOS cask `postflight_steps` configure only each app's own `UserDefaults` and guarded single-UTI LaunchServices defaults (opt-out via `HOMEBREW_*_SKIP_DEFAULTS=1`).
- **Hardened local-first & telemetry-off defaults**: Wrappers, source patches, and cask `postflight_steps` suppress startup update checks, telemetry/analytics beacons, and unsolicited cloud or paid-API routing, bind local services and collectors to loopback (`127.0.0.1`), and block or warn against in-place self-updaters so upgrades remain managed by `brew` (signed desktop casks that ignore macOS `UserDefaults` omit `auto_updates true`, document explicit opt-out controls, and provide hardened launcher guidance in caveats and `docs/packages/*/AGENTS.md`).
- **Additive JDK 28 Valhalla Java AST support**: Compiles JEP 401/440/511/513 Java syntax (`value` classes/records, constructor prologues before `super(...)`, `import module`, qualified record patterns, and varargs annotations) into Valhalla-enabled Java AST analyzers while preserving byte-identical parse trees for standard Java.
- **Cryptographic supply-chain provenance**: Staging, OIDC signing (`sign-bottles.yml@refs/heads/main`), and fast-forward publishing are privilege-separated across workflows and verifiable online (`brew verify`, `HOMEBREW_VERIFY_ATTESTATIONS=1`) or air-gapped offline (`scripts/verify-provenance.sh --offline`).

## Capability Domains

<!-- BEGIN ABOUT_CAPABILITY_DOMAINS -->
<!-- Auto-generated from docs/catalog/taxonomy.json and docs/packages/*/{card,cask-card}.md by scripts/assemble-readme.sh. Do not edit manually. -->

1. **Code Search, Structural AST & Safe Editing** (`15` formulae) — Valhalla-aware Java AST analyzers, codebase call graphs, structural Git review, trigram/hybrid code search, and hash-anchored or staged Tree-sitter editing CLI/MCP servers
2. **Language Servers & Formal Proof Bridges** (`12` formulae) — stdio language servers for Rust, Python, Go, TypeScript, Java, and prose, plus local-first Lean 4 LSP and warm-REPL formal proof MCP servers
3. **Agent Memory, Document Search & Token Compression** (`10` formulae) — local knowledge graphs, cross-session memory, BM25 and vector retrieval for Markdown and mixed document collections, and CLI output compression
4. **Multi-Agent Orchestration, Messaging & Workspaces** (`12` formulae) — multi-agent control planes, agent mail servers, Tailscale MCP relays, pub/sub NATS buses, terminal session multiplexers, Git worktrees, and Beads task graphs
5. **Agent Skills, Personas & Design Intelligence** (`10` formulae) — tap skill registrar (`aitools-skills`), skill managers/compilers/optimizers, native OpenAPM (`pkgshare/apm/<formula>/`) skill packs, multi-division persona catalogs, UI/UX & editorial diagram intelligence, and generated Go CLI catalogs
6. **Evaluation Harnesses & OpenTelemetry Observability** (`9` formulae) — subscription-first multi-CLI skill/harness evaluation (`artagon-skills-eval`), live coding-agent trial runners, workflow/skill benchmarkers, versioned skill registries, and local OTLP trace collectors, cross-harness telemetry & memory, and workbenches
7. **Coding Agents, Subscription Gateways & AI Companions** (`4` formulae) — subscription-first OAuth routers, terminal coding agents without API-key spend, and agent-native learning companions
8. **Governance, Security Hooks, Templating & Build Speed** (`7` formulae) — ADR governance, Vale prose linting, credential-guarding hooks, sandboxed MiniJinja CLI and Python 3 template engines, content-addressed build caches, and statistical CLI benchmarking
9. **macOS Native Desktop Casks** (`7` casks) — signed and notarized macOS apps for terminals, automation, Markdown, personas, learning, design, and AI usage monitoring
<!-- END ABOUT_CAPABILITY_DOMAINS -->

Compare [CLI and MCP editing tools](README.md#editing-tool-comparison) for
structural rewrites, staged refactoring, and hash-verified patches.
Use the [language server reference](README.md#language-server-reference) for
stdio launch commands and the [Markdown search pilot](README.md#markdown-search-pilot)
to evaluate `ir`, GrooveSeek, Meme, and QRST alongside QMD.
Before upgrading Beads, [back up each store and coordinate the migration](README.md#4-multi-agent-orchestration-messaging--workspaces).

## Packaged Tools

<!-- BEGIN ABOUT_INVENTORY -->
<!-- Auto-generated from Formula/*.rb and Casks/*.rb by scripts/update-tap-docs.sh (and refreshed automatically by publish.yml). Do not edit manually. -->

This tap currently packages **86** tools: **79** formulae (**78** bottled, **1** source-only) and **7** macOS casks.

| Tool | Kind | Version | License | Bottles | Summary |
| :--- | :--- | :--- | :--- | :--- | :--- |
| [`adrkit`](Formula/adrkit.rb) | Formula | `0.20.0_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [mbeacom/adrkit](https://github.com/mbeacom/adrkit) — Architecture governance CLI and MCP server for AI coding agents |
| [`agency-agents`](Formula/agency-agents.rb) | Formula | `2026.12.03` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [msitarzewski/agency-agents](https://github.com/msitarzewski/agency-agents) — Specialized AI agent persona catalog and multi-tool installer |
| [`agent-beacon`](Formula/agent-beacon.rb) | Formula | `1.4.1` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Asymptote-Labs/agent-beacon](https://github.com/Asymptote-Labs/agent-beacon) — Local-first cross-harness agent telemetry, memory, and MCP server |
| [`agent-mail`](Formula/agent-mail.rb) | Formula | `0.3.41_1` | Custom (`LICENSE`) | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Dicklesworthstone/mcp_agent_mail_rust](https://github.com/Dicklesworthstone/mcp_agent_mail_rust) — Asynchronous coordination MCP server and CLI for AI coding agents |
| [`agent-skills`](Formula/agent-skills.rb) | Formula | `0.6.19` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) — Production-grade software engineering skills and checklists for AI agents |
| [`agent-tincan`](Formula/agent-tincan.rb) | Formula | `0.36.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [agenttincan.com](https://agenttincan.com) — Tailscale-based relay and MCP bridge for AI agent collaboration |
| [`agenthooks`](Formula/agenthooks.rb) | Formula | `0.7.7` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [speakeasy-api/agenthooks](https://github.com/speakeasy-api/agenthooks) — Cross-agent hook Go library and credential-scanning hook runner |
| [`agentsync`](Formula/agentsync.rb) | Formula | `1.54.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [dallay/agentsync](https://github.com/dallay/agentsync) — Sync AI agent configurations and MCP servers via symbolic links |
| [`aitools-skills`](Formula/aitools-skills.rb) | Formula | `0.1.1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [artagon/aitools-skills](https://github.com/artagon/aitools-skills) — Offline-first Homebrew agent skill registrar for artagon/aitools |
| [`arize-phoenix`](Formula/arize-phoenix.rb) | Formula | `23.0.0` | `Elastic-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [arize.com/docs/phoenix](https://arize.com/docs/phoenix) — Local-first OpenTelemetry AI observability and evaluation server |
| [`artagon-skills-eval`](Formula/artagon-skills-eval.rb) | Formula | `0.2.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [artagon/artagon-skills-eval](https://github.com/artagon/artagon-skills-eval) — Subscription-first multi-CLI skill and harness evaluation suite |
| [`ast-bro`](Formula/ast-bro.rb) | Formula | `4.10.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [aeroxy/ast-bro](https://github.com/aeroxy/ast-bro) — Code navigation, structural rewrites, and hybrid search CLI and MCP server |
| [`ast-grep-mcp`](Formula/ast-grep-mcp.rb) | Formula | `0.0.2` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [spiritledsoftware/ast-grep-mcp](https://github.com/spiritledsoftware/ast-grep-mcp) — Local MCP server for ast-grep structural search and rewrites |
| [`ast-grep-valhalla`](Formula/ast-grep-valhalla.rb) | Formula | `0.51.3` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [ast-grep.github.io](https://ast-grep.github.io/) — Code searching, linting, rewriting with a Valhalla-aware Java grammar |
| [`autoswarm`](Formula/autoswarm.rb) | Formula | `0.1.2` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [HKUDS/AutoSwarm](https://github.com/HKUDS/AutoSwarm) — Coordinate installed coding agents from one conversation |
| [`basic-memory`](Formula/basic-memory.rb) | Formula | `1.1.0` | `AGPL-3.0-or-later` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [basicmachines-co/basic-memory](https://github.com/basicmachines-co/basic-memory) — Local-first knowledge graph and stdio MCP server for AI agents |
| [`bd`](Formula/bd.rb) | Formula | `1.4.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [gastownhall/beads](https://github.com/gastownhall/beads) — Git-backed graph issue tracker for AI coding agents |
| [`br`](Formula/br.rb) | Formula | `0.7.6_1` | Custom (`LICENSE`) | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Dicklesworthstone/beads_rust](https://github.com/Dicklesworthstone/beads_rust) — Local-first issue tracker for AI coding agents |
| [`bv`](Formula/bv.rb) | Formula | `0.29.1` | Custom (`LICENSE`) | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Dicklesworthstone/beads_viewer](https://github.com/Dicklesworthstone/beads_viewer) — Graph-aware terminal viewer and triage engine for Beads projects |
| [`cairn`](Formula/cairn.rb) | Formula | `0.2.1` | `AGPL-3.0-only` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [oritera/Cairn](https://github.com/oritera/Cairn) — Blackboard fact-intent graph server and dispatcher for AI agents |
| [`ck`](Formula/ck.rb) | Formula | `0.8.1_1` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [BeaconBay/ck](https://github.com/BeaconBay/ck) — Local semantic and hybrid BM25 code search with an MCP server |
| [`claude-mem`](Formula/claude-mem.rb) | Formula | `17.3.7` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [thedotmack/claude-mem](https://github.com/thedotmack/claude-mem) — Persistent cross-session memory CLI and local MCP server for coding agents |
| [`codesearch`](Formula/codesearch.rb) | Formula | `1.9.9` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [flupkede/codesearch](https://github.com/flupkede/codesearch) — Multi-repo semantic code search CLI and MCP server |
| [`deeptutor`](Formula/deeptutor.rb) | Formula | `1.7.6` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [HKUDS/DeepTutor](https://github.com/HKUDS/DeepTutor) — Agent-native intelligent learning companion CLI and SDK |
| [`diagram-design`](Formula/diagram-design.rb) | Formula | `2.6.235` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [cathrynlavery/diagram-design](https://github.com/cathrynlavery/diagram-design) — Editorial HTML and SVG diagram skill across 54 types for AI coding agents |
| [`entire-graph`](Formula/entire-graph.rb) | Formula | `0.6.0_1` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [entireio/entire-graph](https://github.com/entireio/entire-graph) — Deterministic local code graph for coding agents |
| [`fff-mcp`](Formula/fff-mcp.rb) | Formula | `0.11.0_1` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [dmtrKovalenko/fff](https://github.com/dmtrKovalenko/fff) — Fast, frecency-ranked file search MCP server for AI agents |
| [`gopls`](Formula/gopls.rb) | Formula | `0.25.0` | `BSD-3-Clause` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [go.dev/gopls](https://go.dev/gopls/) — Official Go language server and stdio MCP server |
| [`grooveseek`](Formula/grooveseek.rb) | Formula | `1.24.3` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [alphabet-h/grooveseek](https://github.com/alphabet-h/grooveseek) — Local hybrid search and MCP for mixed document collections |
| [`hashline`](Formula/hashline.rb) | Formula | `0.10.0` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [quangdang46/hashline](https://github.com/quangdang46/hashline) — Hash-anchored line editing for AI coding agents |
| [`herdr`](Formula/herdr.rb) | Formula | `0.9.5_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [herdrdev/herdr](https://github.com/herdrdev/herdr) — Multiplexed terminal manager for AI coding agent sessions |
| [`hindsight`](Formula/hindsight.rb) | Formula | `1.3.2` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [vectorize-io/hindsight](https://github.com/vectorize-io/hindsight) — Semantic agent memory CLI and local MCP server |
| [`hyperfine`](Formula/hyperfine.rb) | Formula | `2.0.0` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [sharkdp/hyperfine](https://github.com/sharkdp/hyperfine) — Command-line benchmarking tool |
| [`inspect-ai`](Formula/inspect-ai.rb) | Formula | `0.3.297` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [inspect.aisi.org.uk](https://inspect.aisi.org.uk/) — Agentic LLM evaluation harness bundling Inspect SWE and MLflow hooks |
| [`ir`](Formula/ir.rb) | Formula | `0.19.3` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [vlwkaos/ir](https://github.com/vlwkaos/ir) — Local Markdown search with BM25, vector retrieval, and MCP |
| [`java-index`](Formula/java-index.rb) | Formula | `0.1.4` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [slgobinath/java-index](https://github.com/slgobinath/java-index) — Shared Java code index with LSP and MCP servers |
| [`jdtls`](Formula/jdtls.rb) | Formula | `1.64.0` | `EPL-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [eclipse-jdtls/eclipse.jdt.ls](https://github.com/eclipse-jdtls/eclipse.jdt.ls) — Eclipse Java language server for Maven and Gradle workspaces |
| [`kache`](Formula/kache.rb) | Formula | `2.5.1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [kunobi-ninja/kache](https://github.com/kunobi-ninja/kache) — Zero-copy, content-addressed build cache for Rust, C/C++, and CUDA |
| [`langfuse-cli`](Formula/langfuse-cli.rb) | Formula | `1.4.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [langfuse/langfuse-cli](https://github.com/langfuse/langfuse-cli) — Command-line client for Langfuse API and versioned agent skills |
| [`lean-lsp-mcp`](Formula/lean-lsp-mcp.rb) | Formula | `0.33.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [oOo0oOo/lean-lsp-mcp](https://github.com/oOo0oOo/lean-lsp-mcp) — MCP server for Lean 4 theorem proving via Language Server Protocol |
| [`lean-probe`](Formula/lean-probe.rb) | Formula | `0.4.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [epfl-lara/LeanProbe](https://github.com/epfl-lara/LeanProbe) — Fast Lean 4 proof feedback CLI and warm-REPL stdio MCP server |
| [`magpie`](Formula/magpie.rb) | Formula | `0.1.6288` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [usemagpie.ai](https://usemagpie.ai) — Subscription-first local gateway and router for AI coding agents |
| [`meme`](Formula/meme.rb) | Formula | `1.0.0` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [qntx/meme](https://github.com/qntx/meme) — Local Markdown retrieval CLI and MCP server ported from QMD |
| [`minijinja-cli`](Formula/minijinja-cli.rb) | Formula | `3.1.0_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [mitsuhiko/minijinja](https://github.com/mitsuhiko/minijinja) — Render Jinja2 templates directly from the command-line to stdout |
| [`mlflow`](Formula/mlflow.rb) | Formula | `3.18.1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [mlflow.org](https://mlflow.org) — AI evaluation, trace, dataset, and skill registry platform with agent CLIs |
| [`morfx`](Formula/morfx.rb) | Formula | `0.4.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [oxhq/morfx](https://github.com/oxhq/morfx) — Tree-sitter code transformations with staged review and a stdio MCP server |
| [`nats-server`](Formula/nats-server.rb) | Formula | `2.15.3` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [nats.io](https://nats.io) — Lightweight cloud messaging system |
| [`nats`](Formula/nats.rb) | Formula | `0.5.2_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [nats-io/natscli](https://github.com/nats-io/natscli) — Utility to interact with and manage NATS messaging systems |
| [`omp`](Formula/omp.rb) | Formula | `19.5.1` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [omp.sh](https://omp.sh) — Terminal AI coding agent with Rust native core, LSP, and DAP |
| [`openlit`](Formula/openlit.rb) | Formula | `2.2.0` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [openlit/openlit](https://github.com/openlit/openlit) — OpenTelemetry collector CLI for AI coding agents |
| [`openviking`](Formula/openviking.rb) | Formula | `0.5.8` | `AGPL-3.0-only` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [volcengine/OpenViking](https://github.com/volcengine/OpenViking) — Agent-native context database for AI memory, RAG, and skills |
| [`paperclip`](Formula/paperclip.rb) | Formula | `2026.1207.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [paperclip.ing](https://paperclip.ing) — Open-source orchestration platform and CLI for teams of AI agents |
| [`phoenix-cli`](Formula/phoenix-cli.rb) | Formula | `1.27.0` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [arize.com/docs/phoenix](https://arize.com/docs/phoenix) — Command-line trace, dataset, experiment, and agent setup client for Phoenix |
| [`pi-agent-rust`](Formula/pi-agent-rust.rb) | Formula | `0.9.0` | Custom (`LICENSE`) | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Dicklesworthstone/pi_agent_rust](https://github.com/Dicklesworthstone/pi_agent_rust) — Safe-Rust AI coding agent CLI with hashline editing |
| [`printing-press-library`](Formula/printing-press-library.rb) | Formula | `0.1.27` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [printingpress.dev](https://printingpress.dev) — Catalog and installer CLI for Printing Press-generated Go CLIs and skills |
| [`projections`](Formula/projections.rb) | Formula | `0.5.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [githubnext/projections](https://github.com/githubnext/projections) — Compare codebase structure across Git revisions |
| [`pyrefly`](Formula/pyrefly.rb) | Formula | `1.5.3` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [pyrefly-org/pyrefly](https://github.com/pyrefly-org/pyrefly) — Python type checker and stdio language server |
| [`python-minijinja`](Formula/python-minijinja.rb) | Formula | `3.1.0_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [mitsuhiko/minijinja](https://github.com/mitsuhiko/minijinja) — Python bindings for the MiniJinja Rust template engine |
| [`qmd`](Formula/qmd.rb) | Formula | `2.9.0_3` | `MIT` | source | [tobi/qmd](https://github.com/tobi/qmd) — On-device hybrid BM25 and vector search CLI and MCP server |
| [`qrst`](Formula/qrst.rb) | Formula | `0.1.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [vectorian-rs/qrst](https://github.com/vectorian-rs/qrst) — Local Markdown search CLI with keyword and vector retrieval |
| [`ripwire`](Formula/ripwire.rb) | Formula | `0.7.1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [redhat-et/ripwire](https://github.com/redhat-et/ripwire) — Codebase symbol maps and call graphs for AI agents |
| [`rs-gopls`](Formula/rs-gopls.rb) | Formula | `0.1.1` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [o0olele/rs-gopls](https://github.com/o0olele/rs-gopls) — Rust language server for navigating and editing Go |
| [`rust-analyzer`](Formula/rust-analyzer.rb) | Formula | `2026-12-07` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [rust-lang/rust-analyzer](https://github.com/rust-lang/rust-analyzer) — Rust language server for Cargo projects |
| [`rust-fs-mcp`](Formula/rust-fs-mcp.rb) | Formula | `0.4.8` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [jungho-dev/rust-fs-mcp](https://github.com/jungho-dev/rust-fs-mcp) — Local filesystem MCP server with ast-grep pattern replacement |
| [`rust-glancer`](Formula/rust-glancer.rb) | Formula | `0.5.3` | `MIT OR Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [rust-glancer/rust-glancer](https://github.com/rust-glancer/rust-glancer) — Rust language server with a disk-backed semantic index |
| [`skillfile`](Formula/skillfile.rb) | Formula | `1.10.0` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [eljulians/skillfile](https://github.com/eljulians/skillfile) — Declarative package manager for AI coding agent skills |
| [`skillopt`](Formula/skillopt.rb) | Formula | `0.2.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [microsoft/SkillOpt](https://github.com/microsoft/SkillOpt) — Text-space optimizer and offline sleep consolidation for AI agent skills |
| [`skillprism`](Formula/skillprism.rb) | Formula | `0.6.0` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [Tuvren/skillprism](https://github.com/Tuvren/skillprism) — Template compiler for multi-harness AI coding agent skills |
| [`squeez`](Formula/squeez.rb) | Formula | `1.50.0_1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [claudioemmanuel/squeez](https://github.com/claudioemmanuel/squeez) — Token compressor and stdio MCP server for AI coding agents |
| [`tgrep`](Formula/tgrep.rb) | Formula | `1.3.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [microsoft/tgrep](https://github.com/microsoft/tgrep) — Trigram-indexed grep for fast regex search in large codebases |
| [`tree-sitter-java-valhalla`](Formula/tree-sitter-java-valhalla.rb) | Formula | `0.23.5` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [tree-sitter/tree-sitter-java](https://github.com/tree-sitter/tree-sitter-java) — Tree-sitter Java grammar with JDK 28 Valhalla value classes and records |
| [`trueline-mcp`](Formula/trueline-mcp.rb) | Formula | `2.13.1` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [rjkaes/trueline-mcp](https://github.com/rjkaes/trueline-mcp) — Hash-anchored file editing CLI and stdio MCP server |
| [`ty`](Formula/ty.rb) | Formula | `1.4.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [astral-sh/ty](https://github.com/astral-sh/ty) — Python type checker and stdio language server |
| [`typescript`](Formula/typescript.rb) | Formula | `7.0.2` | `Apache-2.0` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [www.typescriptlang.org](https://www.typescriptlang.org/) — Native TypeScript compiler and stdio language server |
| [`ui-ux-pro-max-cli`](Formula/ui-ux-pro-max-cli.rb) | Formula | `2.15.0_1` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) — UI/UX design intelligence CLI, searchable database, and agent skills |
| [`vale-ls`](Formula/vale-ls.rb) | Formula | `0.6.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [vale-cli/vale-ls](https://github.com/vale-cli/vale-ls) — Official Vale language server for prose diagnostics and quick fixes |
| [`vale`](Formula/vale.rb) | Formula | `3.31.0` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [vale.sh](https://vale.sh/) — Syntax-aware prose linter with official coding-agent plugins |
| [`waza`](Formula/waza.rb) | Formula | `0.42.5` | `MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [microsoft.github.io/waza](https://microsoft.github.io/waza/) — Evaluate and benchmark AI agent workflows, custom agents, and skills |
| [`worktrunk`](Formula/worktrunk.rb) | Formula | `0.84.0` | `Apache-2.0 OR MIT` | `arm64_tahoe` · `arm64_linux` · `x86_64_linux` | [worktrunk.dev](https://worktrunk.dev) — CLI for Git worktree management, designed for parallel AI agent workflows |
| [`agency-agents`](Casks/agency-agents.rb) | Cask | `0.3.3` | — | macOS cask | [agencyagents.app](https://agencyagents.app/) — Native desktop manager for installing and tracking AI agent personas |
| [`deeptutor`](Casks/deeptutor.rb) | Cask | `1.7.6` | — | macOS cask | [HKUDS/DeepTutor](https://github.com/HKUDS/DeepTutor) — Agent-native intelligent learning companion desktop app |
| [`ghostty`](Casks/ghostty.rb) | Cask | `1.4.0` | — | macOS cask | [ghostty.org](https://ghostty.org/) — Terminal emulator that uses platform-native UI and GPU acceleration |
| [`hammerspoon`](Casks/hammerspoon.rb) | Cask | `1.1.1` | — | macOS cask | [www.hammerspoon.org](https://www.hammerspoon.org/) — Desktop automation application |
| [`headroom-zantos`](Casks/headroom-zantos.rb) | Cask | `1.8.5,52` | — | macOS cask | [headroom.zantos.co](https://headroom.zantos.co/) — Menu bar monitor for AI usage limits and API spend |
| [`markdown-preview`](Casks/markdown-preview.rb) | Cask | `0.0.77` | — | macOS cask | [markdownpreview.app](https://markdownpreview.app/) — Markdown previewer with bundled Quick Look extension |
| [`open-design`](Casks/open-design.rb) | Cask | `0.27.4` | — | macOS cask | [open-design.ai](https://open-design.ai/) — Collaborative AI design agent workspace |
<!-- END ABOUT_INVENTORY -->

## Pipeline & Verification

- **Continuous verification**: Pull requests run `lint` (`ubuntu-24.04`), structural `ast-grep` rules ([`sgconfig.yml`](sgconfig.yml)), isolated `bats-core` suites (including OpenAPM plugin packaging and hook tests in [`tests/plugin_apm_packaging.bats`](tests/plugin_apm_packaging.bats) and tap documentation completeness checks in [`tests/tap_docs.bats`](tests/tap_docs.bats)), and Linux `brew test-bot` builds (`ubuntu-24.04`, `ubuntu-24.04-arm`) via [`.github/workflows/tests.yml`](.github/workflows/tests.yml), opting into `macos-26` (`arm64_tahoe`) bottle builds via `include_macos=true` or the `build-macos-bottles` PR label before publishing.
- **OpenAPM and native marketplaces** package 21 opt-in plugins with skills for supported tools. The [editing](plugins/artagon-code-editing/README.md), [language servers](plugins/artagon-language-servers/README.md), [document search](plugins/artagon-document-search/README.md), [Projections](plugins/artagon-projections/README.md), and [Vale](plugins/artagon-vale/README.md) bundles cover 22 tools, and four formal-verification bundles ([Dafny](plugins/artagon-dafny/README.md), [Lean](plugins/artagon-lean/README.md), [TLA+](plugins/artagon-tlaplus/README.md), and clean-room MIT [Code Proof](plugins/artagon-code-proof/README.md)) add passive doctors, deterministic anti-cheat audits, and read-only auditor subagents. The Vale formula stages [four official Vale plugins](README.md#vale-agent-plugins).
- **Automated publishing & daily livecheck**: Bottles are attested via [`.github/workflows/sign-bottles.yml`](.github/workflows/sign-bottles.yml), published atomically through [`.github/workflows/publish.yml`](.github/workflows/publish.yml) (with backfill via [`.github/workflows/attest.yml`](.github/workflows/attest.yml)), and checked daily for upstream releases via [`.github/workflows/autobump.yml`](.github/workflows/autobump.yml).

## Quick Links

- [`README.md`](README.md) — quickstart, 9-domain taxonomy, card-assembled formula catalog, MCP server registration, bundled skills, repo-hosted OpenAPM plugins, and bottle provenance table
- [`apm.yml`](apm.yml) and [`plugins/`](plugins) contain the OpenAPM catalog and 21 plugin bundles (`artagon-{agent-beacon,ast-grep,basic-memory,ck,code-editing,code-proof,dafny,document-search,entire-graph,fff,herdr,hindsight,language-servers,lean,minijinja,projections,qmd,squeez,tgrep,tlaplus,vale}`).
- [`docs/packages/README.md`](docs/packages/README.md) & [`docs/catalog/taxonomy.json`](docs/catalog/taxonomy.json) — per-package cards (`card.md` / `cask-card.md`), 9-domain taxonomy manifest, and in-depth `AGENTS.md` guides
- [`AGENTS.md`](AGENTS.md) & [`CLAUDE.md`](CLAUDE.md) — tap maintenance contract for contributors and coding agents
- [`TOOLS.md`](TOOLS.md) & [`docs/ast-grep.md`](docs/ast-grep.md) — code-intelligence tool routing, static-analysis boundaries, and structural rules
- [`docs/agent-context.md`](docs/agent-context.md) — formula hardening, Valhalla grammar patch, autobump mechanics, bottle publishing, and workflow security
- [`tests/README.md`](tests/README.md) — isolated `/bin/bash` 3.2 and Bash 5+ installer and provenance `bats-core` test suites
- [`scripts/verify-provenance.sh`](scripts/verify-provenance.sh), [`scripts/update-tap-docs.sh`](scripts/update-tap-docs.sh), [`scripts/assemble-readme.sh`](scripts/assemble-readme.sh), & [`scripts/autobump.sh`](scripts/autobump.sh) — online/air-gapped provenance verifier, deterministic `README.md`/`ABOUT.md` inventory & card assemblers, and `brew livecheck` rewriter

## Topics

`homebrew` `homebrew-tap` `ai-agents` `coding-agents` `mcp` `mcp-server` `agent-memory` `agent-skills` `code-search` `ast-grep` `tree-sitter` `java-valhalla` `opentelemetry` `llm-evaluation` `slsa` `sigstore` `cosign` `sbom` `build-provenance` `claude-code` `codex-cli` `copilot-cli` `antigravity-cli`

## Authors & License

Maintained by Artagon & Giedrius Trumpickas. Tap scripts, rules, and formula definitions are licensed under `MIT`. Packaged tools ship under their respective upstream licenses (standard SPDX licenses or custom-rider licenses installed at `$(brew --prefix <formula>)/LICENSE`); run `brew info artagon/aitools/<formula>` for per-formula license details.
