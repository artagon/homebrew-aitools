---
name: minijinja-rust
description: "Integrates, upgrades, and sandboxes Rust minijinja, minijinja-contrib, and minijinja-embed 3.1 crates. Use when writing Rust MiniJinja code, migrating 2.x to 3.x, or configuring fuel and stacker limits. Do not use for minijinja-cli shell commands (minijinja-cli), Python minijinja or Jinja2 (minijinja-python), or Askama/Tera."
license: MIT
compatibility: "Targets Rust 1.70+ with minijinja, minijinja-contrib, and minijinja-embed 3.1.x; offline reference guidance with zero host mutations."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-11-22"
---

# Rust MiniJinja 3.1 Crates, Migration & Sandboxing (`minijinja-rust`)

Skill marker: `artagon-minijinja/minijinja-rust/v1`.

Author idiomatic Rust template rendering with `minijinja`, `minijinja-contrib`, and `minijinja-embed` `3.1.x`, upgrade `2.x` crates cleanly without Cargo feature or `Serde` resolution errors, and harden untrusted template evaluation with `fuel` and `stacker`. Resolve companion references relative to this skill directory:
- [3.0/3.1 migration and Cargo features](references/v3-migration-and-features.md)
- [Values, Object traits, callbacks, and contrib/embed](references/values-objects-and-callbacks.md)
- [Fuel, stacker, autoescaping, and defensive sandboxing](references/security-and-fuel.md)

## 1. Cargo Features & `3.1.x` Baseline

Never emit removed `2.x` feature flags (`loader`, `custom_syntax`, `deserialization`, `key_interning` — all fail Cargo resolution on `3.x`) or the discontinued `minijinja-autoreload` crate:

```toml
[dependencies]
minijinja = { version = "3.1", features = ["serde", "json", "urlencode", "fuel", "stacker", "speedups"] }
minijinja-contrib = { version = "3.1", features = ["pycompat", "datetime", "timezone", "wordwrap", "html_entities"] }
minijinja-embed = "3.1" # optional: pair with [build-dependencies] minijinja-embed = "3.1"
```

- `serde` is **off by default** in `3.x` (`json` uses a built-in serializer without `serde_json`). Enable `features = ["serde"]` only when bridging `Serialize` / `Deserialize` types via `minijinja::value::Serde`.
- Auto-reloading is built into `Environment` via `TemplateSource`: `env.set_loader(path_loader("templates"))` checks mtime+size lock-free on `get_template`; call `env.set_auto_reload(cfg!(debug_assertions))` to avoid per-lookup `stat` calls in production.

## 2. Critical `2.x -> 3.0/3.1` API Rules

1. **Explicit `Serde` wrapper**: `Value::from_serialize(&v)` and `ViaDeserialize<T>` are gone. Wrap `Serialize`/`Deserialize` types explicitly with `minijinja::value::Serde`: `context!(user => Serde(&user))`, `Value::from(Serde(&v))`, and `fn my_filter(cfg: Serde<Config>)`. Native primitives/collections convert via `Into<Value>`; use `Value::from_pairs(iter)` to build maps (collecting `(K, V)` into `Value` produces a sequence of `Tuple`s).
2. **`SyntaxConfig` owns whitespace flags**: `env.set_trim_blocks` / `set_lstrip_blocks` / `set_keep_trailing_newline` moved onto `SyntaxConfig`:
   ```rust
   env.set_syntax(
       env.syntax().to_builder()
           .trim_blocks(true)
           .lstrip_blocks(true)
           .keep_trailing_newline(true)
           .build()?,
   );
   ```
3. **Captured renders & source spans**: Replace `render_and_return_state` / `eval_to_state` / `render_to_write` with `let mut cap = tmpl.render_captured(ctx)?;` (`cap.output()`, `cap.with_state_mut(|s| s.call_macro("card", (arg,)))`) and `tmpl.render_captured_to(ctx, &mut writer)?`. Use `tmpl.render_with_spans(ctx)?` (`3.1.0+`) to map rendered output byte ranges back to template source spans.
4. **Mutable `&mut State`, `Kwargs`, and `StringInput`**: `Object::call`, `Object::call_method`, `State::call_macro`, formatters, and `unknown_method_callback` take `&mut State`; store render-local state with `state.get_or_insert_extension::<T>(|| ...)`. Keyword arguments require `Kwargs` (`Rest<ValueOrKwargs>` when forwarding), and string filters should accept `StringInput` to preserve `AutoEscape` safety provenance (`AutoEscape::Custom("latex".into())` uses `Cow<'static, str>`).
5. **`minijinja-contrib` `jiff` dates & `pycompat`**: `datetimeformat` uses `jiff` `strftime` specifiers (`%Y-%m-%d %H:%M`, not `2.x` `[year]-[month]-[day]`). `minijinja_contrib::add_to_environment(&mut env)` registers filters/globals (`truncate` and `wordwrap` require keyword args `length=` / `width=` in `3.1.0`, issue `#1033`), while Python method compatibility requires `env.set_unknown_method_callback(minijinja_contrib::pycompat::unknown_method_callback)`.

## 3. Defensive Sandboxing & Autoescaping

- **Never compile untrusted data as template source** (`env.template_from_str(user_input)`): pass untrusted strings strictly as context values, name HTML/JSON inline templates (`env.render_named_str("snippet.html", src, ctx)` — `render_str` uses `"<string>"` with `AutoEscape::None`!), and never pipe untrusted input to `|safe` or `|striptags` (`#1035`).
- **For user-authored templates**: enable Cargo features `fuel` + `stacker`, call `env.set_fuel(Some(50_000))` (`3.1` charges 1/instruction + ~1 per 64 B allocated/serialized) and `state.consume_fuel(...)` in custom O(N) filters, disable or jail loaders (`path_loader` rejects `..` and `\`), and enforce a worker wall-clock/memory cap (`#1029`).

## Harmless invocation

Example: `minijinja-rust show how to migrate a Rust MiniJinja 2.x service using AutoReloader, from_serialize, and set_trim_blocks to MiniJinja 3.1`.

Inspect `Cargo.toml` and Rust call sites read-only if present (or produce a self-contained snippet), replace discontinued `2.x` crates/features/APIs with `3.1` equivalents (`path_loader` + `set_auto_reload`, `Serde(&v)`, `SyntaxConfig`, `render_captured`), and report `mutations=none` unless edits were requested.

## Output contract

Return the target crate versions and exact `Cargo.toml` features, idiomatic `3.1.x` Rust code with `2.x -> 3.1` callouts where relevant, autoescaping and `fuel` + `stacker` safety notes (`#1029`, `#1033`, `#1035` when applicable), verification command (`cargo check` / `cargo test`), and skill marker `artagon-minijinja/minijinja-rust/v1`.
