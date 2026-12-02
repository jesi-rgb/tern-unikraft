# tern-unikraft

Tern lenses for the [`unikraft`](https://unikraft.com) CLI: `ls` output renders as tables with state counts, `get` output as cards with meters and links, instead of raw text.

## Install

```sh
tern plugin install github.com/jesi-rgb/tern-unikraft
tern plugin install github.com/jesi-rgb/tern-unikraft --force   # update
```

For development, link a checkout instead:

```sh
git clone https://github.com/jesi-rgb/tern-unikraft
tern plugin link tern-unikraft
tern plugin types tern-unikraft   # writes tern.d.luau for luau-lsp
```

## Lenses

Each resource has one lens covering `ls`/`list` and `get`/`inspect`/`show`. It reads whichever shape the CLI printed, so `ls -o kv` and `get -o table` work too.

| Resource | `ls` | `get` |
|---|---|---|
| `instance` | State counts, FQDN links | Card per instance: resources, service domains, ROMs, networks |
| `instance template`, `instance checkpoint` | State counts | Resources, timing, scale-to-zero |
| `instance history` | Lineage table | — |
| `volume`, `volume template` | State counts, usage meters | Usage meter, attachments |
| `service` | Ports as `443 → 8080 tls,http` | Domains, instances, port handlers |
| `cert` | State counts, expiry colored when near or past | Subject, issuer, expiry |
| `metro` | Endpoint links; `-f +status` online/ping | Quota meters (`used / limit`), limits, status |
| `image` | Refs and digests | Config, kernel layers |
| `profile` | Active profile badge | Metros, active badge |
| `builder` | Running/waiting builds | Default badge, images |

Every alias of each noun (`vm`, `vol`, `svc`, `crt`, `img`, …) and global flags before it are matched. A metro that fails is shown as an error card under the results. Output with neither shape (`-o json`, `--help`, a lone error) stays raw.

`unikraft quota` is not lensed: on a terminal it opens an interactive view, which Tern does not capture. `unikraft metro get` shows the same quotas.

In a narrow pane the CLI shortens headers and cells with `…` before the lens sees them; widen the pane for full values.
