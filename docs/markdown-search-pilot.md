# Keyword search on the tap documentation

IR found one more target guide than QMD in the first set of 16 keyword
queries. Both found all 16 after we clarified three guides.
This is a small test of how easily a reader can find a particular skill.
Other results can also answer the question. Keep QMD for hybrid retrieval
until you compare warm queries and relevance on your own notes.

| Engine | Median CLI time | Target ranked first | Target in first five |
| --- | ---: | ---: | ---: |
| [IR 0.19.3](https://github.com/vlwkaos/ir/tree/v0.19.3) | 75 ms | 13/16 | 14/16 |
| [QMD 2.9.0](https://github.com/tobi/qmd/tree/v2.9.0) | 250 ms | 12/16 | 13/16 |

## Method

The corpus came from [revision c3658b4](https://github.com/artagon/homebrew-aitools/tree/c3658b4ae2f4027919904054f193019c446b662a).
It included all 148 Markdown files under `docs/` and `plugins/` plus the
root `README.md` and `ABOUT.md`.
The test used three independent indexes for each engine. All six indexes
contained 150 documents. Each run used an isolated home and cache, with
network access disabled. No embeddings or personal notes were used.

Each query started a fresh process on Apple Silicon. The timer included
process launch, local sandbox startup and JSON output. It excluded indexing
and result scoring. The order of the two engines varied by query. The table
reports the median across 48 calls per engine. Individual run medians ranged
from 63 to 87 ms for IR and 211 to 283 ms for QMD.

For a collection named `tap`, these are the two keyword commands.

```sh
ir search "$query" -c tap -n 5 --mode bm25 --json
qmd search "$query" -c tap -n 5 --format json
```

## Queries and expected guides

Each target is a path ending in `skills/<skill>/SKILL.md`. The target ranks
were identical across all three runs. A dash means the target was absent
from the first five results.

| Query | Target skill | IR rank | QMD rank |
| --- | --- | ---: | ---: |
| stale hashline anchor | `hashline-preview` | 1 | 1 |
| Trueline range reference | `trueline` | 1 | 1 |
| Morfx staged replacement | `morfx` | 1 | 1 |
| Rust procedural macros | `rust-analyzer` | — | — |
| Rust Glancer warm restart | `rust-glancer` | 1 | — |
| Pyrefly interpreter | `pyrefly` | 1 | 1 |
| gopls rename | `gopls` | 1 | 1 |
| TypeScript native LSP | `typescript-lsp` | 1 | 1 |
| JDTLS workspace | `jdtls` | 1 | 1 |
| Vale Markdown diagnostics | `vale-language-server` | — | — |
| PDF Office documents | `grooveseek-search` | 1 | 1 |
| BM25 pilot | `ir-search` | 1 | 1 |
| GitHub Next Projections | `projections-review` | 2 | 2 |
| ast-grep rewrite | `ast-grep-mcp` | 1 | 1 |
| expectedReplacements | `rust-fs-mcp` | 1 | 1 |
| QRST vector search | `qrst-search` | 1 | 1 |

## Check after editing the guides

We made the guidance about procedural macros, warm restarts and Markdown
diagnostics more specific in the Rust Analyzer, Rust Glancer and Vale LS
skills. We then replaced only those three files in the same corpus and
rebuilt both indexes. On one repeat of the same 16 queries, both engines
ranked 15 targets first and all 16 in the top five. Because the misses
informed the edits, this repeat checks the revised guides. Use new queries
to compare the engines independently.

The [synthetic pilot](../README.md#markdown-search-pilot) measures a
different corpus and includes separate warm stdio results.
