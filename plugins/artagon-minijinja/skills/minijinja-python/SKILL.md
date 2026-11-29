---
name: minijinja-python
description: "Authors and sandboxes Python minijinja 3.1 and Pallets Jinja2 3.1.6 templates. Use when choosing minijinja vs jinja2 in Python, fixing template portability, sandboxing untrusted renders, or authoring HuggingFace chat_template.jinja. Do not use for Rust crates (minijinja-rust), minijinja-cli shell pipelines (minijinja-cli), or Helm Go charts."
license: MIT
compatibility: "Targets Python 3.10+ with minijinja 3.1.x and/or jinja2 3.1.6; offline reference guidance with zero host mutations."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# Python MiniJinja 3.1, Jinja2 3.1.6 & `chat_template.jinja` (`minijinja-python`)

Skill marker: `artagon-minijinja/minijinja-python/v1`.

Select between Python `minijinja` (`3.1.x`) and Pallets `jinja2` (`3.1.6`), author templates that run portably across Python and Rust/CLI/Go/JS engines, harden untrusted template execution, and write bug-free HuggingFace `chat_template.jinja` files. Resolve companion references relative to this skill directory:
- [Engine selection and Jinja2 vs MiniJinja portability matrix](references/jinja2-vs-minijinja-matrix.md)
- [Python APIs, autoescaping, and defensive sandboxing](references/python-apis-and-sandboxing.md)
- [HuggingFace `chat_template.jinja` and Jinja dialect boundaries](references/chat-templates-and-dialects.md)

Provenance only: `references/upstream/UPSTREAM-SKILL-air-gapped-jinja-expert.md` and `references/upstream/UPSTREAM-REF-tedivm-sandboxed-templates.md` are byte-exact MIT snapshots recorded in `references/upstream/UPSTREAM.md` and `references/upstream/upstream-manifest.json`. Do **not** load `references/upstream/*` at runtime; use this file and the three curated references above.

## 1. Choosing `minijinja` vs `jinja2` in Python

- **Choose `minijinja` (`3.1.x`, `brew install artagon/aitools/python-minijinja` or PyPI `minijinja`)** when templates are shared across Rust/Python/CLI/Go/JS, when bounding untrusted execution via VM `fuel` (`Environment(fuel=50_000)`), or when high-throughput native Rust data serialization matters.
- **Choose Pallets `jinja2` (`3.1.6`)** when integrating with Flask/FastAPI/Starlette (`Jinja2Templates`), `enable_async=True`, `FileSystemBytecodeCache`, custom `jinja2.ext.Extension` AST tags, `{% include ... without context %}`, macro `varargs`/`kwargs`, or `ImmutableSandboxedEnvironment` (`apply_chat_template`).

## 2. Critical Portability & Autoescaping Rules

1. **Autoescape traps in BOTH engines**:
   - `jinja2.Environment()` disables autoescaping by default — always pass `autoescape=select_autoescape(["html", "htm", "xml"])` or `autoescape=True`.
   - `minijinja.Environment()` autoescapes by filename extension, so `env.render_str("<b>{{ x }}</b>", x=val)` uses name `"<string>"` (`None` — **un-escaped**!). Always pass an explicit template name as positional arg 2: `env.render_str("<b>{{ x }}</b>", "snippet.html", x=val)`.
2. **Keyword-only `truncate` & `wordwrap` (`#1033`)**: `minijinja` `3.1.0` rejects positional `|truncate(80)` and `|wordwrap(79)`. Always write `{{ text|truncate(length=80) }}` and `{{ text|wordwrap(width=79) }}` so templates work in both `jinja2` and `minijinja`.
3. **Filters + `namespace()` over Python methods**: `minijinja` in Python enables `pycompat=True` (26 read-only `str`/`dict`/`list.count` methods), but mutating `.append()` / `.update()` fail in both `minijinja` and `ImmutableSandboxedEnvironment`, and `%` in `minijinja` is modulo only (use `"%s"|format(x)` or `~`, never `"%s" % x`).
4. **Python `minijinja` `3.1.0` caveats**: `__init__.pyi` omits `"semi_strict"` from `_Behavior` even though `Environment(undefined_behavior="semi_strict")` works at runtime; `{{ undef|length }}` returns `"0"` in `"strict"` mode (`#1028`); `now()` / `datetimeformat` / `random` are not compiled into `minijinja-py` (register via `env.filters` / `env.globals`); and custom delimiter kwargs on `Environment(...)` apply non-atomically.

## 3. Sandboxing & HuggingFace `chat_template.jinja`

- **Never compile untrusted data as template source** (`render_str(user_input)`, `Template(user_input)`, `render_template_string(user_input)`), and never use `|striptags` (`#1035`) or deprecated `bleach` as an HTML sanitizer (sanitize in Python with `nh3` + `markupsafe.Markup`).
- **User-authored templates**:
  - In `minijinja`: set `Environment(fuel=50_000, recursion_limit=64, undefined_behavior="semi_strict")`, jail templates via `load_from_path`, pass **only plain `dict`/`list`/primitives** (never live ORM/service objects — public methods are callable and `dict["_secret"]` keys remain readable!), and enforce a worker timeout (`#1029`).
  - In `jinja2`: use `ImmutableSandboxedEnvironment(autoescape=True)`, catch `jinja2.sandbox.SecurityError`, and enforce external wall-clock/memory limits.
- **HuggingFace `chat_template.jinja` (`apply_chat_template`)**: runs inside `ImmutableSandboxedEnvironment(trim_blocks=True, lstrip_blocks=True, extensions=[loopcontrols])` with `tojson(ensure_ascii=False)`. Branch `message.content is string` vs multimodal content-part sequences, track loop state via `namespace()`, guard `tool_call.function.arguments` (`args if args is string else args | tojson`), test both `add_generation_prompt=True/False`, and never emit `{{ bos_token }}` when `add_bos_token=True`.

## Harmless invocation

Example: `minijinja-python audit a Jinja2 template or chat_template.jinja for MiniJinja 3.1 portability, autoescaping, and sandbox safety`.

Inspect the Python call sites and `.j2` / `.jinja` files read-only, flag autoescape, `#1033` positional kwargs, loop-scope, and sandbox issues with concrete fixes, and report `mutations=none` unless edits were requested.

## Output contract

Return the selected engine (`minijinja` `3.1.x`, `jinja2` `3.1.6`, or dual-portable), exact `Environment` configuration (explicit autoescape, `undefined_behavior` / `StrictUndefined`, sandbox / `fuel` bounds), portable template code, verification snippet (`pytest`), and skill marker `artagon-minijinja/minijinja-python/v1`.
