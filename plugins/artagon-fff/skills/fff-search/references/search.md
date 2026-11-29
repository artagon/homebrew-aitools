# fff search reference

Guide marker: `artagon-fff/search-ref/v1`.

Verified against `artagon/aitools/fff-mcp` `0.11.0` (`dmtrKovalenko/fff`, MIT).

## Tools

| Tool | Use | Key parameter |
| --- | --- | --- |
| `find_files` | Find a file by fuzzy name or path; typo tolerant | `maxResults` |
| `grep` | Match lines against one pattern in the warm file cache | `maxResults` |
| `multi_grep` | Match lines against any of several patterns in one call | `maxResults` |

Inspect the active client tool schema for exact query/pattern parameter names, and pass `maxResults` on every call to bound output size.

## Ranking

`find_files` ranks results by match score, frecency (frequently and recently accessed files when started with `--frecency-db FILE`), and Git working-tree status (modified files rank higher). Without `--frecency-db FILE`, ranking uses match score and Git status only.

## Coverage

- `fff-mcp` serves the Git repository root containing its start directory (a subdirectory start promotes to the Git root; a non-Git directory is served as given). Include path fragments in the query to narrow scope.
- Assume the scanner skips Git-ignored and hidden files. It watches for file changes unless started with `--no-watch`.
- `--max-cached-files` and `--no-content-indexing` tune memory and speed without reducing coverage: uncached files fall back to temporary memory maps.
- Because ignored/hidden files may be skipped, a zero-hit result is `PARTIAL`. Confirm exhaustive absence claims with `rtk rg --files -uu -g '!.git'`.

## Without the MCP server

Use `rtk rg --files | rtk rg -i 'pattern'` for file paths and `rtk rg -n 'text' PATH` for file contents.
