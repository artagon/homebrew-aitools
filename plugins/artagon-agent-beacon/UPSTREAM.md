# Pinned Agent Beacon Resources

Source: [Asymptote-Labs/agent-beacon](https://github.com/Asymptote-Labs/agent-beacon/tree/bb827b99d0ef6089db2e9d6b5c959ed426cc6dd8) (`v1.3.68`, `MIT`).

The local-first skills in `plugins/artagon-agent-beacon/skills/` adapt five MIT-licensed skills (`beacon-memory-recall`, `beacon-memory-distill` + `references/lesson-quality.md`, `beacon-memory-promote`, `beacon-lens-create`, `beacon-session-handoff`) from `Asymptote-Labs/agent-beacon` tag `v1.3.68` and add an original `beacon-setup` skill for `artagon/aitools/agent-beacon`.

## Tap Adaptations

- **Omitted cloud-upload skill:** `agent-skills/skills/beacon-trace-share/SKILL.md` is omitted because it uploads agent conversations to `beacon.sh`.
- **Removed Beacon Cloud and sign-in flows:** Stripped `beacon-managed` Cloud MCP tool branches, `beacon mcp connect`, `beacon.sh` sign-in guidance, and unqualified `brew install beacon` / `brew upgrade beacon` commands; all installation and upgrade guidance uses `artagon/aitools/agent-beacon`.
- **Local-first distillation:** Prioritized zero-network local candidate authoring (`beacon memory candidates create` -> user review -> `approve|reject|supersede`) ahead of optional opt-in external evaluators (`TYPESAFE_API_KEY` / `SUBQ_API_KEY`).
- **Added `beacon-setup`:** Documents `artagon/aitools/agent-beacon` compile-time hardening defaults (`BEACON_TELEMETRY=0`, `BEACON_ONBOARDING=0`, `BEACON_MANAGED_INGEST=0`, `BEACON_INTEL=0`, `beacon endpoint update` blocked `exit 2`), loopback ports (`127.0.0.1:4317/4318/13133/8765/8766`), local stdio `beacon mcp serve`, and offline threat-rule staging (`$(brew --prefix artagon/aitools/agent-beacon)/share/agent-beacon/rules`).
- **Passive packaging:** No hooks, no `.mcp.json`, no binaries, and no live agent-config mutations are bundled.

## Upstream Source Inventory (`v1.3.68`)

- `LICENSE` — SHA-256 `083b5d7f980521a76359c5bf9892ae051e3b6c31838a86e197e20f7879100457` (`git_blob` `7ab28593d69dc5c0d20f994a1d8502effa7c2918`)
- `agent-skills/skills/beacon-memory-recall/SKILL.md` — SHA-256 `43a26b7f33c2e8d5eb23a4d74c4c2da0456732344b883d5f8e26f553a6a98a14` (`git_blob` `b41aa6e108986018dc245b157625b5b1ef35db1d`)
- `agent-skills/skills/beacon-memory-distill/SKILL.md` — SHA-256 `16f2233610ee8713945902b055e4e1b4f11a47d6db56d316daa117631fce3509` (`git_blob` `957e8bb4f72ab2e4a2873aa2cc53b2caee5ef255`)
- `agent-skills/skills/beacon-memory-distill/references/lesson-quality.md` — SHA-256 `7afca1c2eb04a8acdf4f38c31be87d56ea52f23fe433a4da6d8f5592629dcbdd` (`git_blob` `a49af13e26c35273c7fdb32046bfa3bdfce54b42`)
- `agent-skills/skills/beacon-memory-promote/SKILL.md` — SHA-256 `e2e7ff2ce78f993715c1d51eb9533a26c3ca646c4e15313eefb76c414cc182c3` (`git_blob` `1e6aea55c5f5a225c77bd7ebd72fcd4a607ee110`)
- `agent-skills/skills/beacon-lens-create/SKILL.md` — SHA-256 `59a7125dff5ed25b9b53ac867b64987947c587d541b56985c2f0719f8f64dd03` (`git_blob` `ba4bfbbbd70ca80fa6851e7494481121dea602f6`)
- `agent-skills/skills/beacon-session-handoff/SKILL.md` — SHA-256 `e75560137bb1cf1c7af66b36888b8ca180f041bd867bf4318df43436c4895900` (`git_blob` `e4a56f10cebddaf58ae7ac33d8a15e733db8ec4a`)
