# Pinned MiniJinja & Jinja2 Upstream Resources

Primary engine reference: https://github.com/mitsuhiko/minijinja/tree/92956d06cd6a423a7669e87a2401453d3edeade1 (`3.1.0`, `Apache-2.0`) and https://github.com/pallets/jinja/tree/5ef70112a1ff19c05324ff889dd30405b1002044 (`3.1.6`, `BSD-3-Clause`).

Absorbed MIT skill snapshots:
- https://github.com/air-gapped/skills/tree/53c8d30e0bcf00f637e87ef803805020d1c5ee96 (`.claude/skills/jinja-expert/SKILL.md` + `LICENSE`, Copyright (c) 2026 Jörgen, MIT License).
- https://github.com/tedivm/robs_awesome_python_template/tree/9676322e66fe2e7ceef4ef9ec379a7994f6f5a79 (`{{cookiecutter.__package_slug}}/.agents/skills/jinja-templates/references/sandboxed-templates.md` + `LICENSE`, Copyright (c) 2022 Robert Hafner, MIT License).

The vendored files under `skills/minijinja-python/references/upstream/` are byte-exact copies from their pinned Git commits, screened line-by-line for prompt injection, hidden Unicode, credentials, and machine-local paths. `upstream-manifest.json` (mirrored portably alongside `UPSTREAM.md` under `skills/minijinja-python/references/upstream/`) records each SHA-256 digest and 40-character Git blob SHA-1. Upstream skill entrypoints are renamed `UPSTREAM-SKILL-*.md` (and `UPSTREAM-REF-*.md`) locally to prevent duplicate nested `SKILL.md` discovery while preserving exact upstream bytes and standalone MIT attribution. No binaries, hooks, MCP servers, or live host configuration mutations are bundled.

The Artagon entrypoints (`minijinja-rust`, `minijinja-cli`, `minijinja-python`) and companion references are original adaptations licensed under MIT (`LICENSE`). They incorporate MiniJinja `3.0.0`–`3.1.0` breaking changes (`Serde` wrapper, built-in `TemplateSource` auto-reloading replacing discontinued `minijinja-autoreload`, `SyntaxConfig`, `render_captured` / `render_with_spans`, `&mut State`, `Kwargs`, `jiff` `strftime`), verified `minijinja-cli` `3.1.0` flags and environment caveats (`MINIJINJA_SAFE_PATHS` plural + non-canonicalization, `line-comment-prefix`), and Python `minijinja` vs `jinja2` portability, sandboxing (`fuel` + `stacker` vs `ImmutableSandboxedEnvironment`), and HuggingFace `chat_template.jinja` contracts.

Full vendored resource inventory:

- `skills/minijinja-python/references/upstream/UPSTREAM-SKILL-air-gapped-jinja-expert.md` <- `air-gapped/skills@53c8d30e0bcf00f637e87ef803805020d1c5ee96:.claude/skills/jinja-expert/SKILL.md`; SHA256 `1eb1335a3b9ef4705ae66e1752b941ca182a4c51e66c6dc25b5ec75f9de3e999` (`git_blob` `63a6e18fe6240af0d349f9a613a88f3f1f187f0b`)
- `skills/minijinja-python/references/upstream/LICENSE.air-gapped-skills` <- `air-gapped/skills@53c8d30e0bcf00f637e87ef803805020d1c5ee96:LICENSE`; SHA256 `514c0bf45c357b51c23d31bd0a349c4a49e0c63567ba0c4c6899e1b45bb93c1a` (`git_blob` `ffda28c4a14ad74c3df7d5b9ca6bce9b60f5b931`)
- `skills/minijinja-python/references/upstream/UPSTREAM-REF-tedivm-sandboxed-templates.md` <- `tedivm/robs_awesome_python_template@9676322e66fe2e7ceef4ef9ec379a7994f6f5a79:{{cookiecutter.__package_slug}}/.agents/skills/jinja-templates/references/sandboxed-templates.md`; SHA256 `7f05665d8679cf6a5c5aa00dbce2a3f7b8f292b31fdea29869093b38dde857aa` (`git_blob` `4891a9eac3cc8896e615707e55144298fd073058`)
- `skills/minijinja-python/references/upstream/LICENSE.tedivm-robs-awesome-python-template` <- `tedivm/robs_awesome_python_template@9676322e66fe2e7ceef4ef9ec379a7994f6f5a79:LICENSE`; SHA256 `40a48703d5f5baa00eee9e531fa07a8ba3b08ad4bfa37941ce9479452e05de60` (`git_blob` `938d493f4d8fa940c7bfe7258b1b97d1aede32e8`)
