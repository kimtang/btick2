# `plant/` — Ready-to-Run Plant Configurations

This directory holds declarative plant topologies managed by [pm2.q](../pm2.q), [action.q](../action.q), and [qlib/plant](../qlib/plant/plant.md).

## Included Plants

| Plant | Description | Base Port(s) |
|---|---|---|
| [base.json](base.json) | Reusable `admin` template (`bus`, `tick`, `replay`, `rdb`, `hdb` + `heartbeat`/`berror` schemas) | `32000` |
| [dev.json](dev.json) | Ultra-minimal 2-process starter plant (`bus` + `tick`, `trade` schema) for quick local tests | `33000` |
| [bus.json](bus.json) | Two-environment message bus (`ex1` + `ex2` bus servers & `pub`/`sub` clients) | `34000`, `35000` |
| [tick.json](tick.json) | Full tick plant (`"extends": "base"`, adds `gw`, `backfill`, multi-instance `hdb0`/`hdb1`, inline `trade` + external [quote.json](tick/schemas/admin/quote.json)) | `36000` |
| [cdb.json](cdb.json) | Full `RDB + CDB + HDB` plant (`"extends": "base"`, adds `gw`, `backfill`, multi-instance `hdb0`/`hdb1` & `cdb0`/`cdb1`, and rolling `arg.tick.trim` on `rdb` for `quote`) | `37000` |
| [ops.json](ops.json) | Ops control-plane plant (`"extends": "base"`, adds `gw`, `ctrl` co-loading `ctrl` + `watch`, `hk`, plus `ctrl_event`/`hk_event`/`disk_usage`/`watch_alert` telemetry schemas) | `38000` |

## Common CLI Commands (`src/pm2.q`)

Run from `btick2/src`:

```bash
# List available plants
q pm2.q
q pm2.q -repo btick2 list

# Validate topology, port uniqueness, libraries, and schemas
q pm2.q -repo btick2 -plant tick validate

# Inspect status, start, stop, restart, or print sbl entries
q pm2.q -repo btick2 -plant dev info all
q pm2.q -repo btick2 -plant dev start all
q pm2.q -repo btick2 -plant dev stop all
q pm2.q -repo btick2 -plant tick sbl all
```

## Creating a New Plant

```q
\l qlib.q
.import.require `plant
.plant.create[`btick2; `myplant; `extends`envs!(`base; enlist[`admin]!enlist 37000)]
```

Optional per-process override scripts live at `plant/<plant>/<env>/<proc>/*.q` (scaffold via `.plant.cFile`), and optional per-table schema JSON files live at `plant/<plant>/schemas/<env>/<table>.json`.
