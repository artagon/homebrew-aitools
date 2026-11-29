# `artagon-minijinja`

Portable Agent Skills for [`mitsuhiko/minijinja`](https://github.com/mitsuhiko/minijinja) (`3.1.0`, `Apache-2.0`) and Pallets [`jinja2`](https://github.com/pallets/jinja) (`3.1.6`, `BSD-3-Clause`).

## Installation

```bash
brew install artagon/aitools/minijinja-cli
brew install artagon/aitools/python-minijinja
apm install artagon/homebrew-aitools/plugins/artagon-minijinja
```

Installing or loading this plugin registers no MCP servers, no hooks, and no background processes, and never mutates host or repository configuration files.

## Skill Roster

| Skill | Surface | Scope & Key Capabilities |
| --- | --- | --- |
| [`minijinja-rust`](skills/minijinja-rust/SKILL.md) | Rust (`minijinja`, `minijinja-contrib`, `minijinja-embed` `3.1.x`) | `2.x -> 3.0/3.1` migration (`Serde` wrapper, built-in `TemplateSource` auto-reload replacing discontinued `minijinja-autoreload`, `SyntaxConfig`, `render_captured` / `render_with_spans`, `&mut State`, `Kwargs`, `jiff` `strftime`), custom `Object` / `Function` callbacks, and `fuel` + `stacker` sandboxing |
| [`minijinja-cli`](skills/minijinja-cli/SKILL.md) | Shell, Makefile, Docker & CI (`minijinja-cli` `3.1.x`) | Multi-file JSON/JSON5/YAML/TOML/INI/CBOR/querystring rendering, `-D k=str` vs `k:=json_or_yaml`, `--select`, stdin `-f`, `--expr` / `--expr-out`, `--dump`, `--repl`, `--no-include` / `--safe-path` / `--fuel` / `--strict`, `~/.minijinja.toml`, and verified `3.1.0` `MINIJINJA_SAFE_PATHS` + `line-comment-prefix` gotchas |
| [`minijinja-python`](skills/minijinja-python/SKILL.md) | Python 3 (`minijinja` `3.1.x` & `jinja2` `3.1.6`) | Choosing `minijinja` vs `jinja2`, cross-engine portability (`#1033` keyword-only `truncate(length=)` / `wordwrap(width=)`, `render_str` autoescape trap, `semi_strict`, `#1028`, `#1035`), `Environment(fuel=...)` vs `ImmutableSandboxedEnvironment`, and HuggingFace `chat_template.jinja` (`apply_chat_template`) rules |

## Provenance

Pinned upstream provenance and SHA-256 / Git blob digests are recorded in [`UPSTREAM.md`](UPSTREAM.md), [`NOTICE`](NOTICE), and [`upstream-manifest.json`](upstream-manifest.json) (mirrored under `skills/minijinja-python/references/upstream/`).
