# MiniJinja 2.x -> 3.0/3.1 Rust Migration & Cargo Features

Grounded against upstream `mitsuhiko/minijinja` `3.1.0` (`rust-version = "1.70"`).

## 1. Cargo Feature Matrix (`minijinja = "3.1"`)

### Default Features (Enabled Out of the Box)
- `builtins` — Built-in filters, tests, and global functions (`range`, `dict`, `namespace`, `debug`). Note: `escape`/`e`, `safe`, `defined`, `undefined`, and `none` stay available even with `default-features = false`.
- `debug` — Detailed `Error` source context snippets (`env.set_debug(true)`).
- `macros` — `{% macro %}` and `{% call %}` blocks.
- `multi_template` — `{% extends %}`, `{% include %}`, `{% import %}`, `{% from %}` (`path_loader` lives directly in `minijinja` without an extra feature).
- `adjacent_loop_items` — `loop.previtem` and `loop.nextitem`.
- `std_collections` — `Value` conversions for `BTreeMap`, `HashMap`, `BTreeSet`, `HashSet`.

### Optional Features
- `serde` — **Off by default since `3.0.0`.** Enables `minijinja::value::Serde<T>` for `serde::Serialize` and `serde::Deserialize` types.
- `json` — Enables `|tojson` using MiniJinja's built-in JSON serializer (no `serde_json` dependency).
- `urlencode` — Enables `|urlencode`.
- `preserve_order` — Uses `indexmap` inside `Value` maps to preserve insertion order.
- `unicode` — Enables Unicode identifier parsing and grapheme/character sorting.
- `loop_controls` — Enables `{% break %}` and `{% continue %}`.
- `speedups` — Enables `v_htmlescape`, `zmij`, and `itoa` fast paths.
- `fuel` — Enables VM instruction and allocation fuel tracking (`env.set_fuel(Some(n))`).
- `stacker` — Dynamically grows the Rust call stack on deeply nested expressions/AST evaluation.

### Removed `2.x` Features & Crates (Fail Cargo Resolution on `3.x`)
| Removed `2.x` Item | `3.1.x` Replacement |
| --- | --- |
| `features = ["loader"]` | Remove feature; `minijinja::path_loader` is built in (`TemplateSource` powers `Environment` directly). |
| `features = ["custom_syntax"]` | Remove feature; `SyntaxConfig` (`env.set_syntax(...)`) is always available. |
| `features = ["deserialization"]` | Use `features = ["serde"]` and `Serde<T>` (`let cfg: Serde<MyConfig> = ...`). |
| `features = ["key_interning"]` | Removed; `3.0` replaced string key interning with `SmallStr` inline strings. |
| `minijinja-autoreload` crate | **Discontinued.** `Environment` reloads lock-free via `path_loader` + `env.set_auto_reload(true)`. |

## 2. Complete `2.x -> 3.0/3.1` API Migration Table

| Area | MiniJinja `2.x` (Broken on `3.x`) | MiniJinja `3.1.0` Idiom |
| --- | --- | --- |
| Serde context & values | `Value::from_serialize(&v)`, `context!(x => &serde_val)`, `ViaDeserialize<T>` | `use minijinja::value::Serde;` -> `Value::from(Serde(&v))`, `context!(x => Serde(&v))`, `fn f(Serde(x): Serde<T>)` |
| Map construction | `pairs.into_iter().collect::<Value>()` | `Value::from_pairs(pairs)` (`collect::<Value>()` on `(K, V)` now creates a sequence of 2-element `Tuple`s!) |
| Auto-reloading | `AutoReloader::new(\|notifier\| { ... })` + `reloader.acquire_env()?` | Single shared `Environment` (`Arc<Environment>`): `env.set_loader(path_loader("templates")); env.set_auto_reload(cfg!(debug_assertions));` |
| Whitespace settings | `env.set_trim_blocks(true)`, `env.set_lstrip_blocks(true)`, `env.set_keep_trailing_newline(true)` | `env.set_syntax(env.syntax().to_builder().trim_blocks(true).lstrip_blocks(true).keep_trailing_newline(true).build()?)` |
| Rendered state & macros | `let (out, state) = tmpl.render_and_return_state(ctx)?;` / `tmpl.eval_to_state(ctx)?` | `let mut cap = tmpl.render_captured(ctx)?; let out = cap.output(); cap.with_state_mut(\|s\| s.call_macro("m", (1,)))?;` |
| Streaming writes | `tmpl.render_to_write(ctx, &mut w)?` | `tmpl.render_captured_to(ctx, &mut w)?;` |
| Output source mapping | Unavailable in `2.x` / `3.0` | `let rendered = tmpl.render_with_spans(ctx)?;` (`3.1.0+`, maps output byte offsets to template `Span`s) |
| Mutable `State` | `&State` in `Object::call`, `call_method`, `format`, `unknown_method_callback` | `&mut State` in dynamic calls; store typed render-local state via `state.get_or_insert_extension::<MyExt>(\|\| MyExt::default())` |
| Keyword arguments | `Value` / `Rest<Value>` implicitly absorbed kwargs | Rejected by `Value`; accept `Kwargs` explicitly (or `Rest<ValueOrKwargs>` when forwarding to another callable) |
| Custom `AutoEscape` | `AutoEscape::Custom("tex")` (`Copy`, `state.auto_escape()` by value) | `AutoEscape::Custom("tex".into())` (`Cow<'static, str>`, non-`Copy`; `state.auto_escape()` returns `&AutoEscape`) |
| `minijinja-contrib` dates | `time` crate specifiers (`[year]-[month]-[day]`) | `jiff` `strftime` specifiers (`%Y-%m-%d %H:%M:%S`); `timezone` reads OS tzdb with bundled `jiff` fallback (`3.1.0`) |

## 3. Production Loader & `minijinja-embed` Pattern

Combine compile-time embedding in release builds with lock-free live reloading in debug builds:

```rust
// build.rs
fn main() {
    minijinja_embed::embed_templates!("src/templates");
}

// src/templates.rs
use minijinja::{path_loader, Environment};

pub fn build_env() -> Result<Environment<'static>, minijinja::Error> {
    let mut env = Environment::new();
    env.set_syntax(
        env.syntax()
            .to_builder()
            .trim_blocks(true)
            .lstrip_blocks(true)
            .build()?,
    );
    #[cfg(debug_assertions)]
    {
        env.set_loader(path_loader("src/templates"));
        env.set_auto_reload(true);
    }
    #[cfg(not(debug_assertions))]
    {
        minijinja_embed::load_templates!(&mut env);
        env.set_auto_reload(false);
    }
    Ok(env)
}
```
