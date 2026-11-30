# tgrep search reference

Evidence labels: **Local** means checked with `tgrep 1.2.6+`
(`artagon/aitools/tgrep`). **Upstream**
means taken from the `microsoft/tgrep` documentation and not re-checked here.

## Mental model

tgrep answers a query from the first source that applies (Upstream):

1. A running `tgrep serve` for the same root and the same `--index-path`.
2. The on-disk index in `<root>/.tgrep/` (`index.bin`, `lookup.bin`,
   `files.bin`, `filestamps.json`, `meta.json`).
3. A full scan of every file, announced on stderr as
   `warning: no index at <path>/.tgrep - scanning every file`.

The on-disk index is a snapshot from the last `tgrep index`. Edits made after
that run are not in it. A running server watches the tree, but its
`Indexing: complete` status means the first build finished, not that every
later edit is applied (Upstream). Running `tgrep index .` does not update a
running server's in-memory index (Upstream).

tgrep looks for the index at `<PATH>/.tgrep`. It does not walk up to parent
directories (Local).

## Choose the lightest useful mode

| Situation | Mode |
| --- | --- |
| One query, or a small tree | `rtk rg -- 'PAT' PATH` |
| Several regex or literal queries in one task, index present | `tgrep [flags] -- 'PAT' .` |
| Several queries, no index | Ask, then `tgrep index .` (tgrep-setup) |
| Long session with heavy search and edit churn | `tgrep serve .`, started by the user |
| Exact check after an edit, or an exhaustive absence claim | `rtk rg -- 'PAT' PATH` or `tgrep --no-index -- 'PAT' PATH` |

## Tool selection matrix

| Tool | Use for | Do not use for |
| --- | --- | --- |
| `tgrep` | Repeated regex or literal sweeps across an indexed repo; tokens of 3 or more characters; indexed `-g`/`--iglob` and `-t`/`-T` filtering | Files edited this turn before a refresh; globs that must re-include gitignored files |
| `rtk rg` | One-off search; unindexed trees; files edited this turn; exhaustive absence claims | Many sweeps over a large unchanged tree |
| `ripwire` | Call-graph orientation, callers, callees, blast radius (approximate; confirm in source) | Text search |
| `ast-grep` | Syntax and AST patterns: `ast-grep run --lang LANG -p 'PAT' PATH` | Plain text |
| Serena MCP | Exact definitions, types, references, implementations | Free text |

Call graphs can miss dynamic dispatch, sourced shell libraries, and cross-language calls; confirm those names with text search.

## Command shape

```text
tgrep [FLAGS] -- 'PATTERN' [PATH ...]
```

- Put every flag before `--` (Local). After `--`, every word is the pattern or
  a path. `tgrep -c -- status scripts/lib --index-path .tgrep` treats
  `--index-path` and `.tgrep` as paths, prints an IO error, and exits 2.
- Always write `--` before the pattern (Local). `tgrep -c status scripts/lib`
  runs the `status` subcommand. The same applies to `index`, `serve`,
  `search`, `count-files`, and `help`.
- Run from the repository root so that `.tgrep` resolves.

## Scoping that keeps the index (Local)

| Goal | Command | Observed |
| --- | --- | --- |
| Whole repository | `tgrep -F -- 'project::root' .` | `Query plan: AND(11 trigrams)` (`85/7742` candidates, `36.4 ms`) |
| One subtree | `tgrep --index-path .tgrep -F -- 'project::root' scripts/lib` | `4/7742` candidates |
| Positive or negative glob | `tgrep -g 'scripts/lib/**' -F -- 'project::root' .` | `4/7742` candidates, `6.4 ms` (`--iglob '*.SH'`: `31/7742`, `4.9 ms`) |
| File type and ordered filters | `tgrep -t sh -g '!plugins/**' -F -- 'project::root' .` | `8/7742` candidates, `5.4 ms` (`-t sh`: `31/7742`, `11.6 ms`) |
| Indexed file list | `tgrep --files -g 'scripts/lib/deps*.sh' .` | Reads the index without walking the repository |

`-t`/`-T` and `--type-add`/`--type-clear` apply in command-line order; when
several `-t`/`-T` flags match a file, the last one wins. A matching `-g` or
`--iglob` glob overrides `-t` and `-T`. Positive globs do not re-include
gitignored files in indexed mode; pass `--no-index` when ignored files are
needed.

## Forms that scan every file

| Form | Evidence |
| --- | --- |
| A subdirectory path without `--index-path .tgrep` | Local: `warning: no index at .../scripts/lib/.tgrep` (`91` files) |
| One named file | Local: `Brute-force search completed (1 file)` |
| `--no-ignore` or `-u` | Local: `Brute-force search completed` (`7634` files, `4.5 s` / `1.1 s`) |
| Incomplete index (`Hidden coverage: unavailable (queries scan)`) | Local: warns on stderr and scans filesystem until `tgrep index .` completes |
| `-uu`, `-uuu`, `-a`/`--text`, `--binary`, a non-`auto` `-E`, `--no-index` | Upstream |

Upstream also says that indexed searches ignore `-L`/`--follow`,
`--one-file-system`, and `--ignore-file`. Pair them with `--no-index`.

## Flags that must match the index

Upstream:

- `--exclude DIR` and `--no-ignore` must be the same for `index` and `serve`.
- `--index-path`, `--max-filesize`, `--no-max-filesize`, and
  `--no-require-git` must be the same for `index`, `serve`, and every search.
- Outside a Git repository, `.gitignore` is ignored unless you pass
  `--no-require-git` to `index`, `serve`, and the search.

## Query tips

- `-F` for identifiers such as `project::root`; regex metacharacters are then
  literal.
- `-w` for whole words, `-i` or `-S` for case.
- Start broad queries with `-l` (files only), then read the hits with
  `-C 2` or `-C 3`.
- `-q` for a yes or no check; read the exit code.
- `-c` for counts per file, `--count-matches` for match totals.
- A pattern needs at least 3 literal characters to use trigrams. A shorter
  pattern, or a pure character class, cannot narrow the candidate files.
- `--stats` prints `Query plan: AND(N trigrams) (candidates: k/total)` for an
  indexed search, or `Brute-force search completed` for a full scan.

## Output formats

- Default: `path:line:text`.
- `--vimgrep`: `path:line:col:text`.
- `--json`: ripgrep JSON lines with `type` values `begin`, `match`, `end`, and
  `summary` (Local). `context` lines appear when you pass `-C` (Upstream).

## Exit codes (Local)

| Code | Meaning |
| --- | --- |
| 0 | At least one match |
| 1 | No match. This is not an error |
| 2 | Error, for example a bad path or bad flags |

Always read stderr. `warning: no index at` can come with exit 0 or 1.

## Before you claim that something is absent

1. Did the search use the index? Check with `--stats`.
2. Was the scope right? A bare subdirectory scans every file, but `-t` can
   leave out files of other types.
3. Is the index older than the change you care about? Compare
   `tgrep status .` with `git log -1 --format=%cr`.
4. Confirm with `rtk rg -- 'PAT' PATH` over the same scope.

## Security and workspace boundaries

- Index and search only the approved workspace root. Never `$HOME`, a
  credential store, or a mount outside the project.
- `.tgrep/` holds trigrams of every indexed file. Keep it in `.gitignore`.
  Never commit it, upload it, or paste its contents.
- Do not pass `--no-ignore` or `-uu` on a tree that can hold `.env` files or
  keys unless the user asks for it.
