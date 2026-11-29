# ck troubleshooting reference

Guide marker: `artagon-ck/troubleshoot-ref/v1`.

## Reads (all read-only)

| Read | Shows |
| --- | --- |
| `bash ../../ck-setup/scripts/ck-doctor.sh ROOT` | version, embedding probe, lanes, model cache file count, index status |
| `ck --status-json .` | `index_exists`, `total_chunks`, `embedded_chunks` |
| `lipo -archs "$(command -v ck)"` (macOS) | `x86_64` only means no embeddings |
| `echo "$CK_INDEX_DIR"` | a relocated index |
| `ldd --version` (Linux) | glibc version (ck 0.8.1 needs 2.39) |
| `(cd "$cache" && shasum -a 256 -c "$manifest")` | model cache unchanged |

## Zero-vector rankings

Upstream builds the Intel macOS binary without embedding features. Its
`--sem` and `--hybrid` do not fail: the embedder returns zero vectors, so the
ranking is arbitrary while the output looks normal. Set `CK_EMBEDDINGS=no` on
such a host and use `--lex` or `--regex`. A Rosetta Homebrew prefix on Apple
silicon can install the Intel binary; the probe reads the binary, not the
shell's architecture.

## Index freshness

A semantic or hybrid search refreshes changed files before it ranks. A
`--lex` or `--regex` search does not embed. After large edits, `ck --index .`
updates the index; `--clean` first only when the index is corrupt or the model
changed.

## Recovery rules

- Ask before `ck --clean`, deleting `.ck/`, or clearing the model cache.
- Re-seed the model cache only from a trusted network, then record new hashes.
- Verify with the read that showed the problem.
