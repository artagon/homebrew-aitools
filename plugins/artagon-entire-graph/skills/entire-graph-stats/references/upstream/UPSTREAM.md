# Pinned Entire Graph resources

Source: https://github.com/entireio/entire-graph/tree/dfe93b981a4ef82f6cc16489f5259c3c05652a39 (v0.6.0).

The pinned upstream `skills/stats/SKILL.md` snapshot and `LICENSE` under `skills/entire-graph-stats/references/upstream/` are byte-exact copies from `entireio/entire-graph` tag `v0.6.0` (`dfe93b981a4ef82f6cc16489f5259c3c05652a39`). `upstream-manifest.json` (mirrored portably alongside `UPSTREAM.md` under `skills/entire-graph-stats/references/upstream/`) records each SHA-256 digest and tagged Git blob SHA-1. Snapshot entrypoints are named `UPSTREAM-SKILL.md` locally to prevent duplicate skill discovery while preserving exact upstream bytes and standalone MIT attribution. This is resource provenance, not attestation of an installed executable (`built_from=unknown`). No binaries, hooks, or live configuration mutations are bundled.

The Artagon entrypoints (`entire-graph-search`, `entire-graph-diff`, `entire-graph-setup`, `entire-graph-stats`), companion references, `artagon/skill-evals/v2` suites, and package tests are original adaptations licensed under MIT. They support both standalone `entire-graph` (`brew install artagon/aitools/entire-graph`) and `entire graph` (`entire-cli >= 0.10.0` plugin), defer to repository search-lane guidance (`TOOLS.md` / `AGENTS.md`), enforce explicit evidence labels (`SUPPORTED`, `PARTIAL`, `UNAVAILABLE`), qualify `v0.6.0` modeled token-balance claims against legacy `1:1` fields, and isolate mutating commands (`setup`, `index --report`, `verify`) behind explicit operator authorization.

Full resource inventory:

- `skills/entire-graph-stats/references/upstream/UPSTREAM-SKILL.md` <- `skills/stats/SKILL.md`; SHA256 `400c271114b702c5dc91f09b0cdf576d2a2ce43a47ae016ee8624a1b7806172d` (`git_blob` `a253d4ea588a69ee85ec42618573fed36a295b74`)
- `skills/entire-graph-stats/references/upstream/LICENSE` <- `LICENSE`; SHA256 `7e763e0342febb10b46d5ea3d513c7d07a59dc09be3c508d01de899b6086fe25` (`git_blob` `8be2a5cabcfe3661cdf9f84a4d239b865fd776d4`)
