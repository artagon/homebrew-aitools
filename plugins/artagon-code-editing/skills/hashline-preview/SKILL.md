---
name: hashline-preview
description: "Previews Hashline patches with fresh line hashes. Use for a patch dry run or a stale anchor check in the CLI or MCP. Do not use for TrueLine references or applying changes."
license: MIT
compatibility: "Requires hashline 0.10.0 or an approved hashline mcp stdio connection."
metadata:
  owner: artagon
  version: "0.1.0"
---

# Check a Hashline patch

Skill marker: `artagon-code-editing/hashline-preview/v1`.

Use `brew install artagon/aitools/hashline` for the CLI and stdio server. This workflow previews a change. The formula also provides an editing skill under `share/hashline/skills/hashline`.

1. Run `hashline read note.txt`. Find the intended line and copy its entire `line:hash` anchor. Use `hashline guide` for the syntax of the installed version.
2. Set `anchor` to the returned value. Pass one patch per file. The plus sign marks the replacement text.

```sh
hashline patch note.txt "SWAP ${anchor}:
+Updated paragraph" --dry-run
```

3. For several lines, use `SWAP ${anchor}..M:` with the final line number in place of `M`. Only the starting line has a hash check. Compare every line of the diff with your fresh read.
4. Confirm that the diff covers only the intended text and that the file remains unchanged. On a mismatch, relocation or ambiguous match, stop. Read the file again and build a new preview. Never drop the hash to silence a mismatch.

With `hashline mcp`, use `read` and `patch` with `dry_run: true`. If the client lacks that option, use the CLI preview. Keep file paths inside the requested scope. MCP roots are advisory.

[Hashline patch guide](https://github.com/quangdang46/hashline/blob/v0.10.0/README.md)

## Harmless invocation

Try `hashline-preview Check a replacement of the second paragraph of note.txt.` Show the proposed diff without writing it.

## Output contract

Return the target path, anchor, preview and any mismatch or relocation. State whether the file stayed unchanged.
