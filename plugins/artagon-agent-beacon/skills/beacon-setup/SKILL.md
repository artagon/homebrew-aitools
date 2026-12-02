---
name: beacon-setup
description: "Installs, verifies, and configures local-only artagon/aitools/agent-beacon (`beacon`, `beacon-hooks`, `beacon-otelcol`), loopback stdio MCP (`beacon mcp serve`), and offline threat-detection rules. Use when checking Beacon readiness, running read-only endpoint diagnostics, previewing opt-in `beacon endpoint install`, registering local `beacon` MCP, or installing the bundled offline threat-rule pack. Do not use for Beacon Cloud forwarding (`beacon endpoint connect`), `beacon.sh` sign-in, or trace sharing."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`, `beacon-hooks`, `beacon-otelcol`) on PATH; read-only diagnostics make zero network calls and zero file writes, while endpoint activation and MCP registration require explicit user approval."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Agent Beacon Local Setup & Hardening (`beacon-setup`)

Skill marker: `artagon-agent-beacon/beacon-setup/v1`.

Verify, diagnose, and explicitly configure `artagon/aitools/agent-beacon` for local-first cross-harness telemetry capture, reviewed project memory, sandboxed dashboard lenses, and stdio MCP access with zero unsolicited telemetry or cloud forwarding.

## 1. Install, Upgrade & Tap Hardening Contract

Install or upgrade exclusively via Homebrew (never run `beacon endpoint update` or `beacon endpoint update enable` — blocked with `exit 2` in this tap):

```bash
brew install artagon/aitools/agent-beacon
brew upgrade artagon/aitools/agent-beacon
```

`artagon/aitools/agent-beacon` compiles three pure-Go static binaries (`beacon`, `beacon-hooks`, `beacon-otelcol`) with compile-time tap hardening:

| Control | Tap Default | Behavior & Explicit Override |
| --- | --- | --- |
| PostHog CLI telemetry | Off (`BEACON_TELEMETRY=0`) | Zero calls to `beacon.sh/ingest`, zero stderr notice, and zero `~/.beacon/profile.json` writes on read-only commands (`BEACON_TELEMETRY=1` opt-in; `DO_NOT_TRACK` always disables) |
| Startup update checks & self-updater | Disabled (`PublicReleases=false`) | Zero GitHub release checks or `beacon version refresh`; `beacon endpoint update`, `update --apply`, `update enable`, and `update install-daemon` exit `2` |
| Interactive onboarding & Beacon Cloud | Off (`BEACON_ONBOARDING=0`, `BEACON_MANAGED_INGEST=0`) | `beacon endpoint install` stays local-only with zero `beacon.sh` OAuth, zero `auth.asymptotelabs.ai` email capture, and zero automatic skill/Cloud-MCP dotfile writes |
| Beacon Intel lookups | Off (`BEACON_INTEL=0`) | `beacon intel` and local MCP `intel_*` tools make zero calls to `intel.beacon.sh` unless explicitly enabled with `BEACON_INTEL=1` |
| Local network listeners | Loopback only (`127.0.0.1`) | OTLP gRPC `127.0.0.1:4317`, OTLP HTTP `127.0.0.1:4318`, collector health `127.0.0.1:13133`, dashboard `127.0.0.1:8765` (per-launch token), lens preview `127.0.0.1:8766`, MCP HTTP `127.0.0.1:8766` (default `--transport stdio`) |
| External log forwarder (`vector`) | Omitted | Not required for local JSONL, traces, dashboard, memory, lenses, handoff, scan/rules, or stdio MCP; if forwarding to your own SIEM/object store later, install Vector separately or set `BEACON_VECTOR_BIN` |

If `beacon` is missing from `PATH`, report `agent-beacon: UNAVAILABLE`, show the `brew install artagon/aitools/agent-beacon` command above, and stop. Do not install binaries automatically.

## 2. Read-Only Diagnostics First (Zero Mutations)

Always verify binary health and endpoint status before proposing any configuration write:

```bash
beacon version
beacon-hooks version
beacon-otelcol components
beacon endpoint discover
beacon endpoint status
beacon endpoint doctor
beacon mcp doctor
beacon rules list
```

Additional offline read-only commands:
- `beacon pricing show <model> --json` — inspect embedded list-price catalog and local overrides (`~/.beacon/endpoint/pricing/overrides.json`)
- `beacon token-usage --json` — aggregate local token attribution from `~/.beacon/endpoint/logs/runtime.jsonl`
- `beacon traces` / `beacon endpoint dashboard` — browse local session traces in the terminal or at `http://127.0.0.1:8765/?token=<secret>`

## 3. Opt-In Local Endpoint Capture (`beacon endpoint install`)

Installing `artagon/aitools/agent-beacon` never modifies `~/.beacon/`, `~/.claude*`, `~/.codex*`, `~/.gemini*`, or `~/.agents*`. Always preview first with `--dry-run`, show the planned file writes to the user, and wait for explicit approval before activating capture:

```bash
# Preview exact local config, collector, and harness hook writes (no changes):
beacon endpoint install --dry-run

# Activate local-only capture after explicit user confirmation:
beacon endpoint install

# Or restrict activation to specific harnesses:
beacon endpoint install --harness claude,codex
```

To inspect or undo endpoint registration later: `beacon endpoint config show`, `beacon endpoint repair`, `beacon endpoint uninstall`.

## 4. Opt-In Local Stdio MCP Registration (`beacon mcp serve`)

The local `beacon` MCP server exposes read-only activity and approved-memory tools (`search_activity`, `summarize_activity`, `get_activity_event`, `list_activity_filters`, `search_memory`, `get_memory`, `get_memory_context`) over stdio JSON-RPC without network egress (`intel_*` tools remain disabled unless `BEACON_INTEL=1`). Show the command and obtain user approval before editing harness config:

```bash
BEACON_BIN="$(brew --prefix artagon/aitools/agent-beacon)/bin/beacon"

# Claude Code:
claude mcp add beacon -s user -- "${BEACON_BIN}" mcp serve --transport stdio

# OpenAI Codex:
codex mcp add beacon -- "${BEACON_BIN}" mcp serve --transport stdio
```

Do not run `beacon mcp connect` (that registers remote Beacon Cloud MCP).

## 5. Offline Threat-Detection Rule Pack (`pkgshare/rules`)

The formula passively stages the full upstream threat-rule corpus offline at `$(brew --prefix artagon/aitools/agent-beacon)/share/agent-beacon/rules`. Load it into `~/.beacon/endpoint/rules` without network access (`beacon rules pull` is unnecessary) after user approval:

```bash
BEACON_RULES="$(brew --prefix artagon/aitools/agent-beacon)/share/agent-beacon/rules"

# Preview built-in baseline vs store rules first:
beacon rules list

# Opt-in install of staged offline rule pack, then scan local telemetry:
beacon rules add "${BEACON_RULES}"
beacon scan --min-severity medium
```

## Harmless Invocation

Example: `beacon-setup check installed Beacon binaries, hardening defaults, and local endpoint status without modifying any files`.

Run `beacon version`, `beacon-hooks version`, `beacon endpoint onboarding --json`, `beacon endpoint status`, and `beacon mcp doctor`, confirming zero writes and reporting `mutations=none`.

## Output Contract

Return the installed `beacon` and `beacon-hooks` versions, collector component readiness, active hardening defaults, exact read-only or user-approved commands run, `mutations=<none|paths>`, and skill marker `artagon-agent-beacon/beacon-setup/v1`.
