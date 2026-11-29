# Remote access reference

Guide marker: `artagon-herdr/remote/v1`.

Evidence: the command names were read from the Herdr 0.9.3 CLI help. The
behavior below comes from the Herdr documentation, release notes, and issue
tracker as of 2026-10-11. No saved machine existed on the workstation where
this guide was written, so none of the remote behavior was tested there.

## Contents

- Three connection paths
- Commands
- SSH config rules
- What lives where
- Known issues
- Supervised server

## Three connection paths

| Path | Where the UI runs | Good for | Limits |
| --- | --- | --- | --- |
| `ssh HOST`, then `herdr` | On the server | Any SSH client, phones | No image paste bridge; copy depends on the outer terminal |
| `herdr --remote HOST [--session NAME]` | Local thin client | Local theme and keys; compressed stream | One session per window; TCP only |
| `herdr machine add HOST` (saved machine) | Local client, many machines | One window for local and remote; auto-reconnect; scripted control | One session per profile |

## Commands

```bash
herdr machine list [--json]
herdr machine status [LABEL_OR_ID] [--json]     # never asks for authentication
herdr machine add SSH_TARGET [--label LABEL] [--remote-session NAME]
herdr machine reconnect LABEL_OR_ID             # the user authenticates
herdr machine rename --label LABEL PROFILE_ID
herdr machine enable|disable|remove PROFILE_ID
herdr --remote SSH_TARGET [--session NAME] [--remote-keybindings local|server]
```

To control a saved machine from a script, the Herdr skill documents
`herdr --machine LABEL_OR_ID <command>`, for example
`herdr --machine gpu-box agent list`. Rules from that skill:

- The selector is a saved profile id or a unique label, not a hostname.
- Use the same prefix for discovery and every later command. Local ids and
  `--current` do not name remote panes.
- Do not combine `--machine` with `--session` or `--remote`.
- Forwarding never installs, starts, or restarts a remote server.
- A failed connection does not prove that a change was not applied. Inspect
  the remote state before a retry.

## SSH config rules

`[remote] manage_ssh_config = true` (the default) makes Herdr run SSH through
a private generated config that includes the user's own config first and adds
keepalive defaults. Nothing is written to `~/.ssh/config`.

```sshconfig
# The alias that Herdr uses: no forwards here.
Host workbox
  HostName workbox.example.net
  User dev
  IdentityFile ~/.ssh/id_ed25519_workbox
  IdentitiesOnly yes
  ForwardAgent yes              # only for a trusted host
  ServerAliveInterval 15
  ServerAliveCountMax 4

# A separate alias for tunnels.
Host workbox-tunnels
  HostName workbox.example.net
  User dev
  LocalForward 5173 localhost:5173
  ExitOnForwardFailure yes
```

- Keep `RemoteForward` and `LocalForward` out of the Herdr alias. Herdr opens
  a second connection and requests the forwards again; with
  `ExitOnForwardFailure yes` the machine add fails (Herdr issue 4350).
- Keep real host-key checking. `StrictHostKeyChecking no` with
  `UserKnownHostsFile /dev/null` breaks background reconnects.
- A forwarded SSH agent is reachable by every pane process. Use keys that
  ask for confirmation on a shared host.

## What lives where

| On the server | On the client |
| --- | --- |
| Panes, agents, worktrees, integrations, plugins | Theme, key bindings, sidebar, notifications |
| Agent logins and API keys | The terminal that draws images |
| `[terminal]`, `[session]`, `[server]`, `[advanced]` | `[theme]`, `[ui]`, `keys.*` |

- Log each agent in on the remote host. Herdr copies no credentials.
- Panes inherit the environment of the server at the time it started. After
  a key changes, restart the server or use an environment file.
- Install integrations on the remote host:
  `ssh HOST 'herdr integration install claude'`.

## Known issues

| Problem | Affected | Workaround |
| --- | --- | --- |
| `machine add` fails with `RemoteForward` plus `ExitOnForwardFailure` | 0.9.x | Move forwards to another alias |
| Reconnect fails when host keys are not stored | 0.9.x | Use a real known-hosts file |
| Selection copied to the remote clipboard on a macOS host | 0.9.3 | Use a Linux host or an OSC 52 path |
| Clipboard writes above about 196 KB are dropped | 0.9.x | Copy through a file |
| Clipboard read is not relayed under `--remote` | 0.9.x | Paste from a local register |
| Images do not pass through tmux | 0.9.3 | Do not nest Herdr in tmux |
| No Sixel support | all | Use a Kitty-protocol terminal |
| Live handoff under systemd kills the panes | 0.9.3 | Stop and start the unit |
| A server started over SSH cannot reach the macOS Keychain | macOS | Start it from a desktop login |

mosh and Eternal Terminal carry only the server-side UI path
(`mosh HOST -- herdr`); images and the paste bridge are lost.

## Supervised server

`herdr server` runs the headless server for a service manager. There is no
official unit file. The common user unit:

```ini
[Unit]
Description=Herdr server
After=network-online.target

[Service]
ExecStart=%h/.local/bin/herdr server
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
```

Use `Restart=on-failure` so that a deliberate `herdr server stop` stays
stopped. Enable lingering for the user so the unit runs without a login. Do
not use `--handoff` on a supervised server.
