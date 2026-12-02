---
name: beacon-lens-create
description: "Create, revise, debug, or validate a Beacon lens: a self-contained single-file HTML view that renders one local agent trace (per-file diffs, cost breakdown, risky-command timeline, tool map) inside a sandboxed tab of the local Beacon dashboard via window.beacon.getTrace(). Use when the user asks to 'make a lens', 'build a view of my traces', or 'visualize this session', or when a lens fails linting or rendering."
license: MIT
compatibility: "Requires artagon/aitools/agent-beacon (`beacon`) on PATH with local endpoint capture. Reads only local traces and makes zero network calls."
metadata:
  owner: artagon
  version: "0.1.0"
  verified: "2026-12-02"
---

# Beacon Dashboard Lens Create (`beacon-lens-create`)

Skill marker: `artagon-agent-beacon/beacon-lens-create/v1`.

A **lens** is one self-contained HTML file that renders a single local Beacon trace (prompts, messages, tool calls, commands, file edits, approvals, token usage, and threat-rule findings). The local dashboard (`beacon endpoint dashboard`, bound to `127.0.0.1:8765`) displays lenses as tabs beside **Full session** inside a locked-down iframe. Lenses live strictly on this machine and never touch the network.

## Step 1: Verify Local Beacon CLI

```bash
beacon version
```

If `beacon` is missing, point the user to `brew install artagon/aitools/agent-beacon` (see `beacon-setup`) and stop. Do not install it yourself.

## Step 2: Clarify What the Lens Shows

Start from the user's goal. If a metric definition is ambiguous (what counts as a "turn", "failure", "risky" command, or cost total), ask one focused question before coding. Label any derived or estimated numbers clearly.

## Step 3: Inspect the Spec & Real Local Trace Data

```bash
beacon lenses spec              # format, data schema, sandbox rules, CSS tokens
beacon lenses spec --example    # complete working starter lens
beacon lenses list              # built-in and installed lens ids already in use
beacon lenses data              # exact LensDataV1 payload returned by getTrace() for latest session
beacon lenses data --session <session-id>
```

Read the full spec before coding, then inspect real trace data (`beacon lenses data`) to see which event types, `file.diff`, `command.output`, `usage`, and `findings` fields appear — and design clean empty states when they are absent. Do not paste large amounts of sensitive local trace content back into chat.

## Step 4: Write One Self-Contained HTML File

No bundler, build step, or `package.json`. Write the `.lens.html` file in the user's project or a scratch directory — never write directly into `~/.beacon/endpoint/lenses`.

### Sandbox & Manifest Hard Limits

- **Single file, <= 16 MiB**, with every script, stylesheet, image, and font inline (`data:` URIs only). Prefer minimal vanilla JS over bundled libraries.
- **Exact manifest tag:** one `<script type="application/beacon-lens+json">` element containing `id`, `title`, `version`, and `"api": "beacon.lens.v1"` (optional `description`, `icon`, `author`; unknown keys fail validation). `id` uses lowercase letters, digits, and hyphens, and must not collide with built-in lens IDs.
- **Zero network / external URLs:** CSP blocks `fetch`, XHR, WebSockets, `EventSource`, `sendBeacon`, remote scripts/styles/fonts/images, `@import`, workers, nested frames, `eval`, and `new Function`. Also forbidden: WebRTC, `<iframe>`/`srcdoc`, `<link>` resource hints (`preconnect`), speculation rules, and `document.write`.
- **Opaque sandbox:** `sandbox="allow-scripts"` with no cookies, `localStorage`, `sessionStorage`, IndexedDB, parent DOM access, popups, forms, or frame navigation. Keep transient UI state in memory.

### Data Contract (`window.beacon.getTrace()`)

```js
const data = await window.beacon.getTrace();
```

`getTrace()` resolves once with `LensDataV1` and rejects after 10 seconds if no trace arrives (render an explicit error state instead of a blank tab). Key fields:
- `trace.summary`: title, `started_at`/`ended_at`, `event_count`, `harness.name`, `session`, `repository`, `model`, `token_usage`.
- `trace.events[]`: `id`, `number`, `timestamp`, `type`, `action`, plus optional `title`, `summary`, `fidelity`, `content`, `tool`, `command`, `file`, `mcp`, `approval`, `policy`, `error`, `model`, `usage`, `tool_call_id`.
- `findings`: threat-rule matches referencing `event_ids` (`undefined` = not scanned; empty `findings.items` = scanned with zero matches).
- `token_usage`, `token_coverage`, `truncated`.

Common pitfalls to avoid:
- **Retained text is an object**, not a string: `{text?, included, retention, redacted?, truncated?, hash?, bytes?}`. When `included` is `false`, render `hash`/`bytes` and explain why.
- **Do not sum per-event `usage`** for totals (runtimes may emit cumulative or dual-channel counters); use deduplicated `token_usage.totals` and never invent cost estimates inside a lens.
- **Pair calls with results via `tool_call_id`**, and order by `number` or `timestamp`.
- **Report `truncated` and `fidelity: "inferred"` honestly** so partial totals are never misrepresented.

### Safe DOM & Dashboard Styling Rules

- Only `api_version`, `trace.schema_version`, `trace.id`, `trace.summary.id`, `trace.events`, per-event `id`/`number`/`timestamp`/`type`/`action`, and `truncated` are guaranteed; guard all other fields against missing values.
- **Treat all trace strings as untrusted:** build DOM strictly with `textContent` / `document.createTextNode` — never `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, or untrusted URLs.
- Render mutually exclusive loading, content, error, and empty states (include `[hidden] { display: none !important; }` if using `hidden`). Paginate or collapse large event lists.
- Match dashboard layout and theme tokens with fallbacks: no outer `<h1>`, no outer page chrome or `100vh`/inner scroll container (`body { margin: 0 }`, transparent background, full width), and use `--beacon-text`, `--beacon-muted`, `--beacon-line`, `--beacon-panel-soft`, `--beacon-accent`, `--beacon-accent-soft`, `--beacon-danger`, `--beacon-warn`, `--beacon-ok`, `--beacon-font-sans`, `--beacon-font-mono`.

## Step 5: Lint Until Clean

```bash
beacon lenses lint --strict path/to/my-lens.lens.html
```

Resolve every error and warning before previewing.

## Step 6: Preview Against Real Local Sessions

```bash
beacon lenses preview path/to/my-lens.lens.html --session <session-id>
```

`preview` serves on loopback (`127.0.0.1:8766`) and reloads the file on each refresh without installing it (`--open` launches a browser). Test both rich sessions and sparse sessions (missing diffs, usage, or findings).

## Step 7: Install Only After User Preview & Approval

```bash
beacon lenses add path/to/my-lens.lens.html
```

Because a lens receives full local trace content, never pass `--yes` unless the user has previewed the lens and explicitly instructed you to install it. Bump `version` in the manifest to upgrade an installed lens (`--force` only on explicit request); remove with `beacon lenses remove <id>`.

## Boundaries

- Never weaken sandbox rules or embed external URLs.
- Never hardcode trace content inside a lens file.
- Never install an unpreviewed lens or collide with built-in lens IDs.
