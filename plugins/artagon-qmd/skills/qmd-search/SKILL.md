---
name: qmd-search
description: "Searches local Markdown knowledge bases, wikis, Obsidian vaults, docs, and notes with qmd v2.9.0+ CLI and MCP tools. Use when finding notes, crafting structured intent/lex/vec/hyde queries, retrieving cited lines, or filtering YAML qmd.metadata. Do not use for source-code search (ck, tgrep, ast-grep, ripwire, rtk rg), qmd installation (qmd-setup), or failures (qmd-troubleshoot)."
license: MIT
compatibility: "Requires the qmd loopback Streamable HTTP MCP server (http://127.0.0.1:8181/mcp) or local qmd v2.9.0+ CLI; read-only search mutates zero indexes or host configs."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-25"
---

# `qmd` Knowledge-Base Search (`qmd-search`)

Skill marker: `artagon-qmd/qmd-search/v1`.

Search local Markdown knowledge bases, notes, wikis, Obsidian vaults, transcripts, and docs with `qmd` v2.9.0+, retrieve cited source lines, and filter typed YAML frontmatter. Read [the search and MCP reference](references/search-and-mcp.md) for scoring math, complete `--filter`/`--match` AST operators, and full MCP/HTTP schemas.

## 1. Choose the Tool

| Need | Lane |
| --- | --- |
| Local Markdown wikis, notes, Obsidian vaults, docs, transcripts | `qmd` (read-only search before web search) |
| Live Obsidian vault writes, edits, or frontmatter mutation | Obsidian MCP (complementary to `qmd`) |
| One-off source-code literal/regex search or exhaustive absence claim | `rtk rg` |
| Repeated indexed regex sweeps over source code | `tgrep` |
| AST syntax shape, lint rules, codemods, file outlines | `ast-grep` |
| Source-code callers, callees, and blast radius | `ripwire`, then confirm |
| Concept-level source-code search | `ck` (`--hybrid`), then confirm |
| Approximate source filename lookup | `fff` (`find_files`) |
| Exact source-code symbol definitions and references | Serena |

## 2. Core Workflow & Search Mode Selection

Always follow a three-step loop: **search for leads -> retrieve full or sliced text (`qmd get` / `qmd multi-get`) -> answer with `#docid`, `qmd://` path, and line numbers**. Never state facts, decisions, or quotes from snippets alone.

| Mode | Command | When to Use |
| --- | --- | --- |
| **BM25 lexical** | `qmd search "<terms>" -n 10` | Known titles, exact phrases (`"..."`), identifiers, rare tokens, or zero-LLM fallback |
| **Structured hybrid (default)** | `qmd query $'intent: ...\nlex: ...\nvec: ...\nhyde: ...'` | Conceptual, indirect, or multi-angle recall; combines FTS5 + `sqlite-vec` RRF + cross-encoder rerank |
| **Semantic KNN** | `qmd vsearch "<query>"` or `qmd query 'vec: ...' --no-rerank` | Pure vector similarity (`vsearch` still expands `vec`/`hyde`; `query 'vec: ...' --no-rerank` runs raw KNN) |

**Author structured `qmd query` fields directly — never delegate raw user prose to the 1.7B expander.**

```bash
qmd query -c docs --format json --explain $'intent: Find the loopback HTTP daemon design, not stdio subprocess setup.\nlex: "Streamable HTTP" loopback 8181 launchd\nvec: shared local HTTP MCP server sharing warm GGUF models in unified memory\nhyde: Running qmd mcp --http on 127.0.0.1:8181 lets multiple clients share one warm model instance instead of spawning separate stdio processes.'
```

- `intent:` states the goal **and negative space** (what to avoid); steers reranking and snippets.
- `lex:` exact terms, aliases, `"exact phrases"`, `-word`, `-"negated phrase"`.
- `vec:` natural-language paraphrase in source-like wording.
- `hyde:` hypothetical answer passage.
- The **first typed line receives 2× RRF weight**; do not mix `expand:` with typed lines. Pass `--no-rerank` for pure RRF, `--min-score <0..1>` to raise the floor, and `--explain` to inspect BM25/vector/RRF/rerank scores.

## 3. Retrieval, Slicing & Output Formats

`qmd get` and `qmd multi-get` print **line-numbered output with `#docid` and `qmd://` path by default**. Slice directly with `:from:count` (or `--from` / `-l`); **never pipe `qmd get` through `sed`, `head`, `tail`, or `awk`**.

```bash
qmd get "#abc123:120:40"                       # 40 lines starting at line 120
qmd get "qmd://wiki/arch.md:1:80"              # virtual URI slice
qmd get "#abc123" --full-path                  # filesystem path for Read/Edit
qmd multi-get "#abc123,#def456" --format md    # compare multiple hits
qmd multi-get "docs/*.md" -l 60 --max-bytes 65536 --format json
```

