# ck search reference

Guide marker: `artagon-ck/search-ref/v1`.

ck 0.8.1 (BeaconBay/ck). Facts from the release assets and binary probes in
`openspec/changes/add-artagon-ck-fff-search-plugins/research/upstream-verification-2026-10-31.md`
the 0.8.1 CLI help (`ck-cli/src/main.rs` at tag `0.8.1`), and the upstream
agent guide `docs-site/guide/ai-agent-setup.md` (Apache-2.0, from `main`; where
the two differ, the 0.8.1 help wins).

## Modes

| Mode | Flag | Best for | Needs embeddings |
| --- | --- | --- | --- |
| Hybrid | `--hybrid` | a concept that may also name a token | yes |
| Semantic | `--sem` | a pure concept ("retry logic") | yes |
| Lexical | `--lex` | names and exact terms (BM25) | no |
| Regex | `--regex` | a pattern; prints `path:line:text` with `-n` | no |

`--lex` and `--regex` download no model. `--lex` writes `.ck/` under the
searched path.

## Useful flags

| Flag | Effect |
| --- | --- |
| `--topk N` (alias `--limit`) | top N results (default 10; 20 keeps context small) |
| `--threshold F` | minimum score; its scale depends on the mode (below) |
| `--jsonl` | one JSON object per hit |
| `--no-snippet` | paths and scores only |
| `--status-json` | index state: `index_exists`, `total_chunks`, `embedded_chunks` |

## Score scales (ck 0.8.1 `--help`)

| Mode | Score | Threshold |
| --- | --- | --- |
| `--sem` | cosine similarity, 0 to 1 | default 0.6; 0.8 for few strong hits |
| `--lex` | 0 to 1 | as for `--sem` |
| `--hybrid` | Reciprocal Rank Fusion, about 0.01 to 0.05 | 0.01 to explore, 0.02 to filter |

A semantic threshold on a hybrid search (0.5 or more) removes every hit.
0.8.1 has no paging flags; narrow the path or lower `--topk` instead.

## Embedding probe

The doctor decides whether `--sem` and `--hybrid` work: `CK_EMBEDDINGS=yes|no`
wins when set. Linux builds have embeddings. On Darwin, `lipo -archs` decides:
`arm64` means yes; only `x86_64` means no (upstream builds Intel macOS with
`--no-default-features`, so semantic modes rank with zero vectors and return
results that look valid and mean nothing); no `lipo`, or a binary it cannot
read, means unknown. Treat unknown like no.

## MCP tools (`ck --serve`)

`semantic_search`, `regex_search`, `hybrid_search`, `index_status`,
`reindex`, `health_check`. They map to the CLI modes above. `reindex` builds
an index: ask first. ck's `health_check` is ck's own tool, not Agent Mail's.

## Confirming hits

A semantic or hybrid hit is a lead, not a fact. Before you act or cite it:

1. Read the file at the reported line.
2. Or search the exact token from the hit with `rtk rg -n` or `tgrep -F`.

Record which hits were confirmed; unconfirmed hits stay `PARTIAL`.
