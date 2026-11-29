# Query, Relation, and Flag Reference (`entire-graph` v0.6.0)

`EG <verb> --help` is authoritative for exact flags and exit codes in the installed build (upstream `docs/commands.md`). Cold first `--head` calls in large repositories can take tens of seconds while the cache loads; warm calls take ~1s.

## 1. Format & Profile Trade-Offs

- **`--format agent` vs `json` on `query` and `neighbors`:**
  - `json` (the CLI default on `query`) includes a fixed diagnostic envelope (`repo_ignored`, `warnings`, `completeness`, `partial_failures`, `stats`) outside `--max-context-bytes`. Use `--format json` whenever a script parses output, because JSON is structurally immune to forged text lines.
  - `agent` compresses diagnostics into a compact header (`Index: cache-hit` / `cache-miss`, compacted to `I:hit` / `I:miss` under tight budgets) and enforces `--max-context-bytes` across the **entire** serialized payload (~2.9x smaller than `json` for identical ranked hits).
  - `def` defaults to compact text cards; `impact` accepts **only** `--format text` (default) or `--format json` and rejects `--format agent` (upstream `internal/agentsetup/guide.go`).
- **`--profile full` vs `fast`:**
  - `query` defaults to `--profile fast`, while `index`, `neighbors`, `impact`, and `health` default to `--profile full`, which enables the complete relation set (inspect the installed profile and relation inventory via `capabilities --json` and snapshot header `skipped_relation_families`).
  - Profile is part of the cache key. Passing `--profile full` on `query --head` hits the exact snapshot warmed by `entire-graph index --repo .` instead of building a second `fast` snapshot.

## 2. Interactive Verb Nuances

- **`query`:**
  - Hybrid ranking combines camelCase/snake_case-aware lexical scoring over bodies, signatures, identifiers, and paths with graph expansion across callers, callees, usage sites, and container siblings.
  - `--max-context-bytes 4096` is the recommended interactive budget (`0` removes the byte cap; check `query --help` for the installed default).
  - `--top-k N` caps primary and `section: "related"` entries; explicit `--callee-hop` appends called helpers within budget.
  - `query` discloses repository ignore exclusions (`.graphignore`, `.gitignore`, `.git/info/exclude`) via `repo_ignored` / `W_REPO_IGNORED_SOURCE`; other interactive verbs do not disclose when an ignore rule hid matching files.
  - Note: a `W_WORKTREE_SNAPSHOT` notice reports snapshot mode, not partial coverage. A `Coverage:` or `Completeness:` line lists files Graph could not parse; inspect source directly only when those files are in the queried language.
- **`def`:**
  - Displays declaration, fields, and method surface (`--format text` default; check `def --help` before passing multiple symbol names).
  - For multi-name `def` invocations, `--max-context-bytes` covers the combined invocation; a positive budget smaller than the symbol count is rejected before indexing.
  - Without `--head`, working-tree runs never reuse a cache; with `--head`, `def` and `explain` reuse a cache only when `--cache-dir` or `ENTIRE_PLUGIN_DATA_DIR` is set.
- **`neighbors`:**
  - Flags: `--symbol <Name>`, `--direction in|out|both`, `--depth 1|2`, `--relation <TYPE>`, `--file <relpath>`.
  - When `<Name>` matches multiple symbols, `neighbors` prints a disambiguation list; rerun with `--file <relpath>`.
- **`impact`:**
  - One-shot pre-change blast radius: direct and transitive callers (`CALLS` edges, depth <= 2), callees, type consumers, data flows, co-change files, and container siblings (upstream `docs/commands.md`).
- **`explain`:**
  - Resolves symbols named by a failing build, test, or stack trace into definitions and context (`BUILD_CMD 2>&1 | EG explain --repo .`; inspect `explain --help` before adding snapshot flags, and omit `--head` when the build ran on modified working-tree files).

## 3. Feature Detection

Before relying on language-specific semantic edges (`semantic_languages` vs `inventory_only_languages`), query:

```bash
entire-graph capabilities --json
```

Pass `--json` explicitly (`capabilities` reports JSON capabilities and feature flags; see `capabilities --help` in the installed version).
