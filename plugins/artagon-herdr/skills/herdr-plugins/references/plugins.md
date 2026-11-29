# Marketplace plugin reference

Guide marker: `artagon-herdr/plugins/v1`. Every manifest was read on
2026-10-11 at the commits below. Build scripts were read unless a note says
"script not read". The plugin source code itself was not reviewed. A plugin
changes after that date: read it again before an install.

## Contents

- Commands
- The plugin model
- Reviewed plugins
- Review checklist
- Corrections to common sources

## Commands

```bash
herdr plugin install OWNER/REPO[/SUBDIR] --ref <commit>   # add --yes to skip the preview
herdr plugin list
herdr plugin action list [--plugin ID]
herdr plugin action invoke ACTION_ID [--plugin ID]
herdr plugin log list --plugin ID
herdr plugin disable ID
herdr plugin uninstall ID
herdr plugin link /absolute/path        # local development; per the Herdr docs, build steps do not run
herdr plugin config-dir ID
```

A successful install prints the preview and ends with
`Installed ID from OWNER/REPO.` and the config directory.

## The plugin model

A plugin is a directory with a `herdr-plugin.toml` manifest:

| Section | Runs | Notes |
| --- | --- | --- |
| `[[build]]` | Once, during a GitHub install | Runs as the user, before the plugin is registered |
| `[[startup]]` | When the server starts | Often a long-lived background process |
| `[[events]]` | On a Herdr event such as `pane.focused` or `worktree.created` | Runs on every such event |
| `[[actions]]` | When invoked from a key or the action menu | |
| `[[panes]]` | When the plugin opens a pane (split, tab, popup, overlay, zoomed) | |
| `[[link_handlers]]` | On ctrl-click of a matching link | |

Plugins are global for the user. They receive `HERDR_SOCKET_PATH`, so a
plugin can control every pane and agent in the session.

## Reviewed plugins

Risk words: **download** (a prebuilt binary, checksum verified), **installer**
(an unpinned remote installer, so the commit pin does not cover the binary),
**daemon** (a process that runs with the server), **hooks** (runs on Herdr
events), **edits config** (changes files outside the plugin directory).

| Plugin (install path) | Version | Needs Herdr | What it does | Install notes |
| --- | --- | --- | --- | --- |
| `persiyanov/herdr-reviewr` | 0.46.0 | 0.9.3 | Diff review pane; line comments go to the agent | download; hooks on worktree events |
| `cloudmanic/herdr-plus` | 0.1.24 | 0.7.0 | Workspace layouts from TOML; quick actions | builds with Go when present; hooks on worktree events |
| `kryptamine/herdr-auto-title` | 0.13.1 | 0.8.2 | Names tabs from branch and activity | builds with Go; daemon |
| `zenbu-labs/terminal-browser/herdr-plugin` | 0.1.1 | 0.8.2 | Chromium in a pane through Kitty graphics | installer (about 140 MB into `~/.local`) |
| `plannotator/herdr-annotate` | 0.9.0 | 0.8.0 | Annotate terminal text and agent answers | two downloads (second script not read) |
| `jhochenbaum/herdr-hunk-diff` | 0.4.0 | 0.8.0 | Hunk-based review; comments to the agent | Node build installs packages (build script not read); hooks |
| `edmundmiller/herdr-plugin-hunk` | 0.1.0 | 0.7.0 | Open Hunk diffs in a split or tab | no build; needs the `hunk` CLI |
| `smarzban/herdr-file-viewer` | 1.18.0 | 0.7.5 | Read-only tree, diff, and Markdown viewer | download; no hooks |
| `eliasstravik/herdr-projects` | 0.2.34 | 0.9.1 | Coordinator with worker threads | download or cargo build; daemon |
| `thanhdat77/herdr-navigator` | 0.3.6 | 0.7.3 | Fuzzy jump across workspaces and agents | cargo build |
| `hhdebb/herdr-radar` | 1.4.4 | 0.9.0 | Agents panel grouped by project | edits config (Herdr `config.toml` and the terminal config), installs a font; daemon; hooks |
| `alexarthurs/herdr-sidebar/plugins/herdr-sidebar` | 0.15.1 | 0.8.0 | File explorer and source control; can write | fetch-or-build script (script not read); hooks on every focus event |
| `ntindle/herdr-resurrect` | 0.2.0 | 0.7.0 | Snapshot and restore sessions | no build; hooks on pane and workspace events |
| `speardragon/herdr-plugin-manager` | 0.5.0 | 0.7.4 | Popup to list, install, and update plugins | no build |
| `zenbu-labs/terminal-code/herdr-plugin` | 0.1.1 | 0.8.2 | VS Code in a pane | installer (about 135 MB into `~/.local`) |
| `bonkey/herdr-link-browser` | 0.2.0 | 0.8.2 | Ctrl-click a URL to open terminal-browser | no build; takes every http link |
| `furkankly/zoetrope/herdr-plugin` | 0.1.0 | 0.8.2 | Flow graph of an agent session | build installs the `zoe` tool with Homebrew or cargo |
| `openclaw/crabbox/plugins/herdr` | 0.1.0 | 0.7.0 | Remote test boxes | build fails unless the `crabbox` CLI is on PATH |
| `AltanS/collie` | 1.20.0 | 0.7.0 | Phone web UI over Tailscale | Bun build; exposes live terminals; manifest describes a systemd service |
| `senna-lang/herdr-agent-usage` | 0.5.20 | 0.7.5 | Context and rate-limit meters | builds or downloads a binary (script not read); daemon; hooks on focus and status |

