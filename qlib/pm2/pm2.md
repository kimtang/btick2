# `pm2` — Plant Process Manager

`qlib/pm2` manages the lifecycle of `plant/<plant>.json` processes (`list`, `validate`, `info`, `start`, `stop`, `restart`, `sbl`, and live schema updates), delegating low-level OS spawning/listing/killing to `qlib/pm3` across Windows, Linux, and macOS.

## CLI Usage (`src/pm2.q`)

```bash
# Scaffold a brand-new self-contained repository (qlib/, blib/, plant/, local <repo>.json)
q pm2.q init -repo myproj
q pm2.q init -repo myproj -path C:/dev/myproj -basePort 37000 -register 1

# Run against a local repo config JSON directly (no btick2Home setup needed)
q pm2.q -json ./myproj/myproj.json validate
q pm2.q -json ./myproj/myproj.json info all
q pm2.q -json ./myproj/myproj.json start all
q pm2.q -json ./myproj/myproj.json stop all

# Connect inline via qcon in the current terminal (using qpm.bat / qpm.sh wrapper)
qpm -json ./myproj/myproj.json qcon dev.bus
qpm -repo btick2 -plant tick qcon admin.tick
qpm -repo btick2 -plant tick -uid default.btick2.tick.admin.bus qcon

# List available plants under <repo>/plant/ (defaults to -repo btick2)
q pm2.q
q pm2.q -repo btick2 list

# Validate a plant config (ports, libs, schemas)
q pm2.q -repo btick2 -plant tick validate

# Inspect, start, stop, restart, or export sbl
q pm2.q -repo btick2 -plant tick info all
q pm2.q -repo btick2 -plant tick start all
q pm2.q -repo btick2 -plant tick -env admin start bus
q pm2.q -repo btick2 -plant tick stop all
q pm2.q -repo btick2 -plant tick restart rdb
q pm2.q -repo btick2 -plant tick sbl all

# Keep interactive q) prompt open after command completes
q pm2.q -repo btick2 -plant tick -debug 1 info all
```

## Public API

| Function | Purpose |
|---|---|
| `.pm2.summary[]` | List public functions |
| `.pm2.addAlive[process]` | Annotate plant process table with live PID, `alive`, and start time via `.pm3.summary[]` |
| `.pm2.resolveTarget[process;env;target]` | Resolve a single process row by exact `uid`, `luid` (`env.proc`), or unique `proc` name |
| `.pm2.qconTarget[row]` | Format a resolved process row as `host:port` (or `host:port:user:passwd`) for `qcon` |
| `.pm2.startcmd[process]` | Generate OS-specific (`w`/`l`/`m`) start commands |
| `.pm2.killcmd[process]` | Generate OS-specific (`w`/`l`/`m`) kill commands |
| `.pm2.addSchemaToFile[arg;env;tname;schema]` | Persist a table schema into `plant/<plant>.json` |
| `.pm2.addSchemaToProc[arg;env;tname;schema]` | Persist schema and push `.tick.add.schema` to live `tick`/`rdb`/`replay` processes |
| `.pm2.removeSchemaFromFile[arg;env;tname]` | Remove a table schema from `plant/<plant>.json` |

## Behaviours

- `.pm2.action` → `.pm2.info` | `.pm2.start` (→ `.pm2.start.check` → `.pm2.start.done`) | `.pm2.stop` | `.pm2.restart` | `.pm2.sbl`
- `.import.init` → `.pm2.init` (builds `.pm2.parseArg1` using `.import.config.pm2.default`)
