# Upstream provenance: ast-grep-outline skill

This skill absorbs the `ast-grep-outline` skill by Herrington Darkholme from
<https://github.com/ast-grep/agent-skill>.

- Commit: `f2175aff21f20cfb8e2db30c28febeb3a2d42b61` (2026-09-13)
- Retrieved: 2026-11-03
- License evidence: the repository has no LICENSE file; its plugin manifest
  `ast-grep/.claude-plugin/plugin.json` declares `"license": "MIT"` and author
  Herrington Darkholme. Copied at the repository owner's direction
  (2026-11-03) with this attribution.

## Vendored files (byte for byte; do not edit)

| Local path | Upstream path | SHA-256 |
| --- | --- | --- |
| `references/upstream/UPSTREAM-SKILL.md` | `ast-grep/skills/outline/SKILL.md` | `e403fca295ad403bad60bbde1ffa320095cba60f99d09bda5c83a224da8b6613` |

The plugin Bats suite checks this hash. To update: download the file at a new
commit, replace it, and record the new commit and hash here.

## Local changes in `SKILL.md`

- Where outline sits between finding files and reading them, and when to hand
  off to ripwire (calls, blast radius) or Serena (definitions, references).
- Bash files: outline needs `sgconfig.yml` `languageGlobs`; run from the root.
- Evidence label: an outline is a syntax view, `SUPPORTED` for what a file
  declares and never for who uses it.
