# Package Configuration & `AGENTS.md` Guides

Each guide below gives AI coding agents and operators the exact config file paths, environment variables, upstream defaults vs. `artagon/aitools` tap-hardened defaults, network/telemetry posture, opt-in activation commands, and caveats for each packaged tool.

Formulas that include a package guide install a local copy at `$(brew --prefix <formula>)/share/doc/<formula>/AGENTS.md`. Published 3-OS formula bottles (`arm64_tahoe`, `arm64_linux`, `x86_64_linux`) carry SLSA v1 and Sigstore provenance verifiable via `HOMEBREW_VERIFY_ATTESTATIONS=1` or [`scripts/verify-provenance.sh`](../../scripts/verify-provenance.sh).

| Package | Kind | Domain | Guide |
| :--- | :--- | :--- | :--- |
| `agency-agents` | Formula + Cask | 4 (Skills/Personas) · 8 (macOS Casks) | [`docs/packages/agency-agents/AGENTS.md`](agency-agents/AGENTS.md) |
| `agent-skills` | Formula | 4 (Skills/Personas) | [`docs/packages/agent-skills/AGENTS.md`](agent-skills/AGENTS.md) |
| `agent-tincan` | Formula | 3 (Multi-Agent Messaging) | [`docs/packages/agent-tincan/AGENTS.md`](agent-tincan/AGENTS.md) |
| `deeptutor` | Formula + Cask | 6 (AI Companions) · 8 (macOS Casks) | [`docs/packages/deeptutor/AGENTS.md`](deeptutor/AGENTS.md) |
| `diagram-design` | Formula | 4 (Design Intelligence) | [`docs/packages/diagram-design/AGENTS.md`](diagram-design/AGENTS.md) |
| `headroom-zantos` | Cask | 8 (macOS Casks) | [`docs/packages/headroom-zantos/AGENTS.md`](headroom-zantos/AGENTS.md) |
| `open-design` | Cask | 8 (macOS Casks) | [`docs/packages/open-design/AGENTS.md`](open-design/AGENTS.md) |
| `openviking` | Formula | 2 (Memory & Context DBs) | [`docs/packages/openviking/AGENTS.md`](openviking/AGENTS.md) |
| `paperclip` | Formula | 3 (Multi-Agent Orchestration) | [`docs/packages/paperclip/AGENTS.md`](paperclip/AGENTS.md) |
| `printing-press-library` | Formula | 4 (CLI Catalogs) | [`docs/packages/printing-press-library/AGENTS.md`](printing-press-library/AGENTS.md) |
| `ui-ux-pro-max-cli` | Formula | 4 (Design Intelligence) | [`docs/packages/ui-ux-pro-max-cli/AGENTS.md`](ui-ux-pro-max-cli/AGENTS.md) |

For offline inspection after installing any formula that installs a package guide (including `aitools-skills`), read `$(brew --prefix <formula>)/share/doc/<formula>/AGENTS.md` or run `brew info artagon/aitools/<formula>`.

Compare [editing tools](../../README.md#editing-tool-comparison) for AST rewrites,
count-checked replacements, and line or range references.
See the [language server reference](../../README.md#language-server-reference)
for editor launch commands and the [Markdown search pilot](../../README.md#markdown-search-pilot)
for the QMD alternatives.

See [Bundled Agent Skills & Plugins](../../README.md#bundled-agent-skills--plugins)
for the 17 repo-hosted OpenAPM plugins and passive `pkgshare` bundles.
The [code editing](../../plugins/artagon-code-editing/README.md),
[language server](../../plugins/artagon-language-servers/README.md),
[document search](../../plugins/artagon-document-search/README.md),
[Projections](../../plugins/artagon-projections/README.md), and
[Vale](../../plugins/artagon-vale/README.md) plugins provide tool-specific
skills. Vale also stages the [official agent marketplace](../../README.md#vale-agent-plugins).

For tap-wide hardening, bottle provenance, and maintenance invariants, see [`docs/agent-context.md`](../agent-context.md).
