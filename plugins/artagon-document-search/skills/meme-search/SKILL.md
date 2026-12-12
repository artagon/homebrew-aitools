---
name: meme-search
description: "Searches local Markdown collections with Meme, the Rust port of QMD. Use when checking QMD-style BM25, vector, hybrid, or document retrieval against Meme. Do not use for maintaining the QMD index."
license: MIT
compatibility: "Requires meme v1.0.0 or the Meme stdio MCP server. BM25 needs no models. Embedding, vector search, and hybrid reranking require local model files or first-use downloads."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Meme Markdown search

Skill marker: `artagon-document-search/meme-search/v1`.

Meme has its own collection database and `meme://` URLs. Use a prepared Meme index. Keep the QMD index as the comparison baseline. Search existing collections without running index maintenance or approving any project configuration.

## Search

Use `meme search "cache invalidation" -c notes` for BM25 and `meme query "how do we expire stale entries?" -c notes` for hybrid search with reranking. Run `meme get "<result-path-or-#docid>"` before citing a hit. Keep the working directory identical for all commands against a project-local index.

## Index on request

```bash
brew install artagon/aitools/meme

meme_pilot_dir="$(mktemp -d)"
mkdir "${meme_pilot_dir}/notes"
printf '# Cache invalidation\n\nExpire stale entries after their lease.\n' > "${meme_pilot_dir}/notes/cache.md"
(
  cd "${meme_pilot_dir}" &&
    meme init &&
    meme collection add "${meme_pilot_dir}/notes" --name notes &&
    meme search "cache invalidation" -c notes
)
```

`meme init` creates a project-local `.meme` index. Run `meme embed -c notes` from the pilot directory when the user requests semantic search. It can download missing models. Run `meme update` on request to refresh document text. Review collection update hooks first because trusted hooks can run shell commands.

## MCP

An approved client can launch `meme mcp` over stdio from the pilot directory. Use `query` for scoped retrieval and `get` or `multi_get` for source text. The optional HTTP listener defaults to localhost and port 8181 unless explicitly overridden.

[Meme v1.0.0 commands](https://github.com/qntx/meme/blob/v1.0.0/docs/commands.mdx) · [QMD compatibility differences](https://github.com/qntx/meme/blob/v1.0.0/docs/upstream-differences.mdx)

## Harmless invocation

Example: `meme-search Find the cache invalidation note in my existing notes collection using BM25`. Search and retrieve the source without updating the collection.

## Output contract

Return the collection, query and mode, verified `meme://` path or relative path, and any index or configuration change. State whether the request used models.
