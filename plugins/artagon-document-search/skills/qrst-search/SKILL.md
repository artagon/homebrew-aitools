---
name: qrst-search
description: "Searches local Markdown with QRST for offline BM25 or local ONNX vector and hybrid search. Use when querying a QRST index from the CLI. Do not use for MCP or QMD workflows."
license: MIT
compatibility: "Requires the qrst v0.1.0 CLI. The tap uses the Apple Silicon macOS release and builds Linux from source. Optional vector and hybrid search require local ONNX model and tokenizer files."
metadata:
  owner: artagon
  version: "0.1.0"
---

# QRST Markdown search

Skill marker: `artagon-document-search/qrst-search/v1`.

Use QRST for local CLI retrieval against a prepared Markdown index. Keep the same data directory and config across commands. Check the matching source document before citing it.

## Search

Run `qrst -c "<config-path>" -d "<index-directory>" search "cache invalidation"` for model-free BM25. With a configured `model_dir` and embeddings, use `vsearch` for vector search or `query` for hybrid search. The model directory must contain `model.onnx` and `tokenizer.json`. The packaged release provides CLI access only.

## Index on request

```bash
brew install artagon/aitools/qrst

qrst_pilot_dir="$(mktemp -d)"
mkdir "${qrst_pilot_dir}/notes"
printf '# Cache invalidation\n\nExpire stale entries after their lease.\n' > "${qrst_pilot_dir}/notes/cache.md"
qrst -c "${qrst_pilot_dir}/absent.toml" -d "${qrst_pilot_dir}/index" index "${qrst_pilot_dir}/notes"
qrst -c "${qrst_pilot_dir}/absent.toml" -d "${qrst_pilot_dir}/index" search "invalidation"
```

The explicit missing config selects defaults without loading a user config. Use `index` or `update` only on request. `update --pull` also runs Git pulls. Keep it out of the local search workflow.

[QRST v0.1.0 release](https://github.com/vectorian-rs/qrst/releases/tag/v0.1.0) · [Tagged CLI source](https://github.com/vectorian-rs/qrst/blob/v0.1.0/crates/qrst/src/main.rs) · [Model configuration](https://github.com/vectorian-rs/qrst/blob/v0.1.0/config.example.toml)

## Harmless invocation

Example: `qrst-search Find the cache invalidation note in my existing QRST index`. Run a BM25 search against the named data directory and read the source.

## Output contract

Return the data directory, query and mode, verified file path and heading, and any index or configuration change. Say whether the model is available if a vector query was requested.
