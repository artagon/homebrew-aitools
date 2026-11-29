# HuggingFace `chat_template.jinja` & Jinja Dialect Disambiguation

Adapted from `air-gapped/skills` (`.claude/skills/jinja-expert`, MIT; see `references/upstream/UPSTREAM.md`) and verified against HuggingFace `transformers` (`apply_chat_template`) and MiniJinja `3.1.0` (`minijinja-contrib` / LLM chat-template runners).

## 1. Exact `apply_chat_template` Runtime Contract

HuggingFace `transformers` (and downstream engines such as vLLM, SGLang, and `llama.cpp` / Rust `minijinja` chat-template loaders) evaluates `chat_template.jinja` under a strict subset:

- **Python host environment**: `ImmutableSandboxedEnvironment(trim_blocks=True, lstrip_blocks=True, extensions=["jinja2.ext.loopcontrols"])`.
- **Globals & filters**: `raise_exception(msg)` and `strftime_now(fmt)` globals; `tojson` defaults to `ensure_ascii=False`.
- **Forbidden extensions & methods**: `jinja2.ext.do` (`{% do %}`), `ext.i18n`, and `ext.debug` are **not loaded**; `.append()`, `.pop()`, `.update()`, and `.clear()` raise `SecurityError` in Python and `UnknownMethod` in Rust `minijinja`!
- **Injected variables**: `messages`, `tools` (optional), `documents` (optional), `add_generation_prompt` (`bool`), `continue_final_message` (`bool`, when continuing a trailing assistant turn), `special_tokens_map` entries (`bos_token`, `eos_token`, etc.), and caller `chat_template_kwargs`. Never assume `date_string` is injected — default it via `strftime_now("%Y-%m-%d")` if needed.

## 2. Seven Chat-Template Failure Modes & Defensive Idioms

| # | Failure Mode | Broken Pattern | Defensive Portable Idiom |
| --- | --- | --- | --- |
| 1 | **Multimodal `content` bifurcation** | `{{ message.content }}` prints Python list repr `[{'type': 'text', ...}]` on vision/audio inputs | Branch `{% if message.content is string %}` vs `{% elif message.content is sequence %}` iterating parts (`part.type == "text"`). Never call Python `isinstance`. |
| 2 | **Loop-scope `{% set %}` loss** | `{% set saw_system = true %}` inside `{% for %}` resets after the loop | Declare `{% set ns = namespace(saw_system=false) %}` before the loop and mutate `{% set ns.saw_system = true %}`. |
| 3 | **Missing `add_generation_prompt` / `continue_final_message`** | Hardcoding trailing `<\|im_start\|>assistant\n` breaks SFT training or continuations | Emit the assistant generation header inside `{% if add_generation_prompt %}` at the tail, and suppress the final `eos_token` when `continue_final_message is defined and continue_final_message` on a trailing assistant message. |
| 4 | **`tool_call.function.arguments` type variance** | Assuming `arguments` is always a `dict` or always a JSON `str` | Normalize with `{{ args if args is string else args \| tojson }}` and guard optional `tool_call.id` via `tool_call.id if tool_call.id is defined else ""`. |
| 5 | **Token-shifting stray newlines** | Extra `\n` before `<\|im_start\|>` or `<\|eot_id\|>` degrades generation silently | Assume `trim_blocks=True, lstrip_blocks=True`, use explicit `{%-` / `-%}` around structural blocks, and assert exact token IDs in unit tests. |
| 6 | **Double `bos_token` emission** | Emitting `{{ bos_token }}` when `tokenizer_config.json` already sets `"add_bos_token": true` | Emit BOS in **one** place only; verify `tokenizer_config.json` `add_bos_token` before prepending `{{ bos_token }}`. |
| 7 | **Sandbox / Rust `minijinja` incompatibility** | Using `{% do list.append(x) %}`, `"%s" % x`, or `\|truncate(80)` | Use `namespace()` tuples (`{% set ns.items = ns.items + [x] %}`), `~` / `\|format`, and keyword args (`\|truncate(length=80)`), ensuring parity in both Python `transformers` and Rust `minijinja` tokenizers. |

### Canonical Portable `chat_template.jinja` Skeleton

```jinja
{%- set ns = namespace(has_system=false) -%}
{%- for message in messages -%}
    {%- if message.role == "system" -%}
        {%- set ns.has_system = true -%}
    {%- endif -%}
{%- endfor -%}
{%- if not ns.has_system -%}
    {{- "<|im_start|>system\nYou are a helpful assistant.<|im_end|>\n" -}}
{%- endif -%}
{%- for message in messages -%}
    {{- "<|im_start|>" ~ message.role ~ "\n" -}}
    {%- if message.content is string -%}
        {{- message.content -}}
    {%- elif message.content is sequence -%}
        {%- for part in message.content -%}
            {%- if part.type == "text" -%}
                {{- part.text -}}
            {%- endif -%}
        {%- endfor -%}
    {%- endif -%}
    {%- if message.tool_calls is defined and message.tool_calls -%}
        {%- for tc in message.tool_calls -%}
            {%- set args = tc.function.arguments -%}
            {{- "\n<tool_call>" ~ ({"name": tc.function.name, "arguments": (args if args is mapping else args)} | tojson) ~ "</tool_call>" -}}
        {%- endfor -%}
    {%- endif -%}
    {%- if not (loop.last and message.role == "assistant" and continue_final_message is defined and continue_final_message) -%}
        {{- "<|im_end|>\n" -}}
    {%- endif -%}
{%- endfor -%}
{%- if add_generation_prompt -%}
    {{- "<|im_start|>assistant\n" -}}
{%- endif -%}
```

## 3. Dialect Disambiguation: Ansible `.j2` vs Helm Go `text/template`

- **Ansible (`ansible-core >= 2.19`)**: Adds Ansible-only plugins (`lookup(...)`, `hostvars`, `| default(omit)`, `!unsafe`). Remember: `when:`, `failed_when:`, `changed_when:`, and `until:` take **bare boolean expressions without `{{ }}`** (`when: replicas | int > 1`, never `when: "{{ replicas > 1 }}"`). None of Ansible's lookup/filter plugins exist in stock `jinja2` or `minijinja`.
- **Helm Charts (`templates/*.yaml`, `_helpers.tpl`)**: Use **Go `text/template` + Sprig** (`{{ .Values.image.tag | default "latest" }}`, `{{ include "app.fullname" . }}`), **not Jinja**. Only external `values.yaml.j2` preprocessors run Jinja2 or `minijinja-cli` before `helm upgrade --install`.
