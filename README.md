# tern-unikraft

Tern lenses for the [`unikraft`](https://unikraft.com) CLI: list commands render as tables with state counts instead of raw text.

## Install

```sh
tern plugin install github.com/jesi-rgb/tern-unikraft
```

For development, link a checkout instead:

```sh
git clone https://github.com/jesi-rgb/tern-unikraft
tern plugin link tern-unikraft
tern plugin types tern-unikraft   # writes tern.d.luau for luau-lsp
```

## Lenses

| Command | Shows |
|---|---|
| `unikraft instance ls` | State counts, instance table, FQDN links |
| `unikraft volume ls` | State counts, volume table, usage meters |

Aliases (`instances`, `vm`, `vms`, `volumes`, `vol`, `vols`, `list`) and global flags before the noun are matched too. Output without a table (`-o json`, `--help`, errors) stays raw.
