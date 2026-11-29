# Upstream provenance: ast-grep skill

This skill absorbs the `ast-grep` skill by Herrington Darkholme from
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
| `references/upstream/UPSTREAM-SKILL.md` | `ast-grep/skills/ast-grep/SKILL.md` | `a18b68ab555758b85915937cf252d70b0261f930a07ce52095e7cafbbd304782` |
| `references/upstream/rule_reference.md` | `ast-grep/skills/ast-grep/references/rule_reference.md` | `9f6d2ba2f2dbde059f61f426c262abe943f548984496962c43c7cc6e44813ad6` |

The plugin Bats suite checks these hashes. To update: download the files at a
new commit, replace them, and record the new commit and hashes here.

## Local changes in `SKILL.md`

- Routing to the other search lanes (`rtk rg`, tgrep, ripwire, ck, fff,
  Serena) and evidence labels for matches and zero matches.
- The four tools of the ast-grep MCP server with their CLI equivalents.
- Repository config: run from the root so `sgconfig.yml` and its Bash
  `languageGlobs` apply.
- Valhalla Java (`value class`, `value record`) with the Valhalla grammar.
- Safe rewrites: preview, approval, then `--update-all`; never `--interactive`.
- Quoted heredocs for inline rules; `--json=stream` with `jq`.
- Rule authoring and setup moved to the `ast-grep-rules` and
  `ast-grep-setup` skills.
