---
name: grooveseek-search
description: "Searches Markdown and opted-in PDF, Office, or text collections with GrooveSeek. Use when finding passages by topic, heading, path, tag, or frontmatter. Do not use for exact source-code symbol lookup."
license: MIT
compatibility: "Requires groove v1.24.3 or the GrooveSeek stdio MCP server. The default FastEmbed model needs a local cache or network access for its first download."
metadata:
  owner: artagon
  version: "0.1.0"
---

# GrooveSeek document search

Skill marker: `artagon-document-search/grooveseek-search/v1`.

Use a prepared collection for search requests. GrooveSeek indexes Markdown by heading by default. Plain text, PDFs, and Office documents require an explicitly trusted parser configuration. Keep embedding local with FastEmbed unless the user requests another endpoint.

## Search

Pass the existing `--kb-path` and the same trusted `--config` used to build the index. Narrow results with `--path-glob` or a known `--tag-any` value. Confirm the source passage in the named document before citing it. The CLI can apply pending database migrations when opening an index. Use file search on the corpus for a strict no-write request.

## Index on request

```bash
brew install artagon/aitools/grooveseek

groove_pilot_dir="$(mktemp -d)"
mkdir "${groove_pilot_dir}/notes"
printf '# Cache invalidation\n\nExpire stale entries after their lease.\n' > "${groove_pilot_dir}/notes/cache.md"
printf '# Use the built-in local defaults.\n' > "${groove_pilot_dir}/groove.toml"
groove --config "${groove_pilot_dir}/groove.toml" index --kb-path "${groove_pilot_dir}/notes"
groove --config "${groove_pilot_dir}/groove.toml" search "cache invalidation" --kb-path "${groove_pilot_dir}/notes" --format json
```

The index lives beside the knowledge-base directory. Indexing can download the default model on first use. Refresh only on request. If a live watcher holds the writer lock, coordinate with that server instead of launching a second writer.

## MCP

An approved client can launch `groove --config "${groove_pilot_dir}/groove.toml" serve --kb-path "${groove_pilot_dir}/notes" --no-watch` over stdio. Use `search` and `get_document` for retrieval. The watcher is on by default when `--no-watch` is omitted. HTTP defaults to loopback. Service registration is separate from installation.

[GrooveSeek v1.24.3 CLI](https://github.com/alphabet-h/grooveseek/blob/v1.24.3/docs/usage.md) · [Client and watcher reference](https://github.com/alphabet-h/grooveseek/blob/v1.24.3/docs/clients.md)

## Harmless invocation

Example: `grooveseek-search Find the cache eviction rule in the existing index`. Use a query on the prepared index and read the matching source.

## Output contract

Return the indexed path, query and filters, verified document path and heading, and any index or configuration change. Report if a writer lock or missing model prevented the query.
