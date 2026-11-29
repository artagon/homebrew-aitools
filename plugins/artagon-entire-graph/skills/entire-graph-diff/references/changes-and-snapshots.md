# Change Analysis, Snapshot Streams, and Verify Boundaries (`entire-graph` v0.6.0)

`EG <verb> --help` is authoritative for exact flags in the installed build (upstream `docs/commands.md`).

## 1. Revision Comparison Commands

- **`diff` (`analyze` alias):**
  - Compares two Git revisions (`--base <ref> --head <ref>`) and emits entity-level symbol additions, modifications, signature changes, and removals alongside heuristic dependent counts. Here `--head` takes a Git ref (unlike the boolean `--head` flag on `query`).
  - Reject user-supplied ref or checkpoint strings starting with `-`, or resolve each ref to a commit SHA first (`git rev-parse --verify --end-of-options "REF^{commit}"`). Check `EG diff --help` for structured output options in your installed version.
- **`commit <ref>`:**
  - Compares `<ref>` against its first parent (`<ref>^1`) using the same entity-level diff engine.
- **`checkpoint <id>`:**
  - Locates the commit associated with an `Entire-Checkpoint` Git trailer and analyzes its entity-level changes.

## 2. Bulk Export Streams (`snapshot`, `symbols`, `edges`, `snapshot-query`)

- **Default tree:** `snapshot`, `symbols`, and `edges` read **committed `HEAD`** by default (unlike interactive `query`/`def`/`neighbors`/`impact`, which default to the working tree unless `--head` is passed). Pass `--worktree` on `snapshot`, `symbols`, or `edges` only when uncommitted edits must appear in the stream.
- **Formats on `snapshot` (rejected on `symbols`, `edges`, and targeted `--to`/`--from`/`--relation` output):**
  - Default (`ndjson`): Schema `1.4` (`additive-only` `1.x` contract) streaming `header`, `file`, `external`, `symbol`, `relation`, and `summary` records with stable symbol IDs.
  - `compact-ndjson`: Full-snapshot dictionary-coded stream (`["h", 1, header]` followed by `d`, `f`, `x`, `s`, `r`, and mandatory `m` summary rows) cached under `snapshot:compact-ndjson-v1`.
  - `scip`: Experimental complete-snapshot binary SCIP `Index` protobuf written to **stdout** with one JSON omission note (`entire-graph-scip-omissions/v1`) written to **stderr**. Holds the complete graph in memory (~1.5x streaming RSS; measure before exporting a monorepo) and rejects `--progress`. Always redirect stdout to an approved file path rather than capturing binary bytes into model context.
- **`symbols` vs `edges`:**
  - `symbols` emits all symbol records in `ndjson` with no server-side name filter; prefer `entire-graph-search` (`def` or `query`) for targeted lookups rather than streaming an entire repository.
  - `edges` supports server-side `--from`, `--to`, and `--relation` filters (`CALLS`, `IMPLEMENTS`, `DATA_FLOWS`, `HANDLES_ROUTE`, `FILE_CHANGES_WITH`, etc.) in `ndjson`.
- **`snapshot-query` (offline query against a saved `compact-ndjson` file):**
  ```bash
  EG snapshot-query --input FILE --symbol ID_OR_NAME [--from STABLE_ID --relation TYPE] --format ndjson
  ```
  `--input FILE` loads a saved `snapshot --format compact-ndjson` artifact without re-indexing the repository. `--symbol` accepts a symbol name or stable symbol ID, whereas `--from` requires a stable symbol ID.

## 3. Security & Evidence Boundaries

- **Credential-store exclusion scope:** Built-in path exclusions (`.env*`, `*.pem`, `*.key`, SSH keys, and listed config-suffix files under `secrets/` or `credentials/`) apply to the graph/search corpus, **not** to `diff`, `analyze`, `commit`, or `checkpoint` over Git ranges. Redact or omit sensitive paths and metadata in human-facing summaries.
- **`verify` execution & filesystem writes:**
  - `entire-graph verify` runs the test/build command passed by the caller — and `--setup <command>`, when supplied, runs a second command beforehand — with full caller privileges. Require explicit user approval for **both** commands before invoking `verify`.
  - `verify --record-baseline <path>` creates parent directories and writes a JSON baseline file — never pass `--record-baseline` on read-only reviews.
