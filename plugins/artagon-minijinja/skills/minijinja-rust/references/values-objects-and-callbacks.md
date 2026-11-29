# Values, `Object` Traits, Callbacks & `minijinja-contrib` (`3.1.x`)

## 1. Native `Into<Value>` vs `Serde<T>`

In MiniJinja `3.x`, Rust primitives (`bool`, integers, floats, `&str`, `String`), tuples (`Tuple`), `Vec<T>`, slices, `Option<T>`, and standard maps (`BTreeMap<K, V>`, `HashMap<K, V>`) implement `Into<Value>` directly without Serde overhead:

```rust
use minijinja::{context, value::{Serde, Value}};
use serde::{Deserialize, Serialize};

#[derive(Serialize, Deserialize)]
struct User {
    id: u64,
    roles: Vec<String>,
}

fn render_profile(env: &minijinja::Environment<'_>, user: &User) -> Result<String, minijinja::Error> {
    let flags = Value::from_pairs([("beta", true), ("audit", false)]);
    let tmpl = env.get_template("profile.html.j2")?;
    tmpl.render(context! {
        user => Serde(user),
        flags => flags,
    })
}
```

- **Tuple vs Map trap**: `vec![("a", 1), ("b", 2)].into_iter().collect::<Value>()` produces a sequence of 2-tuples `[["a", 1], ["b", 2]]`, **not** a map. Always call `Value::from_pairs(iter)` when constructing a map from `(K, V)` pairs.

## 2. Custom Filters, `Kwargs`, and `StringInput`

- Filters or functions that accept keyword arguments **must** extract `Kwargs` (and call `kwargs.assert_all_used()?` so misspelled caller kwargs fail loudly).
- Filters transforming strings should take `minijinja::value::StringInput` rather than `String` or `&str` when they want to inspect or preserve safe-string (`Value::from_safe_string`) provenance.

```rust
use minijinja::value::{Kwargs, StringInput, Value};
use minijinja::{Error, ErrorKind, State};

fn badge(state: &mut State<'_, '_>, text: StringInput<'_>, kwargs: Kwargs) -> Result<Value, Error> {
    let prefix: Option<&str> = kwargs.get("prefix")?;
    kwargs.assert_all_used()?;
    state.consume_fuel(text.as_str().len().div_ceil(64) as u64)?;
    let raw = match prefix {
        Some(p) => format!("[{p}] {}", text.as_str()),
        None => text.as_str().to_owned(),
    };
    if text.is_safe() && prefix.is_none() {
        Ok(Value::from_safe_string(raw))
    } else {
        Ok(Value::from(raw))
    }
}
```

- When writing a variadic wrapper that forwards both positional and keyword arguments to `State::call_macro` or another `Value`, accept `Rest<ValueOrKwargs>`.

## 3. Implementing `Object` & Render-Local Extensions in `3.1`

Dynamic `Object` implementations expose zero-copy Rust structs, lazy rows, or domain handles directly to templates without eager `Serialize` conversion:

```rust
use std::sync::Arc;
use minijinja::value::{Enumerator, Kwargs, Object, Value};
use minijinja::{Error, ErrorKind, State};

#[derive(Debug)]
struct BuildMeta {
    git_sha: String,
    dirty: bool,
}

impl Object for BuildMeta {
    fn get_value(self: &Arc<Self>, key: &Value) -> Option<Value> {
        match key.as_str()? {
            "git_sha" => Some(Value::from(self.git_sha.as_str())),
            "short_sha" => Some(Value::from(&self.git_sha[..self.git_sha.len().min(8)])),
            "dirty" => Some(Value::from(self.dirty)),
            _ => None,
        }
    }

    fn enumerate(self: &Arc<Self>) -> Enumerator {
        Enumerator::Str(&["git_sha", "short_sha", "dirty"])
    }

    fn call_method(
        self: &Arc<Self>,
        _state: &mut State<'_, '_>,
        method: &str,
        args: &[Value],
    ) -> Result<Value, Error> {
        if method == "describe" && args.is_empty() {
            let suffix = if self.dirty { "-dirty" } else { "" };
            return Ok(Value::from(format!("{}{suffix}", &self.git_sha[..self.git_sha.len().min(8)])));
        }
        Err(Error::from(ErrorKind::UnknownMethod))
    }
}
```

- Pass `Value::from_object(BuildMeta { ... })` into `context!`.
- Need per-render mutable counters or asset collectors? Use `state.get_or_insert_extension::<MyCollector>(MyCollector::default)` inside custom functions/filters instead of removed `get_or_set_temp_object`.

## 4. `minijinja-contrib` `3.1.x` Setup & Caveats

```rust
let mut env = minijinja::Environment::new();
minijinja_contrib::add_to_environment(&mut env);
env.set_unknown_method_callback(minijinja_contrib::pycompat::unknown_method_callback);
```

- `add_to_environment` registers `pluralize`, `filesizeformat`, `truncate`, `striptags`, `cycler`, `joiner`, plus feature-gated `wordcount`, `wordwrap`, `datetimeformat`/`dateformat`/`timeformat`/`now()` (`datetime` + `timezone`), and `random`/`lipsum`/`randrange` (`rand`).
- **Separate `pycompat` hook**: `add_to_environment` does **not** install `pycompat`; always call `env.set_unknown_method_callback(pycompat::unknown_method_callback)` explicitly if templates call `.strip()`, `.split()`, `.startswith()`, `.get()`, `.items()`, `.keys()`, or `.values()`.
- **Upstream `3.1.0` keyword-arg gotcha (`#1033`)**: `minijinja-contrib`'s `truncate` and `wordwrap` filters reject positional length/width arguments (`{{ s|truncate(80) }}` raises `too many arguments`). Always author templates with keyword arguments: `{{ s|truncate(length=80) }}` and `{{ s|wordwrap(width=79) }}`.
