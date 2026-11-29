# ck setup reference

Guide marker: `artagon-ck/setup-ref/v1`.

ck 0.8.1. Sources: the tap formula `artagon/aitools/ck` and the upstream agent
guide (Apache-2.0).

## Install

| Host | Result |
| --- | --- |
| macOS arm64 | full: regex, lex, sem, hybrid |
| macOS x86-64 | no embeddings: regex and lex only (sem and hybrid give zero vectors) |
| Linux arm64 / x86-64, glibc 2.39+ | full |
| Linux, glibc older than 2.39 | the binary does not start; build from source (`cargo install --locked ck-search --version 0.8.1`) |

`brew install artagon/aitools/ck`, then `ck --version` (`ck 0.8.1`).

## Index

| Item | Value |
| --- | --- |
| Build | `ck --index .` from the project root |
| Location | `.ck/` in the tree; `CK_INDEX_DIR` moves it to `$CK_INDEX_DIR/<basename>-<hash>` |
| Ignore | `.ckignore` (created on first index); `ck --print-default-ckignore` prints the default |
| Status | `ck --status-json .` |
| Rebuild | `ck --clean . && ck --index .` |
| Model | `bge-small` default; `mxbai-xsmall`, `nomic-v1.5`, `jina-code`; `ck --switch-model MODEL .` rebuilds |

Add `.ck/` to `.gitignore`; commit a reviewed `.ckignore`.

## Model cache and provenance

The cache is `${XDG_CACHE_HOME:-$HOME/.cache}/ck/models`. Upstream pins no
model revision or hash, so record your own after a download on a trusted
network. With `cache` set to the cache directory and `manifest` to one
absolute path outside it (for example
`${XDG_CONFIG_HOME:-$HOME/.config}/ck/models.sha256`):

```bash
(cd "$cache" && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort -k2) > "$manifest"
(cd "$cache" && shasum -a 256 -c "$manifest")
```

The second command verifies an unchanged cache (every line `OK`). A mismatch
means the cache changed: re-seed it before searching.

## MCP server

`ck --serve` speaks MCP over stdio. Run it with the project root as the
working directory. Each command below changes the CLI's configuration: show it
and get approval.

```bash
claude mcp add ck -s project -- ck --serve
codex mcp add ck -- ck --serve
```

Tools: `semantic_search`, `regex_search`, `hybrid_search`, `index_status`,
`reindex`, `health_check`. On a host without embeddings the server still
starts; its semantic tools return zero-vector rankings.

## Optional session warm-up

The packaged hook is off unless the session environment contains
`ARTAGON_CK_WARMUP=1`. It requires an existing index confirmed by read-only
`ck --status-json ROOT`, a nonempty model cache, and an embedding-capable
binary. CK resolves its exact root-specific `CK_INDEX_DIR` index; a matching
basename alone is insufficient. Relative index paths resolve from the physical
project root, as does worker execution. It does not initialize a missing index. The shared probe honors
`CK_EMBEDDINGS=yes|no`; otherwise Darwin Intel-only binaries report `no` and
other cases report `yes`, following the supported-build contract. The override
is an operator assertion rather than a model-quality test.

Claude and Codex use `SessionStart`; Agy uses its named `PreInvocation` group.
Codex must enable and trust plugin hooks. Current Codex uses `[features]
hooks = true`; the older `codex_hooks` key is a deprecated alias. No Grok hook
is provided. Source: [Codex plugin hooks](https://learn.chatgpt.com/docs/hooks#plugin-bundled-hooks).
The hook manifests are packaged definitions; native execution on these clients
still needs separate acceptance evidence.

**An opted-in warm-up can download the configured model.** CK has no offline
mode, and a nonempty cache does not establish that the repository's chosen
model is present. Verify the cache and authorize downloads before enabling.

The hook drains stdin for a bounded interval, produces no stdout and always
exits successfully. A detached worker uses a per-root lock and a 300-second
debounce under `${XDG_STATE_HOME:-$HOME/.local/state}/artagon-ck/<root-sha256>/`.
Lock and debounce state stay outside both the index and repository.

### Inspecting warm-up state and recovering a blocked guard

Run the read-only doctor for the physical project root. Its `warmup` object
reports `state_path`, lock presence, `lock_pid_state` (`live`, `dead`, `missing`,
`invalid`, or `absent`), `reap_present`, `blocked_recovery`, the last attempt and
remaining debounce seconds. It never reports the owner token or removes state.
An absent timestamp is reported as null. A `reap` guard can survive a crash and
block stale-lock recovery; the hook deliberately preserves ambiguous guards.
Automatic recovery from every crash is not promised.

For an operator-approved manual recovery:

1. Disable opted-in warm-up for the affected sessions. Confirm **all** hook
   parents, detached warm-up workers, and `ck --index` processes for this exact
   physical root have exited. A dead recorded PID alone is insufficient: an
   orphaned CK child may still run. Use the process viewer to identify the
   actual root and wait for completion. If any owner/process is live or unclear,
   stop; do not remove its lock and do not use a broad process-kill command.
2. Copy the exact `warmup.state_path` from the doctor into `state`. Verify it is
   the expected per-root directory beneath the configured XDG state location.
   Preserve the `last` debounce file. Remove only the hook's three known lock
   records, then empty directories, with no recursive deletion. Skip commands
   for an absent directory, run them individually, and stop on any error:

   ```bash
   rm -f -- "$state/lock/pid" "$state/lock/owner" "$state/lock/ready"
   rmdir -- "$state/lock"  # if present; unexpected contents must stop recovery
   rmdir -- "$state/reap"  # empty guard only; preserve unexplained contents
   ```

3. Run the doctor again to confirm the state. Re-enable warm-up only when the
   index/cache preconditions and download authorization still hold.

Do not use age alone to authorize removal. The state directory is not an index;
never remove `.ck/`, `CK_INDEX_DIR`, or model files during this recovery.
