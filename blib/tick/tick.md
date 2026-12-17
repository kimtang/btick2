# `tick` (blib) — Plant Tickerplant, RDB, Replay & CDB Plugins

`tick` (`blib/tick/`) implements the full plant-managed kdb+ tick architecture as composable `.action.init` behaviour plugins:

| Sub-module | Role |
| --- | --- |
| `tick.q` | Shared helpers: `.tick.addTime`, `.tick.addDate`, `.tick.addCols`. |
| `tick.stream` | Tickerplant log initialization, 5-minute log rotation (`.tick.stream.cLogFile`), EOD rollover (`.tick.stream.eod`), and `.tick.sub` registry. |
| `tick.hft` | Low-latency `.tick.upd` handler: writes to TP log handle `.tick.l` and broadcasts via `-25!` to subscribed handles. |
| `tick.sub` | RDB subscriber: initializes empty schema tables, replays TP logs on connect, subscribes to `tick.stream`, and clears tables on `.tick.eod`. |
| `tick.replay` | Replay / EOD writer: replays rotated TP logs into staging via `dbmaint`, enumerates symbols, sorts with `` `p# ``, writes compressed partitions to CDB, and emits `.replay.eod`. |
| `tick.cdb` | CDB/HDB loader: loads/reloads the on-disk HDB on startup and on `.replay.eod`. |
| `tick.legacy` | Legacy `.u.sub[tname;sym]` compatibility adapter with symbol-filter support. |
| `tick.gw` | Gateway plugin entry point. |

*(For a lightweight, zero-config standalone pub/sub tickerplant without `plant.json`, see `qlib/tp` instead.)*

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib tick test
q qtx.q -repo btick2 -root blib -lib tick coverage
```
