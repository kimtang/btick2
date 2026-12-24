# `tick` (blib) — Plant Tickerplant, RDB, Replay, HDB & Gateway Plugins

`tick` (`blib/tick/`) implements the full plant-managed kdb+ tick architecture as composable `.action.init` behaviour plugins:

| Sub-module | Role |
| --- | --- |
| `tick.q` | Shared helpers: `.tick.addTime`, `.tick.addDate`, `.tick.addCols`, `.tick.unwrapSchemas`, `.tick.unwrapAlters`, `.tick.upsertSchema`, `.tick.applyAlterTbl`. |
| `tick.stream` | Tickerplant log initialization, 5-minute log rotation (`.tick.stream.cLogFile`), EOD rollover (`.tick.stream.eod`), `.tick.sub` registry, live `.tick.add.schema` onboarding, and `.tick.alter.schema` (`ipd[`alter]` marker + log rotation). |
| `tick.hft` | Low-latency `.tick.upd` handler: writes to TP log handle `.tick.l` and broadcasts via `-25!` to subscribed handles. |
| `tick.sub` | RDB subscriber: initializes empty schema tables, replays TP logs on connect, subscribes to `tick.stream`, clears tables on `.tick.eod`, dynamically onboards new tables on `.tick.add.schema`, and migrates live in-memory tables (and mid-day restart replays) on `.tick.alter.schema` / `ipd[`alter]`. |
| `tick.replay` | Replay / EOD writer: replays rotated TP logs into staging via `dbmaint`, applies `ipd[`alter]` in log order (and pending `.tick.alter.schema` at EOD), writes `partition` (`date`/`month`/`year`/`int`), `splay`, or `flat` tables via `.dbmaint.table.write`, onboards new tables on `.tick.add.schema`, and emits `.hdb.reload`. |
| `tick.hdb` | HDB loader: loads/reloads the on-disk HDB on startup, on `.hdb.reload` (unloading tables for `action` in `` `drop`convertStorage ``), and on `.replay.eod`; exposes `.tick.hdb.summary[]`. |
| `tick.legacy` | Legacy `.u.sub[tname;sym]` compatibility adapter with symbol-filter support. |
| `tick.gw` | Lightweight gateway connecting to env `rdb` and `hdb` instances via `hopen`, exposing `.tick.gw.summary`, round-robin `.tick.gw.query` with live-handle failover, and `.tick.gw.select` supporting both partitioned ranges and unpartitioned (`splay`/`flat`) HDB tables (`startPart: \`` / `endPart: \``). |

*(For a lightweight, zero-config standalone pub/sub tickerplant without `plant.json`, see `qlib/tp` instead. For on-demand historical backfills into HDB, see `blib/bf`.)*

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib tick test
q qtx.q -repo btick2 -root blib -lib tick coverage
```
