---
name: trueline
description: "Previews TrueLine range replacements with hashes from trueline read. Use when checking stale text or a block edit across CLI and MCP. Do not use for AST matches or Hashline syntax."
license: MIT
compatibility: "Requires trueline-mcp 2.13.1, which provides the trueline CLI and the trueline-mcp stdio server."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Preview a TrueLine range edit

Skill marker: `artagon-code-editing/trueline/v1`.

Install with `brew install artagon/aitools/trueline-mcp`. [TrueLine](https://github.com/rjkaes/trueline-mcp) verifies the text behind a range before replacing it. Use the CLI when there is no approved MCP connection.

1. Read the smallest relevant section with `trueline read note.txt --ranges 10-20`. Inspect the returned lines, including any surrounding context.
2. Copy the complete `ref:` value and the exact start and end line labels for the intended span. A read can return more lines than the change needs. Set `ref` to the complete reference and `range` to the intended hash-line span.
3. For example, if the read returns `ref: vh1-gt3/rnfimb` and the intended lines are labeled `vh1` and `cw2`, use `ref=vh1-gt3/rnfimb` and `range=vh1-cw2`. Use the values from your own read.
4. Preview with the same path and reference.

```sh
trueline edit note.txt --ref "$ref" --range "$range" \
  --content 'Updated paragraph' --dry-run
```

For an existing `trueline-mcp` connection, pair `trueline_read` with `trueline_edit` and set `dry_run: true`. Use the same file and references. Do not substitute anchors from another tool.

If the ref is stale, read the file again and inspect concurrent changes. Rebuild the preview from the new references. Preserve an intervening edit. Only a request to apply the resulting diff warrants removing the dry-run flag.

## Harmless invocation

Try `trueline Preview a new paragraph for the range at lines 10 through 20 of note.txt.` Verify the target text remains unchanged.

## Output contract

Return the verified path, range, preview and stale-reference status. State which text, if any, changed on disk.
