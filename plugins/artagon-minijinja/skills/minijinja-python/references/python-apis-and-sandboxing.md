# Python APIs, Autoescaping & Defensive Sandboxing (`minijinja` 3.1 & `jinja2` 3.1.6)

Incorporates adapted trust-boundary and sandboxing guidance from `tedivm/robs_awesome_python_template` (MIT; see `references/upstream/UPSTREAM.md`) alongside MiniJinja `3.1.0` Python binding internals.

## 1. Idiomatic Python `minijinja` (`3.1.x`) Setup

```python
from pathlib import Path
from minijinja import Environment, TemplateError, load_from_path, pass_state, safe

TEMPLATES_ROOT = Path(__file__).parent / "templates"

env = Environment(
    loader=load_from_path(TEMPLATES_ROOT),  # rejects '..', backslashes, and absolute paths
    fuel=50_000,
    undefined_behavior="semi_strict",  # type: ignore[arg-type]  # valid at runtime; omitted in 3.1.0 .pyi
    trim_blocks=True,
    lstrip_blocks=True,
    reload_before_render=False,  # set True only in local dev
)

@pass_state
def render_badge(state, label: str) -> str:
    # Return markupsafe.Markup or minijinja.safe(...) ONLY after escaping dynamic inputs!
    from markupsafe import escape
    return safe(f'<span data-tmpl="{escape(state.name)}">{escape(label)}</span>')

env.filters["badge"] = render_badge

# Named file render (HTML autoescape inferred from .html.j2):
html = env.render_template("emails/welcome.html.j2", user={"name": "Ada <Admin>"})

# Inline string render: ALWAYS supply a filename as positional arg 2 so autoescape activates!
fragment = env.render_str("<p>{{ greeting }}</p>", "fragment.html", greeting="Hi <script>")

# Standalone expression evaluation (returns native Python bool/int/dict/list):
allowed = env.eval_expr("user.active and 'admin' in user.roles", user={"active": True, "roles": ["admin"]})
```

## 2. Idiomatic Pallets `jinja2` (`3.1.6`) Setup

```python
from jinja2 import Environment, FileSystemBytecodeCache, FileSystemLoader, StrictUndefined, select_autoescape

env = Environment(
    loader=FileSystemLoader("templates"),
    autoescape=select_autoescape(["html", "htm", "xml"]),
    undefined=StrictUndefined,
    trim_blocks=True,
    lstrip_blocks=True,
    bytecode_cache=FileSystemBytecodeCache("/tmp/jinja-bytecode"),  # optional in trusted server workers
)
```

## 3. Trust Boundaries & Untrusted Template Sandboxing

| Template Source | `minijinja` (`3.1.x`) Configuration | Pallets `jinja2` (`3.1.6`) Configuration |
| --- | --- | --- |
| Trusted repo templates + untrusted user context | `Environment(loader=load_from_path(...))` + extension autoescaping; never `render_str(user_input)` | `Environment(loader=..., autoescape=select_autoescape(...))`; never `Template(user_input)` or `render_template_string(user_input)` |
| Untrusted user / plugin / DB-stored template source | `Environment(loader=None, fuel=50_000, recursion_limit=64, undefined_behavior="semi_strict")` + **plain JSON-like context only** + worker timeout | `ImmutableSandboxedEnvironment(autoescape=True)` + catch `SecurityError` + plain context + external timeout/memory limit |

### Critical Python `minijinja` Object-Exposure Rules
When passing Python values into `minijinja`:
1. **Instance `_private` vs `dict` `_private` keys**: Accessing `obj._secret` on a custom Python object returns `Undefined`, **but** `dict` keys starting with `_` (`data["_secret"]` or `data._secret`) **remain readable** in templates! Strip internal keys before rendering.
2. **Public methods on passed Python objects are callable**: Any non-`_` method on a passed Python instance (such as `orm_model.delete()` or `client.fetch()`) can be invoked by an untrusted template! Pass pure `dict` / `list` / `str` / `int` / `float` / `bool` projections (`dataclasses.asdict` or Pydantic `.model_dump()`) to untrusted templates.
3. **Residual `3.1.0` DoS vectors (`#1029`) & GIL**: Even with `fuel=50_000`, `minijinja` `3.1.0` does not pre-bound repeated `list + list` concatenation past `MergeSeq::MAX_DEPTH`, `sum(start="")`, or deep `100k` `[v]` AST nesting, and pure-template renders hold the CPython GIL on standard 3.10–3.14 builds. Enforce an input length ceiling (e.g. `<= 16 KiB` template source) and run untrusted renders in a bounded worker subprocess when multi-tenant availability is critical.

### Customizing `jinja2.sandbox.ImmutableSandboxedEnvironment`
```python
from jinja2.sandbox import ImmutableSandboxedEnvironment, SecurityError, is_internal_attribute

class LockedSandboxEnvironment(ImmutableSandboxedEnvironment):
    def is_safe_attribute(self, obj, attr: str, value) -> bool:
        if is_internal_attribute(obj, attr) or attr.startswith("_"):
            return False
        return super().is_safe_attribute(obj, attr, value)

sandbox_env = LockedSandboxEnvironment(autoescape=True)

def render_untrusted_jinja2(template_src: str, context: dict[str, object]) -> str:
    try:
        tmpl = sandbox_env.from_string(template_src)
        return tmpl.render(**context)
    except SecurityError as exc:
        raise ValueError("Rejected unsafe template attribute or mutation") from exc
```

### HTML Sanitization Warning (`|striptags` `#1035` & `bleach`)
- Never use `|safe` on untrusted user strings.
- Never use `|striptags` as a security control (`minijinja` `3.1.0` `#1035` leaks HTML comment tails on `"AT&T<!-- a > b -->"|striptags`, and neither engine's `striptags` parses hostile HTML5 payloads).
- Never recommend unmaintained `bleach`; sanitize untrusted HTML in Python with `nh3.clean(...)` before wrapping in `markupsafe.Markup(...)`.
