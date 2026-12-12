---
name: ir-search
description: "Searches local Markdown with IR during the QMD pilot. Use when comparing keyword, hybrid, or cross-language matches with QMD. Do not use for code navigation or QMD index maintenance."
license: MIT
compatibility: "Requires ir v0.19.3 or the IR stdio MCP server. Keyword search needs no models. Semantic search needs local GGUF models or network access to fetch them."
metadata:
  owner: artagon
  version: "0.1.0"
---

# IR Markdown search

Skill marker: `artagon-document-search/ir-search/v1`.

Keep QMD active for hybrid search during the IR pilot. Use a separate IR index against the same Markdown corpus. Use the existing pilot index for search requests. Ask before seeding or refreshing an index.

## Search

Use `ir status` with the same `IR_CONFIG_DIR` to confirm the collection. Use BM25 for known terms and query the same collection with `--mode hybrid` for conceptual or cross-language questions after embeddings are ready. Retrieve the matching document with `ir get "<relative-path>" -c notes` and check the text before citing it.

## Set up an isolated pilot on request

```bash
brew install artagon/aitools/ir

ir_pilot_dir="$(mktemp -d)"
ir_notes_dir="/absolute/path/to/notes"
env IR_CONFIG_DIR="${ir_pilot_dir}" ir collection add notes "${ir_notes_dir}"
env IR_CONFIG_DIR="${ir_pilot_dir}" ir update notes
env IR_CONFIG_DIR="${ir_pilot_dir}" ir search "cache invalidation" --mode bm25 -c notes --json
```

Run `env IR_CONFIG_DIR="${ir_pilot_dir}" ir sync notes` to add or refresh embeddings when requested. Then run `env IR_CONFIG_DIR="${ir_pilot_dir}" ir search "how do we expire stale entries?" --mode hybrid -c notes`. A hybrid search can start the resident model daemon and return BM25 results while models load. First use can fetch models from Hugging Face. Set `HF_HUB_OFFLINE=1` to use cached models only.

## MCP

An approved local client can launch `ir mcp` over stdio with the pilot's `IR_CONFIG_DIR`. Use `search` with `collections: ["notes"]`, and `get` or `multi_get` for source text. MCP `update` refreshes keywords only. The tap build binds HTTP to loopback.

[IR v0.19.3 commands and MCP](https://github.com/vlwkaos/ir/blob/v0.19.3/README.md)

## Harmless invocation

Example: `ir-search Find the cache invalidation note in my existing pilot using BM25`. Search the existing pilot and retrieve the best match.

## Output contract

Return the collection, search mode, exact invocation, and verified document path or section. State if any result was a BM25 fallback and report any index or configuration change.
