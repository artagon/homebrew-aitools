# Pallets Jinja2 (`3.1.6`) vs Python MiniJinja (`3.1.0`) Compatibility Matrix

Verified against upstream `mitsuhiko/minijinja` `3.1.0` (`minijinja-py/`) and `pallets/jinja` `3.1.6`.

## 1. Architectural Trade-Offs

| Dimension | Python `minijinja` (`3.1.0`) | Pallets `jinja2` (`3.1.6`) |
| --- | --- | --- |
| Runtime & dependencies | Native Rust PyO3 `abi3-py310` (`requires-python >= 3.10`), zero required runtime dependencies (honors `markupsafe` `__html__` protocol automatically) | Pure Python + `MarkupSafe >= 2.0` |
| Cross-language parity | Identical VM semantics across Rust (`minijinja`), CLI (`minijinja-cli`), Python, Go (`minijinja-go/v3`), and WASM JS (`minijinja-js`) | Python-only reference implementation |
| Execution bounding | Built-in VM `fuel` counter (`Environment(fuel=50_000)`) charging instructions + ~64 B allocations | No `fuel` counter; relies on external timeout/process limits |
| Framework & async ecosystem | Sync rendering (`eval_expr`, `render_template`, `render_str`); holds CPython GIL during pure-template VM execution (releases GIL only across Python callbacks) | Native `enable_async=True`, `FileSystemBytecodeCache`, `jinja2.ext.Extension`, Starlette/FastAPI `Jinja2Templates`, Flask |
| Bundled `contrib` filters in Python | Compiles `pycompat` (`True` by default), `html_entities`, and `wordwrap` (`pluralize`, `filesizeformat`, `truncate`, `striptags`, `cycler`, `joiner`, `wordwrap`). **Omits** `datetime`/`timezone` (`now()`, `datetimeformat`), `rand`, and `wordcount`. | Core filters include `xmlattr`, `urlize`, `forceescape`, `center`, `truncate`, `wordwrap`, `filesizeformat`, `striptags`. |

## 2. Syntax & Filter Portability Matrix

| Feature / Construct | Pallets `jinja2` (`3.1.6`) | `minijinja` (`3.1.0`) | Portable Authoring Rule |
| --- | --- | --- | --- |
| `truncate` & `wordwrap` args (**#1033**, open in `3.1.0`) | Accepts positional or keyword (`\|truncate(80)`, `\|wordwrap(79)`) | **Rejects positional args** (`too many arguments`)! | Always pass keyword arguments: `{{ s\|truncate(length=80) }}` and `{{ s\|wordwrap(width=79) }}`. |
| Autoescaping on `Environment()` | **Off by default** (`autoescape=False`). Requires `autoescape=select_autoescape(["html", "xml"])` or `True`. | Extension-based by default (`.html`/`.htm`/`.xml` -> HTML; `.json`/`.json5`/`.js`/`.yaml`/`.yml` -> JSON, stripping one `.j2`/`.jinja`/`.jinja2`). **Trap**: `render_str(src, **ctx)` uses `"<string>"` (`None`!) unless `render_str(src, "x.html", **ctx)` is called. | Name template files `*.html.j2` (never double-suffix `*.html.j2.jinja`) and pass an explicit `.html`/`.json` name on string renders. |
| Primitive methods | Exposes all Python methods (`s.split()`, `d.items()`, `xs.append()`) | Core has none; `pycompat=True` (default in `minijinja-py`, off in CLI/Rust unless enabled) adds 26 read-only `str`/`dict`/`list.count` methods; mutating `.append()`/`.update()` never exist. | Prefer filters (`d\|items`, `s\|split`, `s\|upper`, `xs\|length`) and `namespace()` accumulators. |
| `%` operator on strings | `"%s" % name` works alongside `"%s"\|format(name)` | `%` is arithmetic modulo **only** (`"%s" % name` fails!). | Always use `"%s"\|format(name)` or `~` concatenation (`~` escapes only unsafe operands in `3.1.0` `#1020`). |
| `{% include %}` & `{% import %}` | Supports `with context` / `without context`; macros expose `varargs` & `kwargs`. | `with context` / `without context` and macro `varargs` / `kwargs` are **unsupported** (`ignore missing` and fallback template lists `{% include ["a.j2", "b.j2"] %}` work); `_private` names are hidden on `import` (`3.0.2+`). | Replace `include ... without context` with explicit macro imports: `{% from "cards.html.j2" import render_card %}`. |
| Undefined behavior | `Undefined`, `ChainableUndefined`, `DebugUndefined`, `StrictUndefined` | `"lenient"` (default), `"chainable"`, `"semi_strict"` (allows `{% if x %}` truthiness check while failing `{{ x }}` / iteration!), `"strict"`. *(Note: `3.1.0` `.pyi` stub omits `"semi_strict"`, and `#1028` causes `{{ undef\|length }}` to return `"0"` in `"strict"` mode.)* | Guard optional values with `is defined` or `\|default(...)` and run tests under `"semi_strict"` / `StrictUndefined`. |
| Math, `round`, & `tojson` | Python floor `//`, `%`, bank-rounding `round` (`"common"`/`"ceil"`/`"floor"`), compact/pretty `tojson` | Since `3.0.0`–`3.0.4`, matches Python floor `//`, `%`, `/ 0` error, half-to-even `round(..., method=)`, `sum(attribute=, start=)`, `replace(..., count=)`, and `tojson` spacing. | Compatible in `3.1.0`; avoid `xmlattr`, `urlize`, `center`, `forceescape` in shared templates (or register custom filters). |
| Custom delimiter setup | Atomic constructor kwargs (`variable_start_string=...`, `block_start_string=...`) | `minijinja.Environment(...)` mutates delimiter properties sequentially (`__init__.py:108`), raising `TemplateError` if a new delimiter transiently equals an un-updated default delimiter. | Choose disjoint custom delimiters (e.g. `<< >>`, `<% %>`, `<# #>`) rather than swapping `{{` and `{%`. |
