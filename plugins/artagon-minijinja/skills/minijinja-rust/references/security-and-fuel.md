# Fuel, `stacker`, Autoescaping & Defensive Sandboxing (`3.1.x`)

## 1. Server-Side Template Injection (SSTI) Boundary

1. **Trusted template + untrusted data**: Compile only static or developer-owned templates (`path_loader` or `minijinja-embed`), pass user data exclusively via `context!`, and verify HTML/JSON autoescaping is active. Never pass `user_input` into `env.template_from_str(...)` or `env.render_str(...)`.
2. **Inline string autoescape trap**: `env.render_str(source, ctx)` and `env.template_from_str(source)` default the template name to `"<string>"`, which resolves to `AutoEscape::None`! Always use `env.render_named_str("fragment.html", source, ctx)` or `env.template_from_named_str("fragment.html", source)` (or override `env.set_auto_escape_callback(|_| AutoEscape::Html)`).
3. **Suffix stripping rule**: Default autoescaping strips at most **one** `.j2`, `.jinja`, or `.jinja2` suffix (`email.html.j2` -> `AutoEscape::Html`, `payload.json.j2` -> `AutoEscape::Json`, whereas double-suffixed `email.html.j2.jinja` falls back to `AutoEscape::None`).
4. **Never rely on `|striptags` as an HTML sanitizer**: Aside from `|striptags` not being an allowlist HTML sanitizer (use `ammonia` in Rust before marking `Value::from_safe_string`), MiniJinja `3.1.0` issue `#1035` leaks HTML comment tails after unterminated entities (`"AT&T<!-- a > b -->"|striptags`).

## 2. Hardening User-Authored Templates (`fuel` + `stacker`)

When multi-tenant or user-authored templates are an explicit product requirement:

```rust
use minijinja::{AutoEscape, Environment, UndefinedBehavior};

pub fn build_sandboxed_env() -> Environment<'static> {
    let mut env = Environment::new();
    env.set_fuel(Some(50_000)); // requires features = ["fuel", "stacker"]
    env.set_recursion_limit(64);
    env.set_undefined_behavior(UndefinedBehavior::SemiStrict);
    env.set_auto_escape_callback(|name| {
        if name.ends_with(".json") || name.ends_with(".json.j2") {
            AutoEscape::Json
        } else {
            AutoEscape::Html
        }
    });
    // Omit set_loader entirely unless includes from a jailed directory are required.
    env
}
```

### What `fuel` Bounds in `3.1.0` — and Residual `#1029` Gaps
- **Bounded by `fuel` + core caps**:
  - Every bytecode instruction charges `1` fuel unit (`ErrorKind::OutOfFuel` when exhausted).
  - In `3.1.0`, string/sequence allocations and built-in formatting filters charge ~`1` fuel unit per `64` bytes produced.
  - Built-in `range()` is hard-capped at `100,000` elements.
  - `path_loader` rejects parent traversal (`..`), absolute paths, drive prefixes, and backslashes (`\`).
- **Residual `3.1.0` DoS vectors (`#1029`) requiring defense-in-depth**:
  1. **Deep AST/expression nesting (`100k` `[v]` literals)**: Overflows the default OS thread stack during parsing/evaluation unless Cargo feature `stacker` is enabled.
  2. **Repeated `list + list` concatenation & `sum(start="")`**: Repeated `{% set xs = xs + xs %}` flattens eagerly past `MergeSeq::MAX_DEPTH`, and `sum(start="")` or `|string` on large lazy repeats can allocate megabytes before post-hoc fuel charging trips.
  3. **Mitigation**: Enable `features = ["fuel", "stacker"]`, charge `state.consume_fuel(...)` before allocating in every custom filter/function, pass plain bounded `Value` maps (never stateful `Object` handles with I/O or lock acquisition), and enforce a bounded worker/subprocess wall-clock timeout and request body size limit.

## 3. `UndefinedBehavior` Selection

| Mode | Behavior on Missing Variable | Recommended Use |
| --- | --- | --- |
| `UndefinedBehavior::Lenient` | Prints `""`, iterates `0` times, truthiness `false`; chaining 2 levels fails | Legacy HTML templates only |
| `UndefinedBehavior::Chainable` | Nested `a.b.c` stays `Undefined` (`""` / `false`) | Loosely structured optional payloads |
| `UndefinedBehavior::SemiStrict` | Allows `{% if x %}` / `is defined` checks, but errors on print `{{ x }}`, iteration, or math | **Recommended default** for new Rust services & codegen |
| `UndefinedBehavior::Strict` | Errors on almost any touch except `is defined` / `is undefined` / `|default` | High-assurance config/SQL/CI generation |
