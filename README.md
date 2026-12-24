# btick2

A modular, cross-platform (Windows / Linux / macOS) kdb+/q framework for behaviour-driven applications, plant orchestration, tick architecture, and automated testing.

## Architecture

`btick2` organizes all 35 modules across two roots resolved by a single unified `.import` loader (`.import.roots: \`qlib\`blib`):

- **`qlib/` (25 modules)** — General-purpose libraries usable in any q session (behaviour engine, behaviour-graph Mermaid visualizer `btviz`, module loader, test runner, IPC, process management, data/HDB utilities, lightweight pub/sub TP, R integration).
- **`blib/` (10 modules)** — `.action.init` plant-process behaviour plugins (`berror`, `bf`, `bus`, `ctrl`, `heartbeat`, `hk`, `randomSeed`, `setPort`, `tick`, `watch`) loaded dynamically by `action.q` inside managed plant processes.
- **`plant/`** — Ready-to-run declarative JSON plant topologies (`base.json`, `dev.json`, `bus.json`, `tick.json`, `cdb.json`, `ops.json`) with `"extends"` template inheritance, optional external `schemas/<env>/*.json`, and multi-instance scaling (`"instance": N`).
- **`systest/`** — Portable multi-process system-test repository ([systest/README.md](systest/README.md)) spawning live plant topologies via `pm2`/`action.q` (`test_bus`, `test_tick`, `test_monitor`, `test_part`, `test_dyn`, `test_evolve`, `test_cdb`, `test_ops`).

## Quick Start

### 1. Environment

```bash
# Linux / macOS
export btick2=/path/to/btick2/src

# Windows (cmd)
set btick2=C:\path\to\btick2\src
```

### 2. Interactive q Session

```q
\l qlib.q

.import.summary `btick2          / list all 30 modules across qlib/ and blib/
.doc.summary `btick2             / inspect inline d) documentation
.import.require `datetime`util   / idempotent module load
```

### 3. On-the-Fly Pub/Sub Tickerplant (`qlib/tp`)

Spawn a lightweight, zero-config pub/sub tickerplant for quick feature testing:

```q
\l qlib.q
.import.require `tp

