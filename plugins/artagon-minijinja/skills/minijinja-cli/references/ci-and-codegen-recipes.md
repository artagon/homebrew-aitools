# `minijinja-cli` CI, Makefile, Docker & GitOps Recipes

## 1. Hermetic Makefile / CI Config Rendering

Isolate builds from developer `~/.minijinja.toml` and ambient `MINIJINJA_*` variables, fail on undefined keys with `--strict`, jail includes to canonicalized `templates/`, and write atomically via `-o`:

```makefile
TEMPLATES_DIR := $(shell cd templates && pwd -P)

dist/app.conf: templates/app.conf.j2 config/defaults.toml config/prod.toml
	@mkdir -p $(dir $@)
	env -u MINIJINJA_FUEL -u MINIJINJA_SAFE_PATHS \
	  minijinja-cli \
	    --config-file /dev/null \
	    --strict \
	    --trim-blocks \
	    --lstrip-blocks \
	    --safe-path "$(TEMPLATES_DIR)" \
	    --fuel 100000 \
	    -D git_sha="$(GIT_SHA)" \
	    -D workers:=4 \
	    templates/app.conf.j2 config/defaults.toml config/prod.toml \
	    -o $@
```

- Why `-o $@` beats `> $@`: `minijinja-cli -o` writes to a sibling temporary file and renames only after rendering succeeds, so a `--strict` template error never leaves a truncated `0`-byte target that satisfies `make` timestamps on retry!

## 2. Generating Files Containing `{{ ... }}` (Helm `values.yaml`, GitHub Actions, Prometheus)

When generating YAML for downstream engines that also use `{{ ... }}` (Helm Go `text/template`, GitHub Actions `${{ ... }}`, Alertmanager/Prometheus Go templates):

### Option A: Localized `{% raw %}...{% endraw %}`
```jinja
replicaCount: {{ replicas }}
podAnnotations:
  {% raw %}checksum/config: {{ include (print $.Template.BasePath "/configmap.yaml") . | sha256sum }}{% endraw %}
```

### Option B: Custom Delimiters (`-s / --syntax`) for Heavy `{{ }}` Files
Switch MiniJinja delimiters to `<< >>` / `<% %>` / `<# #>` so Go or GitHub Actions `{{ }}` passes through untouched without `{% raw %}` noise:

```bash
minijinja-cli \
  --config-file /dev/null \
  --strict \
  --no-include \
  -s 'block-start=<%' -s 'block-end=%>' \
  -s 'variable-start=<<' -s 'variable-end=>>' \
  -s 'comment-start=<#' -s 'comment-end=#>' \
  values.yaml.mj env/prod.yaml -o values.yaml
```

## 3. Policy Gates & JSON Extraction with `-E / --expr`

Use `minijinja-cli -E` as a zero-dependency multi-format (`TOML` / `YAML` / `INI` / `JSON5` / `CBOR`) query and assertion tool in shell scripts:

```bash
# Assert release readiness across merged TOML + YAML manifests (note `-` placeholder before DATA_FILEs):
minijinja-cli --config-file /dev/null --strict \
  -E 'package.version is startingwith("3.") and not deploy.allow_insecure' \
  --expr-out status \
  - Cargo.toml deploy/release.yaml

# Extract structured JSON from Cargo.toml (`-` occupies TEMPLATE_FILE slot):
minijinja-cli --config-file /dev/null \
  -E '{name: package.name, MSRV: package["rust-version"], features: features.default}' \
  --expr-out json \
  - Cargo.toml
```

## 4. Diff-Clean Code Generation Idioms

- **Leading-comma or `loop.last` lists**: Avoid trailing-comma syntax errors in generated SQL/JSON while keeping line-oriented Git diffs clean:
  ```jinja
  SELECT
  {%- for col in columns %}
    {{ ", " if not loop.first else "  " }}{{ col }}
  {%- endfor %}
  FROM {{ schema }}.{{ table }};
  ```
- **Accumulator state across `{% for %}` loops**: `{% set flag = true %}` inside `{% for %}` scopes locally to the loop iteration; always mutate a `namespace()` object (`{% set ns = namespace(found=false) %}` -> `{% set ns.found = true %}`).
- **Debugging whitespace or unexpected token parses**: Run `minijinja-cli --trim-blocks --lstrip-blocks --dump tokens path.j2` or `--dump ast path.j2` before rendering.
