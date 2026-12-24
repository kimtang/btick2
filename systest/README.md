# `systest/` — Multi-Process System Tests

`systest/` is a portable `btick2` repository dedicated to real multi-process integration/system tests that spawn full plant topologies via `pm2`/`action.q` and test end-to-end IPC behavior across live kdb+ processes.

## Running System Tests

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Mode systest
```

```bash
# Linux / macOS (Bash)
./scripts/test.sh --mode systest
```

Or run directly with `qtx.q` / `qpm`:

```bash
# Run all system tests (or a single scenario like test_bus)
q qtx.q -config systest/systest.json -repo systest test all
q qtx.q -config systest/systest.json -repo systest -lib test_bus test

# Inspect or validate systest plants via qpm
qpm -json systest/systest.json validate
qpm -json systest/systest.json info all
```

## Scenarios

| Plant | Test Suite | Coverage |
|---|---|---|
| [plant/test_bus.json](plant/test_bus.json) | [qlib/test_bus/test/001.q](qlib/test_bus/test/001.q) | 5 live processes (`ex1.bus`, `ex1.client1`, `ex1.client2`, `ex2.bus`, `ex2.client3`): single-env delivery, topic isolation, cross-env bus-to-bus routing, reconnect resilience, zero process errors |
| [plant/test_tick.json](plant/test_tick.json) | [qlib/test_tick/test/001.q](qlib/test_tick/test/001.q) | 8 live processes (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.replay`, `dev.hdb0`, `dev.hdb1`, `dev.gw`, `dev.backfill`): live stream→rdb pub/sub, TP log replay on `rdb` restart, EOD rollover → `replay` HDB persistence → `.hdb.reload` across `hdb0`/`hdb1`, `gw` round-robin + `hdb`/`rdb` merge, and `bf` backfill reject/replace/append |
| [plant/test_monitor.json](plant/test_monitor.json) | [qlib/test_monitor/test/001.q](qlib/test_monitor/test/001.q) | 4 live processes (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.worker`): live `heartbeat` telemetry fan-in from all processes plus remote (`berror.client`) and local (`berror.server`) error streaming into `rdb` |
| [plant/test_part.json](plant/test_part.json) | [qlib/test_part/test/001.q](qlib/test_part/test/001.q) | 7 live processes (`mon` env, `"partition.s": "month"`): multi-day daily EOD merge inside one `YYYY.MM` partition, month backfill (`replace` + date-coerced `append`), and unified `gw.select` across `month` HDB + live `rdb` |
| [plant/test_dyn.json](plant/test_dyn.json) | [qlib/test_dyn/test/001.q](qlib/test_dyn/test/001.q) | 7 live processes (`dev` env, `"partition.s": "month"`): dynamic `.bf.define` (`partition`, `splay`, `flat`), backfill + `.hdb.reload` + unpartitioned `gw.select`, `.bf.drop` (`deleteHdb:1b`), `.bf.accept` (pretty schema JSON + `.plant.validate` + `.tick.add.schema` bus broadcast), and live `upd` → `rdb` → `replay` EOD → `hdb` |
| [plant/test_evolve.json](plant/test_evolve.json) | [qlib/test_evolve/test/001.q](qlib/test_evolve/test/001.q) | 7 live processes (`dev` env, `"partition.s": "date"`): live mid-day `.bf.alter` (addCol+default, renameCol, castCol) on static `trade` migrating HDB, persisting JSON, broadcasting `.tick.alter.schema` (`ipd[`alter]` + log rotation + in-place live RDB migrate + `gw` merge + lossless `replay` EOD), opt-in `evolve:1b` push, `.bf.redefine`, and `.bf.convertStorage` (`splay` → `flat` → `partition`) |
| [plant/test_cdb.json](plant/test_cdb.json) | [qlib/test_cdb/test/001.q](qlib/test_cdb/test/001.q) | 9 live processes (`dev.bus`, `dev.tick`, `dev.rdb` w/ rolling trim, `dev.replay` w/ `int`-partitioned staging, `dev.cdb0`, `dev.cdb1`, `dev.hdb`, `dev.gw`, `dev.backfill`): multi-chunk `.cdb.reload`, `cdb` round-robin + failover, zero-duplicate 3-tier `gw.select` & `gw.selectOpt` (`where`/`cols` pushdown, `includeInt`, exact post-merge `by`/`aggs`), CDB-only & RDB-down fallback, live `.bf.alter` on CDB staging, and zero-gap EOD streaming via `writeFromChunks` |
| [plant/test_ops.json](plant/test_ops.json) | [qlib/test_ops/test/001.q](qlib/test_ops/test/001.q) | 8 live processes (`admin.bus`, `admin.tick`, `admin.rdb`, `admin.replay`, `admin.hdb`, `admin.ctrl` co-loading `watch`, `admin.hk`, `admin.worker`): live crash -> automatic `ctrl` respawn + `ctrl_event` persistence, `.ctrl.maint` suppression & recovery, post-EOD `.hdb.reload` -> `hk` HDB safety gate + compression/pruning + `hk_event`/`disk_usage`, and live `watch` remote `admin.rdb` `berror` spike detection with `persistSec`/`cooldownSec` + `watch_alert` |

## Interactive Debugging (Step-by-Step)

To spawn the live `test_bus` plant, poke processes manually, and step through assertions one by one in a `q)` REPL:

```q
/ 1. Start q from btick2/src and load systest config + test_bus without auto-running
\l qlib.q
.import.json:`$"systest/systest.json"
.import.init[]
.import.require `qtx
.qtx.autoRun:0b
\l systest/qlib/test_bus/test/001.q

/ 2. List steps and run ONLY .qtx.before (spawns all 5 live processes)
.qtx.steps `sys_bus1
.qtx.runBefore `sys_bus1

/ 3. Inspect live processes from q (or open another terminal and run: qpm -json systest/systest.json qcon ex1.bus)
.sbus.hdls
.sbus.hdls[`ex1.bus] ".bus.con"
.sbus.hdls[`ex1.client1] "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ping; `seq`msg!(1;\"manual_test\")))"
.sbus.hdls[`ex1.client2] ".bus_probe.msgs"

/ 4. Step through individual test assertions
.qtx.runStep `sys_bus1.busSystemFlow.1
.qtx.runStep `sys_bus1.busSystemFlow.2

/ 5. Tear down all 5 processes and clean systest/data/test_bus
.qtx.runAfter `sys_bus1
```

See [qlib/qtx/qtx.md](../qlib/qtx/qtx.md#how-to-interactive-step-by-step-debugging) for the full interactive debugging reference.

## Adding a New System Test

1. Add `systest/plant/<name>.json` defining the target plant topology.
2. Add any test-only plugins under `systest/blib/`.
3. Add `systest/qlib/<name>/{<name>.q,<name>.md,.dignore,test/001.q}` using `.systest.loadPlant`, `.systest.startPlant`, `.systest.waitAllIpc`, `.systest.waitUntil`, `.systest.checkNoErrors`, and `.systest.stopPlant`.