tp:.tp.spawn `port`schemas!(41000; enlist[`trade]!enlist ([]time:`timestamp$();sym:`symbol$();price:`float$();size:`long$()))
/ connect, subscribe via .u.sub, publish via upd, then:
.tp.stop tp
```

See [qlib/tp/tp.md](qlib/tp/tp.md) for full details.

### 4. Plant Orchestration (`pm2.q` / `qpm`)

Use `qpm.bat` (Windows) or `qpm.sh` (Linux/macOS) — or `q pm2.q` directly:

```bash
# List available plants & usage examples
qpm

# Validate, inspect, start, stop, or connect inline via qcon
qpm -repo btick2 -plant tick validate
qpm -repo btick2 -plant tick info all
qpm -repo btick2 -plant dev start all
qpm -repo btick2 -plant dev qcon dev.bus
qpm -repo btick2 -plant dev stop all

# Scaffold a new self-contained project repo (qlib/, blib/, plant/, local <repo>.json)
qpm init -repo myproj -basePort 37000
qpm -json ./myproj/myproj.json validate
qpm -json ./myproj/myproj.json info all
```

See [plant/README.md](plant/README.md), [qlib/plant/plant.md](qlib/plant/plant.md), and [qlib/pm2/pm2.md](qlib/pm2/pm2.md).

## Testing & Coverage (`qtx`)

Use the cross-platform runner scripts (automatically isolate `btick2Home` to a temp directory and check for leaked `q` processes):

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Workers 4
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Mode coverage
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Mode systest
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Mode full -Isolate
```

```bash
# Linux / macOS (Bash)
./scripts/test.sh
./scripts/test.sh --workers 4
./scripts/test.sh --mode coverage --root blib
./scripts/test.sh --mode systest
./scripts/test.sh --mode full --isolate
```

Or invoke `qtx.q` directly:

```bash
q qlib/qtx/bootstrap.q                            # qtx framework self-tests (65 checks)
q qtx.q -repo btick2 test all                     # all 30 modules (qlib + blib)
q qtx.q -repo btick2 -root blib coverage all      # blib coverage report
q qtx.q -repo btick2 -lib bt,import test          # targeted module tests
```

See [qlib/qtx/qtx.md](qlib/qtx/qtx.md).

## Module Index (35 Modules)

### `qlib/` — General-Purpose Libraries (25)

| Tier | Module | Documentation | Purpose |
|---|---|---|---|
| **Core** | `self` | [self.md](qlib/self/self.md) | Cross-platform OS/path/env bootstrap |
| **Core** | `bt` | [bt.md](qlib/bt/bt.md) | Behaviour-tag execution engine, timers, tracing, `.bt.print` |
| **Core** | `btviz` | [btviz.md](qlib/btviz/btviz.md) | Behaviour-graph extractor & Mermaid visualizer (`.bt.behaviours`, isolated per-plugin & plant choreography, `.bt.history` overlay) |
| **Core** | `doc` | [doc.md](qlib/doc/doc.md) | Inline `d)` documentation parser across `qlib` & `blib` |
| **Core** | `import` | [import.md](qlib/import/import.md) | Multi-root module loader & JSON config resolver |
| **Test** | `qtx` | [qtx.md](qlib/qtx/qtx.md) | Unit/integration test runner, worker pool, hybrid coverage |
| **Utilities** | `os` | [os.md](qlib/os/os.md) | Cross-platform filesystem tree, ignore rules, safe delete |
| **Utilities** | `util` | [util.md](qlib/util/util.md) | CLI arg parser, deep merge, dict/table helpers, RNG seed |
| **Utilities** | `qlang` | [qlang.md](qlib/qlang/qlang.md) | q language syntax / expression utilities |
| **Utilities** | `json` | [json.md](qlib/json/json.md) | Typed JSON suffix parsing (`.json.k`, `.json.cast`) |
| **Utilities** | `datetime` | [datetime.md](qlib/datetime/datetime.md) | Calendar, business day, season, and period utilities |
| **Utilities** | `tidyq` | [tidyq.md](qlib/tidyq/tidyq.md) | Tidy data reshaping (`melt`, `dcast`, `separate`, `unite`) |
| **Utilities** | `conem` | [conem.md](qlib/conem/conem.md) | Console dimensions & terminal output formatting |
| **Utilities** | `repository` | [repository.md](qlib/repository/repository.md) | Repo, `qlib`, `blib`, config & project scaffolding |
| **Data & DSL** | `baum` | [baum.md](qlib/baum/baum.md) | Tree & hierarchical AST utilities |
| **Data & DSL** | `dbmaint` | [dbmaint.md](qlib/dbmaint/dbmaint.md) | Partitioned/splayed/flat HDB save, schema evolution (`.dbmaint.col.*`/`table.alter`/`convertStorage`/`inspect`), & file utilities |
| **Data & DSL** | `proto` | [proto.md](qlib/proto/proto.md) | Embedded DSL parser/unparser |
| **Process & IPC** | `hopen` | [hopen.md](qlib/hopen/hopen.md) | Managed IPC connection pool, reconnect loop, `.z.po`/`.z.pc`/`.z.pw` |
| **Process & IPC** | `remote` | [remote.md](qlib/remote/remote.md) | Remote query/async helpers, `f)`/`b)`/`s)` handlers, call tracing |
| **Process & IPC** | `plant` | [plant.md](qlib/plant/plant.md) | Plant JSON loader (`extends`, external schemas, multi-instance, validate) |
| **Process & IPC** | `pm2` | [pm2.md](qlib/pm2/pm2.md) | Plant lifecycle manager (`info`, `start`, `stop`, `restart`, `qcon`, `sbl`) |
| **Process & IPC** | `pm3` | [pm3.md](qlib/pm3/pm3.md) | Cross-platform OS process spawn/list/kill backend |
| **Process & IPC** | `compute` | [compute.md](qlib/compute/compute.md) | Persistent multi-process worker pool & task scheduler |
| **Light TP** | `tp` | [tp.md](qlib/tp/tp.md) | Standalone zero-config pub/sub tickerplant (`.tp.spawn`/`.tp.stop`) |
| **External** | `rlang` | [rlang.md](qlib/rlang/rlang.md) | R integration (`rserver`) with graceful load guard |

### `blib/` — Plant Behaviour Plugins (10)

| Module | Documentation | Purpose |
|---|---|---|
| `setPort` | [setPort.md](blib/setPort/setPort.md) | Static/random port binding plugin on `.action.init` |
| `randomSeed` | [randomSeed.md](blib/randomSeed/randomSeed.md) | Deterministic/randomized RNG seed plugin on `.action.init` |
| `bus` | [bus.md](blib/bus/bus.md) | Multi-environment topic pub/sub message bus (`bus.server`, `bus.client`) |
| `heartbeat` | [heartbeat.md](blib/heartbeat/heartbeat.md) | Process memory/health heartbeat publisher & collector |
| `berror` | [berror.md](blib/berror/berror.md) | Distributed `.bt.history` error collector & forwarder |
| `tick` | [tick.md](blib/tick/tick.md) | Full plant `RDB + CDB + HDB` tick suite (`stream`, `hft`, `sub` w/ rolling trim, `replay` w/ `int`-partitioned staging, `cdb`, `hdb`, `gw` w/ `selectOpt`, `legacy`) |
| `bf` | [bf.md](blib/bf/bf.md) | Historical HDB backfill, dynamic tables (`define`/`accept`/`drop`/`tables`), and live schema evolution (`alter`, `addCol`/`renameCol`/`castCol`/`dropCol`/`setDefault`/`setAttr`/`reorderCols`/`fnCol`/`copyCol`/`convertStorage`, `redefine`, `diffSchema`, `inspect`, opt-in push evolution, JSON persistence + `.hdb.reload`/`.tick.add.schema`/`.tick.alter.schema`) |
| `ctrl` | [ctrl.md](blib/ctrl/ctrl.md) | Process control & watchdog plane (`admin.ctrl`): KDB+ (`pm2`/`pm3`) + external JSON registry supervision, dependency DAG ordering, persisted maintenance mode, exponential backoff, crash-loop quarantine, `AUTO` vs `ALERT_ONLY` safety, `.ctrl.*` IPC API |
| `hk` | [hk.md](blib/hk/hk.md) | Post-EOD (`.hdb.reload`) & scheduled disk/log housekeeping (`admin.hk`): HDB partition safety gate, multi-tier `rawDays -> compress (auto: zstd/gzip/zip) -> archiveDays -> prune`, `staging/` & custom dirs, `dryRun`, per-env disk usage & low-disk warnings |
| `watch` | [watch.md](blib/watch/watch.md) | Composable declarative KPI watcher & 3-tier alert/auto-heal engine (`blib/watch`): `persistSec`, `cooldownSec`, global `maxPerHour` cap, hard `tier1`/`tier2`/`tier3` safety boundary, `.watch.alert` bus + `admin:tick` + pluggable heal/triage/webhook/`agy` handlers |

## Project Layout

```text
src/
├── qlib.q                  # Core bootstrap entrypoint
├── qtx.q                   # Test & coverage CLI entrypoint
├── btviz.q                 # Behaviour-graph Mermaid visualizer CLI
├── action.q                # Plant process runner entrypoint
├── pm2.q                   # Plant manager CLI entrypoint
├── qpm.bat / qpm.sh        # Inline qpm/qcon shell wrappers
├── scripts/
│   ├── test.ps1            # Windows PowerShell test runner
│   └── test.sh             # Linux/macOS Bash test runner
├── .github/workflows/
│   └── ci.yml              # GitHub Actions CI template
├── plant/                  # Ready-to-run plant JSON topologies
├── qlib/                   # 25 general-purpose libraries
└── blib/                   # 10 plant behaviour plugins
```
