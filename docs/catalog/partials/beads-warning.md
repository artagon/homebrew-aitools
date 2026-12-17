> [!WARNING]
> **Back up each Beads store before upgrading to 1.4.0.** With the old `bd`,
> use `bd backup init <path>` outside `.beads/` and then `bd backup sync`,
> or copy `.beads/` while all writers are stopped. Back up shared Dolt databases
> on the server. To stay on an older installed version until clients are ready,
> run `brew pin artagon/aitools/bd`. Unpin it when ready to upgrade.
>
> Homebrew leaves stores unchanged. By default, `bd` 1.4.0 refuses reads,
> writes and backups on older stores until an operator runs `bd migrate schema`.
> This change is one-way. Coordinate all clients and migrate each database once.
> For a Dolt remote, only one designated clone migrates and runs `bd dolt push`.
> Other clones run `bd dolt pull` with the old client before upgrading.
> Follow the [full upgrade sequence](https://github.com/gastownhall/beads/releases/tag/v1.4.0)
> for migration flags, Dolt prerequisites and Gas City.