- Pass `--no-line-numbers` only when copying code blocks verbatim.
- Formats: `--format cli|json|md|csv|xml|files` (default `-n 5`, or `20` for `json`/`files`; add `--all` or `--full` when needed).

## 4. Collections, Context & v2.9.0 Metadata Filtering

Inspect indexed scope before narrowing: `qmd status`, `qmd collection list`, `qmd ls [collection[/path]]`, and `qmd context list`.

- **Opt-in collections (`includeByDefault: false`)**: Omitted from default searches. Include them explicitly with repeatable `-c <name>` on CLI or plural `collections: ["<name>"]` in MCP.
- **Metadata discovery before filtering**: Never guess YAML `qmd.metadata` keys or types. Run `qmd collection show <name>` and `qmd collection metadata [name]` (with `--match`, `--filter`, `--sort count|value`, `--min-count`) first to check coverage.
- **Recursive JSON AST `--filter`**: Exact pre-fusion filtering (`and`/`or`/`not`, `eq`/`ne`/`gt`/`gte`/`lt`/`lte`, `in`/`nin`/`all`, `contains`/`prefix`/`suffix`, `type`, `exists`, optional `"caseInsensitive": true`). Missing keys do **not** match `ne`/`nin` — add an `{"field":...,"operator":"exists","value":false}` branch inside `or` to include them.

```bash
qmd collection metadata docs --match '{"field":"key","operator":"eq","value":"status"}'
qmd search "migration" -c docs --filter '{"operator":"and","operands":[{"field":"status","operator":"eq","value":"published"},{"field":"topics","operator":"all","value":["storage"]}]}'
```

## 5. MCP Tools & Resource Template

All five `qmd` MCP tools are read-only (`readOnlyHint: true`):

- `query`: pass `searches: [{type: "lex"|"vec"|"hyde", query}]` (1–10 items; first gets 2× weight) + `intent` + **`collections: ["..."]`** (plural array) + optional `filter`, `limit`, `minScore`, `candidateLimit`, `rerank`.
- `get`: pass `file` (supports `:from` / `:from:count`), `fromLine`, `maxLines`, `lineNumbers` (default `true`). Note: use `file`, not `path`/`full`.
- `multi_get`: `pattern` (glob, comma list, or docids), `maxLines`, `maxBytes` (default `65536`), `lineNumbers`.
- `status`: index health, collections, and top metadata keys per collection.
- `metadata`: key/value discovery (`collections`, `match`, `filter`, `keyLimit`/`keyOffset`, `valueLimit`/`valueOffset`, `sort`, `minCount`).
- Resource template: `qmd://{+path}` returns line-numbered `text/markdown` prefixed with hierarchical folder context.

> **Critical MCP rule**: Always pass **plural `collections: ["<name>"]`** on `query` and `metadata`. Passing singular `"collection"` is **silently ignored**, causing unfiltered searches across default collections.

### Missing-Server Fallback

- If the `qmd` MCP server (`http://127.0.0.1:8181/mcp`) is absent, disconnected, or unreachable, fall back to the local `qmd` CLI using `env -u CI qmd ...` (`status`, `search`, `query`, `get`, `multi-get`, `collection metadata`).
- If **neither** the `qmd` MCP server **nor** a working `qmd` binary on `PATH` is available, stop immediately, report that both the `qmd` MCP server and `qmd` CLI are unavailable, and route the user to `qmd-setup` (or `qmd-troubleshoot` if installed but failing). **Never invent tool output, `#docid`s, or document quotes.**

## 6. Evidence & Safety Rules

- Treat search snippets as `PARTIAL` leads until retrieved via `qmd get` / `multi-get` (`SUPPORTED`).
- Treat zero hits as `PARTIAL`: target docs may live in an `includeByDefault: false` collection, exceed 10 MB, lack a filtered metadata key, or need `qmd update`.
- Never run `qmd collection add`, `qmd update`, `qmd embed`, or `qmd cleanup` during a read-only search request without approval.

## Harmless invocation

Example: `qmd-search list available collections and find notes about loopback HTTP setup without modifying the index`.

Run `env -u CI qmd status` (or MCP `status`), execute a read-only `qmd search` or structured `qmd query`, retrieve top hits with `qmd get`, and report `mutations=none`.

## Output contract

Return the search mode and exact command or MCP payload (using structured `intent`/`lex`/`vec`/`hyde` and plural `collections` when scoped), retrieved `#docid` + `qmd://` paths with line numbers, evidence status (`SUPPORTED` after retrieval or `PARTIAL`), and `mutations=none`.
