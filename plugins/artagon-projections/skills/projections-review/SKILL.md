---
name: projections-review
description: Use GitHub Next Projections to compare repository maps, dependency graphs, schemas, or public APIs across Git revisions. Do not use for ordinary symbol navigation or line-by-line review.
---

# Projections review

<!-- skill-marker: artagon-projections/projections-review/v1 -->

Use a repository-defined projection to explain how a codebase structure changes
between Git revisions. Ask which structure and revisions matter when the task
does not identify them.

## Start here

1. Check `projections --version`. If unavailable, offer
   `brew install artagon/aitools/projections`. Install only on request.
2. Run `projections -C "$repo" list` to find projection IDs. Run
   `projections -C "$repo" doctor` to identify missing toolchains without running
   extractors. Read the matching definition in `.github/projections/` or
   `.projections/` before executing an extraction.
3. Inspect a revision or compare the requested revisions. Use a
   merge-base comparison for branch review and a direct comparison for two
   exact snapshots.

   ```sh
   projections -C "$repo" show "$revision" -p "$projection" --no-cache
   projections -C "$repo" compare "$base...$head" -p "$projection" --no-cache
   projections -C "$repo" compare "$base..$head" -p "$projection" --no-cache
   ```

## Keep execution scoped

- Start without `--trust`, `--ci`, or model generation. Inspect definitions
  for toolchains and generation stages. Ask before using paid providers.
- A projection that requires `--trust` may execute repository code. Review
  the extractor and prerequisites, obtain explicit authorization, and use
  an isolated checkout before running trusted project code. For an untrusted
  PR, use supported static extractors or review the Git diff.
- If no projection matches and the user asks to add one, list built-ins with
  `projections extractor list`. Use
  `projections -C "$repo" init repo-map --extractor repository-map --no-skill`
  for a repository map. Run `projections -C "$repo" check -p repo-map` on the
  result. `init` writes project files.
- Use `projections -C "$repo" view show -p "$projection"` only when the user
  wants the local viewer. Keep its loopback URL private.
- For explicit MCP setup, configure a project-scoped stdio server with command
  `projections` and args `["-C", "/absolute/repo", "mcp", "--no-cache"]`.
  Leave out `--trust`. Prefer the CLI when MCP is unavailable.

## Report

Give the projection ID, compared revisions, changed entities and relationships,
and relevant paths verified in Git. State when an extractor was blocked or the
requested structure was outside the projection.

[Setup](https://github.com/githubnext/projections/blob/v0.4.0/SETUP.md) ·
[MCP tool reference](https://github.com/githubnext/projections/blob/v0.4.0/docs/runner/agent-tools.md)