A small, low-risk start for agent work: reviewr, herdr-plus, herdr-auto-title,
and herdr-file-viewer. Add terminal-browser when agents must see a rendered
page. Plugins that edit other config files, expose terminals to the network,
or hook every focus event deserve a second look.

Reviewed commits:

```text
persiyanov/herdr-reviewr            859dd5b11a5280fe282de56b52378b20a54fa10a
cloudmanic/herdr-plus               f38df3570bea8f7ca71dc1ba11bce3b123d14402
kryptamine/herdr-auto-title         a5a2701d352dbab91ef3032a948e3aa7cb98f4e6
zenbu-labs/terminal-browser         2165ae76c9639e3996829ab0e6d54ddbd4f06ad8
plannotator/herdr-annotate          e3ca7e88ada0c77baf5714c006a5abe36798349c
jhochenbaum/herdr-hunk-diff         47146a058858b4a7a116992aaae643436d80e7ab
edmundmiller/herdr-plugin-hunk      11ba5dcca4358203ca68f160becf6870cf016c18
smarzban/herdr-file-viewer          3996b88d6c6ca5608872abedf05067a803a168ec
eliasstravik/herdr-projects         4e4548c3c43888e6be1c96906215998f07dc63f0
thanhdat77/herdr-navigator          313b753b1f98f802b7d861430a13cb95a86e8dd3
hhdebb/herdr-radar                  dd42772da4b8b9e18660d653d08149c7da1d2964
alexarthurs/herdr-sidebar           081ed133f3faa377438b51ce435fe8a87c439593
ntindle/herdr-resurrect             109a9376549e29646c77fdfb7ed8ba456a9d6617
speardragon/herdr-plugin-manager    e4fef2693728a36cbb389af033a389cad2257869
zenbu-labs/terminal-code            66441668de5fbe142d97ec395ee4f2bd115c5cab
bonkey/herdr-link-browser           3682677992bb775ce104df786e174ceb927058fd
furkankly/zoetrope                  b1f31dd26bd4e9e513885e39edb78d0850a5d1fe
openclaw/crabbox                    22ab5adebb5da5ab51468862b90c3fe07c4f4a4a
AltanS/collie                       6c0c856be9b611da11f92ac9f86f33db13537dd7
senna-lang/herdr-agent-usage        fc01eab38a12d6c435ac3cf31e4b449ac1234aa0
```

## Review checklist

1. Is the install path the full `OWNER/REPO[/SUBDIR]`?
2. Does `min_herdr_version` fit the installed Herdr?
3. What does each `[[build]]` command run? Read the script it names.
4. Does a download verify a checksum? Is the installer pinned?
5. What runs at `[[startup]]` and on `[[events]]`? How often?
6. Does anything write outside the plugin directory: Herdr `config.toml`,
   the terminal config, fonts, shell files, `~/.local/bin`, a service?
7. Does anything open a port or reach the network after the install?
8. Which tools must already be on PATH (Go, cargo, Node, Bun, a CLI)?

## Corrections to common sources

- `levi-qiao/herdr-agent-usage` does not exist on GitHub.
  `senna-lang/herdr-agent-usage` does.
- `herdr-reviewr` 0.46.0 needs Herdr 0.9.3. Older guides say 0.7.5.
- zoetrope and herdr-sidebar install from a subdirectory, as the table shows.
- Guides report that `herdr-browser` is deprecated in favor of
  terminal-browser. This was not checked here.
- A plugin key binding uses `type = "plugin_action"` and the qualified id.
  `prefix+b` is not free: it toggles the sidebar.
