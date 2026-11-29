# `qmd` Search, Metadata AST & MCP Reference

Guide marker: `artagon-qmd/search-ref/v1`.

Grounded against `tobi/qmd` (`@tobilu/qmd`) v2.9.0.

## 1. Hybrid Pipeline & Ranking Mechanics

`qmd query` (alias `deep-search`) runs a deterministic six-stage pipeline:

1. **BM25 fast-path probe**: Skips LLM query expansion only when `intent` is omitted AND `topScore >= 0.85` AND `(topScore - secondScore) >= 0.15`. Explicit typed lines (`lex:`/`vec:`/`hyde:`) bypass the 1.7B expander entirely.
2. **FTS5 lexical retrieval (`lex:`)**: SQLite FTS5 `unicode61` with CJK character-spacing normalization; column weights `bm25(documents_fts, 1.5, 4.0, 1.0)` on `(filepath, title, body)`, normalized via `|bm25| / (1 + |bm25|)`.
3. **Vector retrieval (`vec:`, `hyde:`)**: Collection-partitioned `sqlite-vec` (`vectors_by_collection`), cosine similarity `1 / (1 + cosine_distance)`.
4. **Reciprocal Rank Fusion (`k = 60`)**: `sum(weight / (60 + rank))` with top-rank bonuses (`+0.05` for rank 1 in any list, `+0.02` for ranks 2–3). The first typed line (or original query) receives **2× weight**.
5. **Cross-encoder reranking**: Top `candidateLimit` (`-C`, default `40`) best chunks scored by `Qwen3-Reranker-0.6B-Q8_0`.
6. **Position-aware blend** (`rrfScore = 1 / rrfRank`):
   - Ranks 1–3: `75% RRF / 25% rerank`
   - Ranks 4–10: `60% RRF / 40% rerank`
   - Ranks 11+: `40% RRF / 60% rerank`

Pass `--no-rerank` for pure RRF scores or `--explain` (`--format json`) to inspect `explain.ftsScores`, `explain.vectorScores`, `explain.rrf`, and rerank contributions.

## 2. Structured Query Document Syntax

Pass a single newline-delimited argument (e.g., Bash `$'...\n...'`) or use `--intent "..."`:

- `intent: <goal and what to avoid>` — at most one line; steers reranker and snippet selection.
- `lex: <keywords "exact phrase" -excluded -"excluded phrase">` — BM25 prefix/phrase/negation query.
- `vec: <natural-language semantic description>` — dense vector search.
- `hyde: <50-100 word hypothetical document passage>` — dense vector search against answer phrasing.
- Never combine `expand:` with typed `lex:`/`vec:`/`hyde:` lines in the same query document.

## 3. YAML `qmd.metadata` & Recursive JSON AST (`--filter` / `--match`)

Documents declare opt-in typed frontmatter under `qmd.metadata`:

```yaml
---
qmd:
  metadata:
    status: published
    priority: 3
    reviewed: true
    topics:
      - storage
      - security
---
```

Supported value types: `string`, `number`, `boolean`, and flat homogeneous arrays of primitives.

| Node Kind | Operators | Required Fields | Notes |
| --- | --- | --- | --- |
| Logical group | `and`, `or` | `operands: [node, ...]` | Recursive AST |
| Negation | `not` | `operand: node` | Recursive AST |
| Comparison | `eq`, `ne`, `gt`, `gte`, `lt`, `lte` | `field`, `value` | Typed exact match; missing keys do not match `ne` |
| Membership | `in`, `nin`, `all` | `field`, `value: [...]` | `all` checks array containment; missing keys do not match `nin` |
| Text | `contains`, `prefix`, `suffix` | `field`, `value` | Optional `"caseInsensitive": true` (ASCII) |
| Type / Presence | `type`, `exists` | `field`, `value` | `type`: `"string"\|"number"\|"boolean"`; `exists`: `true\|false` |

- Exact pre-fusion filtering: runs exact vector scans for `<= 20,000` eligible chunks and over-fetches above that threshold.
- In `qmd collection metadata [name] --match '<AST>'`, condition `field` is `"key"` or `"value"` (every operator applies except `exists` and `all`). Combine `--match` with `--filter` to preview surviving documents before querying.
- Watch paging footers (`N more keys` / `N more values`): page with `--key-offset`/`--value-offset` or raise `--key-limit`/`--value-limit`.

## 4. Exact MCP Tool & HTTP REST Contracts (v2.9.0)

`qmd mcp --http` speaks MCP **2026-07-28** and dual-speaks 2025 Streamable HTTP / stdio clients.

### `query` (MCP Tool)

```json
{
  "searches": [
    { "type": "lex", "query": "loopback 8181 launchd" },
    { "type": "vec", "query": "shared HTTP daemon sharing warm local models" }
  ],
  "intent": "Find the shared loopback HTTP daemon setup, not stdio config.",
  "collections": ["docs"],
  "filter": { "field": "status", "operator": "eq", "value": "published" },
  "limit": 10,
  "minScore": 0.3,
  "candidateLimit": 40,
  "rerank": true
}
```

- `query` (string, auto-expand) and `searches` (array, 1–10 typed entries) are mutually exclusive; always prefer `searches` + `intent`.
- **Plural `collections` is mandatory for scoping** (`string[]`). Singular `"collection"` is silently ignored by the v2.9.0 server schema.

### `get`, `multi_get`, `status`, `metadata` (MCP Tools)

| Tool | Exact Parameters | Notes |
| --- | --- | --- |
| `get` | `file` (string, supports `:from` and `:from:count`), `fromLine`?, `maxLines`?, `lineNumbers`? (default `true`) | Use `file` (not stale `path`/`full` fields) |
| `multi_get` | `pattern` (glob, comma list, or `#docid`s), `maxLines`?, `maxBytes`? (default `65536`), `lineNumbers`? (default `true`) | Skips files exceeding `maxBytes` |
| `status` | `{}` | Returns index stats, collections, and top metadata keys |
| `metadata` | `collections`?, `match`?, `filter`?, `keyLimit`?, `keyOffset`?, `valueLimit`?, `valueOffset`?, `sort`?, `minCount`? | Returns `totalKeys`, `remainingKeys`, `remainingValues`, `range` |

### Loopback HTTP Endpoints (`http://127.0.0.1:8181`)

- `POST /mcp` — sessionless Streamable HTTP MCP endpoint (`JSON` / `text/event-stream`).
- `POST /query` (alias `POST /search`) — direct REST hybrid search endpoint.
- `POST /metadata` — direct REST metadata discovery endpoint.
- `GET /health` — liveness probe returning `{"status":"ok","uptime":...}`.
- Resource URI template: `qmd://{+path}` (`text/markdown`, line-numbered, prepends `<!-- Context: ... -->`).
