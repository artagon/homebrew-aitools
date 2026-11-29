---
name: minijinja-cli
description: "Runs minijinja-cli 3.1 to render templates, evaluate expressions, inspect AST/tokens, and harden CI pipelines. Use when invoking minijinja-cli in shell scripts, Makefiles, or GitOps with JSON/YAML/TOML data, -D defines, or --safe-path. Do not use for Rust crate APIs (minijinja-rust), Python bindings (minijinja-python), or Helm Go templates."
license: MIT
compatibility: "Requires minijinja-cli 3.1.x on PATH for live execution (brew install artagon/aitools/minijinja-cli); offline reference mode performs zero host mutations."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# `minijinja-cli` 3.1 Rendering, Expressions & CI Hardening (`minijinja-cli`)

Skill marker: `artagon-minijinja/minijinja-cli/v1`.

Render templates from JSON/JSON5, YAML, TOML, INI, CBOR, or querystring inputs, evaluate standalone expressions, debug template AST/instructions, and lock down untrusted CI/GitOps builds with `minijinja-cli` `3.1.x`. Resolve companion references relative to this skill directory:
- [Flags, config precedence, and 3.1.0 env/syntax gotchas](references/cli-flags-and-config.md)
- [Makefile, Docker, GitOps, and codegen recipes](references/ci-and-codegen-recipes.md)

## 1. Binary Preflight & Core Invocation Patterns

Check `minijinja-cli --version` before running commands. If unavailable, report `minijinja-cli: UNAVAILABLE` and recommend `brew install artagon/aitools/minijinja-cli` without installing automatically.

```bash
# Render file template with left-to-right merged data files + atomic output (-o):
minijinja-cli --strict --trim-blocks --lstrip-blocks deploy.yaml.j2 base.yaml prod.yaml -o deploy.yaml

# Inline -t template WITH data files requires ""; -E/--expr WITH data files requires - as placeholder:
minijinja-cli -t 'Hello {{ user.name }}!' "" user.json
minijinja-cli --select environments.prod -E 'replicas >= 2 and not debug' --expr-out status - config.toml

# Stdin data (-) requires explicit -f <format>; -D k=str vs k:=json_or_yaml typed value:
jq -c '.release' meta.json | minijinja-cli -f json -D env=prod -D replicas:=3 -D canary:=false app.j2 -
```

- **String vs typed defines**: `-D port=8080` binds string `"8080"`, whereas `-D port:=8080`, `-D tags:='["a","b"]'`, and `-D enabled:=true` parse typed JSON/YAML scalars and collections (bare `-D flag` binds `true`).
- **Autoescape & Python methods**: `-a auto` enables HTML/JSON escaping only for matching template extensions (`.html`, `.xml`, `.json`, `.yaml`); `-t` inline strings default to `none` unless `-a html` / `-a json` is passed. Pass `--py-compat` when templates call Python string/dict methods (`.split()`, `.items()`, `.get()`), because `minijinja-cli` defaults `--py-compat` to `false`.

## 2. Mandatory `3.1.0` CLI & Environment Gotchas

1. **`MINIJINJA_SAFE_PATHS` is plural and does NOT canonicalize**: `--long-help` misprints `[env var: MINIJINJA_SAFE_PATH]`, which `minijinja-cli` silently ignores; the real env var is `MINIJINJA_SAFE_PATHS` (`:`-separated on Unix). Unlike `--safe-path DIR`, `MINIJINJA_SAFE_PATHS` skips `canonicalize()`, so on macOS (`/tmp` -> `/private/tmp`) always prefer repeatable `--safe-path "$dir"` or canonicalize with `cd "$dir" && pwd -P`.
2. **`--syntax` line-comment key is `line-comment-prefix`**: `--help` misprints `line-statement-comment` (which fails with `unknown syntax feature`) and `comment-end=%}` (real default is `#}`). Pass `-s line-statement-prefix=# -s line-comment-prefix=##`.
3. **Inverted boolean env vars & `--fuel 0` trap**: `--no-include` and `--no-newline` map to `MINIJINJA_INCLUDE=false` and `MINIJINJA_NEWLINE=false`. Passing `--fuel 0` is ignored (`fuel > 0` guard) and will **not** clear a non-zero fuel set in `~/.minijinja.toml` or `MINIJINJA_FUEL` — isolate CI runs with `--config-file /dev/null` and `env -u MINIJINJA_FUEL`.
4. **Keyword-only `truncate` & `wordwrap` (`#1033`)**: Bundled `contrib` filters reject positional `|truncate(80)` / `|wordwrap(72)`; always write `|truncate(length=80)` and `|wordwrap(width=72)`.

## 3. Defensive CI & Untrusted Input Rules

- Pass `--strict`, `--no-include` (or `--safe-path DIR`), `--fuel 50000`, and `--config-file /dev/null` in reproducible CI pipelines.
- **Never pass `--env` (`MINIJINJA_ENV=true`) when rendering untrusted templates**, as `ENV` exposes every ambient process secret (`*_TOKEN`, `*_KEY`, CI credentials) to template expressions.
- Helm chart `templates/*.yaml` files use Go `text/template`, not Jinja; use `minijinja-cli` only as an upstream `values.yaml.j2` preprocessor and wrap literal `{{ ... }}` blocks in `{% raw %}...{% endraw %}` or custom `-s` delimiters.

## Harmless invocation

Example: `minijinja-cli render an inline expression against a JSON snippet with --strict and --no-include without modifying any files`.

Verify `minijinja-cli --version` (if present), run a read-only stdout render or `--dump ast` with `--config-file /dev/null --no-include --strict`, and report `mutations=none`.

## Output contract

Return the exact `minijinja-cli` command line (including placeholder `""` when `-t` pairs with data files, placeholder `-` when `-E/--expr` pairs with data files, explicit `-f` on stdin `-`, and `--config-file /dev/null` for hermetic CI), applicable `3.1.0` env/syntax caveats, security flags (`--strict`, `--no-include` / `--safe-path`, `--fuel`, no `--env`), and skill marker `artagon-minijinja/minijinja-cli/v1`.
