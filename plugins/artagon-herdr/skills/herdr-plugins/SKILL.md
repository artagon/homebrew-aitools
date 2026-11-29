---
name: herdr-plugins
description: 'Use when selecting, reviewing, installing, pinning, updating, or troubleshooting Herdr marketplace plugins, including before herdr plugin install. Do not use for other tools'' plugins, writing plugins, Herdr config, or activating artagon-herdr.'
---

# Herdr plugins

Skill marker: `artagon-herdr/herdr-plugins/v1`.

Help the user pick Herdr plugins and install them without running code that
nobody read.

Read [the plugin reference](references/plugins.md) for the reviewed table.

## Why review comes first

The Herdr marketplace is an automatic index of public repositories with a
tag. Nothing is reviewed and nothing is sandboxed. A plugin's build step runs
with the user's own permissions during the install, and its commands run
later inside the Herdr server. The install preview is the only gate Herdr
offers, so the reading has to happen before the install.

## Procedure

1. Name the plugin by its full `OWNER/REPO[/SUBDIR]`. Several plugins share a
   short name. Some install from a subdirectory.
2. Read the manifest, `herdr-plugin.toml`, at the commit you will install.
   Note `min_herdr_version`, every `[[build]]` command, every `[[startup]]`
   command (a process that runs with the server), every `[[events]]` hook,
   and the actions.
3. Read each build script that the manifest names. Look for: a download with
   no checksum, a `curl | bash` installer, a package-manager install, writes
   outside the plugin directory, edits to the Herdr or terminal config, a
   system service, and anything that opens a network port.
4. Tell the user what the install will do in plain words, including what it
   changes outside the plugin directory. Say what the commit pin does not
   cover: `--ref` fixes the plugin's own files, not what a build step fetches
   during the install. Name each remote installer or download that the build
   runs, also when the user is in a hurry. Recommend against a plugin when a
   safer one does the same job.
5. Install pinned to the commit that was read:
   `herdr plugin install OWNER/REPO[/SUBDIR] --ref <commit>`.
   The user approves each install. Do not add `--yes` on the user's behalf
   to skip the preview unless the user asks for a non-interactive install of
   a plugin that was just reviewed.
6. Verify: `herdr plugin list` shows the plugin, its commit, and `enabled`.
   `herdr plugin action list` shows its actions.
   `herdr plugin log list --plugin ID` shows command output and errors.
7. Bind a key only when the user wants one. Use the config skill's procedure
   and the qualified action id.
8. There is no update command. An update is a new install at a newer commit,
   after the same review. Plugin settings in the plugin config directory
   survive it.

When a tool blocks the install as untrusted code, do not work around the
block. Give the user the exact pinned command to run.

## Harmless invocation

Example: `herdr-plugins review persiyanov/herdr-reviewr; do not install`.

Read the manifest and build scripts, report what an install would do, and
report `mutations=none`.

## Output contract

Return the full install path and the commit, the Herdr version it needs, what
the build step does, what runs at startup and on events, every change outside
the plugin directory, your recommendation, and after an install the
`plugin list` line that proves it.
