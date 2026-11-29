# `minijinja-cli` 3.1.0 Flags, Precedence & Verified Gotchas

Verified directly against upstream `mitsuhiko/minijinja` `3.1.0` (`minijinja-cli/src/{cli,command,config}.rs`).

## 1. Positional Argument Contract

```text
minijinja-cli [OPTIONS] [TEMPLATE_FILE] [DATA_FILE]...
```

- `TEMPLATE_FILE` defaults to `-` (stdin) when omitted.
- **Critical `-t/--template` vs `-E/--expr` placeholder asymmetry before `DATA_FILE`**: Positional slot `1` is always parsed as `TEMPLATE_FILE` (omitting a placeholder swallows the first `DATA_FILE`!).
  - With `-t/--template '...'`: pass `""` as slot `1`:
    ```bash
    minijinja-cli -t '{{ service.port }}' "" config.toml
    ```
  - With `-E/--expr '...'`: `""` is rejected (`Empty template names are only valid with --template.`); pass `-` as slot `1`:
    ```bash
    minijinja-cli -E 'service.port' --expr-out json - config.toml
    ```
- Multiple `DATA_FILE` inputs merge **left-to-right via shallow top-level key replacement** (later files and `-D` defines overwrite entire nested maps at the top level rather than deep-merging).
- Passing `-` for `DATA_FILE` reads context data from stdin and **requires** `-f/--format <FORMAT>` (since `auto` cannot infer an extension from `-`). Both `TEMPLATE_FILE` and `DATA_FILE` cannot be `-` simultaneously.

## 2. Complete Flag & Environment Variable Map

Precedence (lowest to highest): `~/.minijinja.toml` (or `MINIJINJA_CONFIG_FILE` / `--config-file`) -> `MINIJINJA_*` environment variables -> CLI flags.

| CLI Flag | Env Var (`config.rs`) | Values / Behavior |
| --- | --- | --- |
| `--config-file <PATH>` | `MINIJINJA_CONFIG_FILE` | Path to TOML config (`--config-file /dev/null` isolates CI from `~/.minijinja.toml`). |
| `-f, --format <FMT>` | `MINIJINJA_FORMAT` | `auto` (default), `cbor`, `ini`, `json` (parses JSON5 comments & trailing commas), `querystring`, `toml`, `yaml`. |
| `-D, --define <EXPR>` | *(CLI only)* | Repeatable: `k=str` (string), `k:=expr` (typed JSON/YAML value), or `k` (`true`). Overrides `DATA_FILE` keys. |
| `--select <PATH>` | *(CLI only)* | Dotted path (`a.b.c`) extracting a sub-map from merged input data as the root template context. |
| `-t, --template <STR>` | *(CLI only)* | Render inline template string instead of `TEMPLATE_FILE` (pass `""` before `DATA_FILE`s). |
| `-o, --output <PATH>` | *(CLI only)* | Writes rendered output atomically via temp file + rename (`-` writes stdout). |
| `-a, --autoescape <MODE>` | `MINIJINJA_AUTOESCAPE` | `auto` (default, based on template filename), `html`, `json`, `none`. |
| `--strict` | `MINIJINJA_STRICT` | Boolean (`true`/`false`/`1`/`0`/`yes`/`no`/`on`/`off`). Uses `UndefinedBehavior::Strict`. |
| `-n, --no-newline` | `MINIJINJA_NEWLINE` | **Inverted env name**: `-n` sets `newline = false` (`MINIJINJA_NEWLINE=false`). |
| `--trim-blocks` | `MINIJINJA_TRIM_BLOCKS` | Strips first newline after a `{% ... %}` block tag. |
| `--lstrip-blocks` | `MINIJINJA_LSTRIP_BLOCKS` | Strips leading spaces/tabs before a `{% ... %}` block tag on its line. |
| `--py-compat` | `MINIJINJA_PY_COMPAT` | Enables `minijinja-contrib` `pycompat` methods (`.split()`, `.items()`, `.get()`, etc.). Off by default. |
| `--env` | `MINIJINJA_ENV` | Injects process environment map as global `ENV` (**avoid on untrusted templates**). |
| `--no-include` | `MINIJINJA_INCLUDE` | **Inverted env name**: `--no-include` sets `include = false` (`MINIJINJA_INCLUDE=false`), blocking `include`/`extends`/`import`. |
| `--safe-path <DIR>` | `MINIJINJA_SAFE_PATHS` | Repeatable jail directory for `include`/`extends`/`import` (env var is **plural** and `:`-separated on Unix). |
| `--fuel <N>` | `MINIJINJA_FUEL` | Instruction/allocation fuel cap (`u64 > 0`; `--fuel 0` is a no-op and does **not** clear config/env fuel!). |
| `-s, --syntax <K=V>` | `MINIJINJA_SYNTAX` | Custom delimiter pairs (whitespace-separated in `MINIJINJA_SYNTAX`). |
| `-E, --expr <EXPR>` | *(CLI only)* | Evaluates a MiniJinja expression against context instead of rendering a template. |
| `--expr-out <MODE>` | `MINIJINJA_EXPR_OUT` | `print` (default), `json`, `json-pretty`, `status` (exits `0` if truthy, `1` if falsy; numbers exit `0`..`255`? No: evaluates `bool` truthiness -> `0` or `1`!). |
| `--dump <KIND>` | *(CLI only)* | Prints internal `tokens`, `ast`, or VM `instructions` for the template and exits. |
| `--repl` | *(CLI only)* | Starts interactive expression REPL (`.help`, `.set k=expr`, `.unset k`, `.render file`, `.quit`). |
| `--print-config` | *(CLI only)* | Prints effective merged TOML configuration to stdout and exits. |
| `--generate-completion <SH>` | *(CLI only)* | Emits shell completions for `bash`, `elvish`, `fish`, `nushell`, `powershell`, or `zsh`. |

## 3. Custom `-s / --syntax` Keys & `~/.minijinja.toml`

Valid keys in `-s KEY=VALUE` and `[syntax]` inside `~/.minijinja.toml` (`config.rs:285-296`):
- `block-start` (default `{%`), `block-end` (default `%}`)
- `variable-start` (default `{{`), `variable-end` (default `}}`)
- `comment-start` (default `{#`), `comment-end` (default `#}`)
- `line-statement-prefix` (default `""`, e.g. `#`)
- `line-comment-prefix` (default `""`, e.g. `##`) — **never** `line-statement-comment` (a known typo in `--help` / `--long-help`)!

Example `~/.minijinja.toml`:

```toml
format = "auto"
strict = true
trim_blocks = true
lstrip_blocks = true
py_compat = true
fuel = 100000

[syntax]
line_statement_prefix = "#"
line_comment_prefix = "##"
```

## 4. Bundled `minijinja-cli` Contrib Features (`3.1.0`)

`minijinja-cli` compiles with all `minijinja-contrib` features enabled (`datetime` + bundled `jiff` tzdb, `timezone`, `rand`, `wordcount`, `unicode_wordwrap`, `html_entities`, `preserve_order`), providing:
- `now()` global and `|datetimeformat` / `|dateformat` / `|timeformat` filters (`strftime` format strings such as `"%Y-%m-%dT%H:%M:%SZ"`, optional `tz="America/New_York"`).
- `|pluralize`, `|filesizeformat`, `|wordcount`, `|truncate(length=80)`, `|wordwrap(width=72)`, `cycler(...)`, `joiner(...)`, `lipsum()`, `randrange(...)`, `|random`.
- Remember upstream `#1033`: always pass `length=` to `truncate` and `width=` to `wordwrap` (positional args fail in `3.1.0`).
