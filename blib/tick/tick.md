# `tick` (blib) â€” Plant Tickerplant, RDB, Replay, CDB, HDB & Gateway Plugins

`tick` (`blib/tick/`) implements the full plant-managed kdb+ `RDB + CDB + HDB` tick architecture as composable `.action.init` behaviour plugins:

| Sub-module | Role |
| --- | --- |
| `tick.q` | Shared helpers: `.tick.addTime`, `.tick.addDate`, `.tick.addCols`, `.tick.normClock`, `.tick.resolveClock`, `.tick.todayFor`, `.tick.today`, `.tick.eodScheduleAt`, `.tick.unwrapSchemas`, `.tick.unwrapAlters`, `.tick.upsertSchema`, `.tick.applyAlterTbl`. |
| `tick.stream` | Tickerplant log initialization, 5-minute log rotation (`.tick.stream.cLogFile`), EOD rollover (`.tick.stream.eod`, supporting env-level `global.<env>.clock.s: "utc"|"local"` & `arg.tick.clock`/`arg.tick.eodTime` with `.tick.eodScheduleAt` UTC-to-local `.bt.tme` conversion), `.tick.sub` registry, live `.tick.add.schema` onboarding, and `.tick.alter.schema` (`ipd[`alter]` marker + log rotation). |
| `tick.hft` | Low-latency `.tick.upd` handler: writes to TP log handle `.tick.l` and broadcasts via `-25!` to subscribed handles. |
| `tick.sub` | RDB subscriber: initializes empty schema tables, replays TP logs on connect, subscribes to `tick.stream`, clears tables on `.tick.eod`, dynamically onboards new tables on `.tick.add.schema`, migrates live in-memory tables (and mid-day restart replays) on `.tick.alter.schema` / `ipd[`alter]`, and supports opt-in per-table rolling RAM windows (`arg.tick.trim`: `interval`, `replayFilter`, `tables.{window,maxRows}`) with whole-timestamp boundary watermarks (`.tick.rdb.watermark[]`, `.tick.rdb.trim[]`, `.tick.rdb.trimTable`, `.tick.rdb.trimSummary[]`). |
| `tick.replay` | Replay / EOD writer: replays rotated TP logs into immutable `int`-partitioned staging chunks (`<dataDir>/<env>/<replay>/hdb/staging/<date>/<logNum>/<tname>/`), emits `.cdb.reload` after each flush, applies `ipd[`alter]` and `.tick.add.schema` to staging chunks, streams multi-chunk staging into HDB via `.dbmaint.part.writeFromChunks` / `.dbmaint.table.write` at EOD (supporting `date`/`month`/`year`/`int` partitions, `splay`, and `flat`), supports opt-in `arg.tick.cleanStagingDays`, and emits `.hdb.reload`. |
| `tick.cdb` | Current-Day DB (CDB) loader: memory-maps `tick.replay`'s `int`-partitioned intraday staging (`staging/<date>/`), supports multi-instance (`"instance": N`), auto-reloads on bus `.cdb.reload` + lightweight fallback poll (`arg.tick.pollInterval`) + on-demand `.tick.cdb.reload[]`, performs zero-gap EOD handoff (keeping yesterday live until same-env `.hdb.reload`, then unloading cleanly & advancing `minDate`), and exposes `.tick.cdb.summary[]` / `.tick.cdb.state[]` / `.tick.cdb.unload[]`. |
| `tick.hdb` | HDB loader: loads/reloads the on-disk HDB on startup, on `.hdb.reload` (unloading tables for `action` in `` `drop`convertStorage ``), and on `.replay.eod`; exposes `.tick.hdb.summary[]`. |
| `tick.legacy` | Legacy `.u.sub[tname;sym]` compatibility adapter with symbol-filter support. |
| `tick.gw` | 3-tier gateway connecting to env `rdb`, `cdb`, and `hdb` instances via `hopen`, exposing `.tick.gw.summary`, round-robin `.tick.gw.query` (`` `rdb`/`cdb`/`hdb ``) with live-handle failover, backward-compatible `.tick.gw.select`, and pushdown `.tick.gw.selectOpt[tname;startPart;endPart;opts]` (`where` functional parse-tree or `col!val` dict, `cols` projection, `includeInt`, exact post-merge `by`/`aggs`, atomic RDB watermark stitching, CDB-only & RDB-down fallback, and zero-gap midnight EOD handoff across `date`/`month`/`year` partitions). |

*(For a lightweight, zero-config standalone pub/sub tickerplant without `plant.json`, see `qlib/tp` instead. For on-demand historical backfills into HDB, see `blib/bf`.)*

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib tick`

### `tick.stream` (nodes=12, edges=11, roots=6, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2([".hopen.pc"]):::root
  n3([".tick.add.schema"]):::root
  n4([".tick.alter.schema"]):::root
  n5([".tick.askForLogs [iff]"]):::root
  n6[".tick.init.schemas"]:::normal
  n7[".tick.pc"]:::normal
  n8[".tick.stream.cLogFile [delay]"]:::timer
  n9[".tick.stream.eod [delay]"]:::timer
  n10[".tick.stream.iLogFile"]:::normal
  n11([".tick.sub"]):::root
  n0 --> n6
  n4 -. ".tick.logFiles" .-> n1
  n6 --> n10
  n10 -. "delay" .-> n8
  n8 -. "loop (delay)" .-> n8
  n8 -. ".tick.logFiles" .-> n1
  n10 -. "delay" .-> n9
  n9 -. "loop (delay)" .-> n9
  n9 -. ".tick.eod" .-> n1
  n2 --> n7
  n5 -. ".tick.logFiles" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.hft` (nodes=13, edges=11, roots=7, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2([".hopen.pc"]):::root
  n3([".tick.add.schema"]):::root
  n4([".tick.alter.schema"]):::root
  n5([".tick.askForLogs [iff]"]):::root
  n6[".tick.init.schemas"]:::normal
  n7[".tick.pc"]:::normal
  n8[".tick.stream.cLogFile [delay]"]:::timer
  n9[".tick.stream.eod [delay]"]:::timer
  n10[".tick.stream.iLogFile"]:::normal
  n11([".tick.sub"]):::root
  n12([".tick.upd"]):::root
  n0 --> n6
  n4 -. ".tick.logFiles" .-> n1
  n6 --> n10
  n10 -. "delay" .-> n8
  n8 -. "loop (delay)" .-> n8
  n8 -. ".tick.logFiles" .-> n1
  n10 -. "delay" .-> n9
  n9 -. "loop (delay)" .-> n9
  n9 -. ".tick.eod" .-> n1
  n2 --> n7
  n5 -. ".tick.logFiles" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.sub` (nodes=19, edges=17, roots=7, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1([".hopen.init"]):::root
  n2[".hopen.loop [delay]"]:::timer
  n3([".hopen.pc"]):::root
  n4([".hopen.po"]):::root
  n5[".hopen.po.internal [iff]"]:::guarded
  n6[".hopen.remove.hdl"]:::normal
  n7[".hopen.success [iff]"]:::guarded
  n8([".tick.add.schema"]):::root
  n9([".tick.alter.schema"]):::root
  n10([".tick.eod [iff]"]):::root
  n11[".tick.init.con"]:::normal
  n12[".tick.init.logFiles [iff]"]:::guarded
  n13[".tick.init.schemas"]:::normal
  n14[".tick.pc"]:::normal
  n15[".tick.rdb.trimLoop [iff, delay, catch]"]:::timer
  n16[".tick.replay.logFiles [iff]"]:::guarded
  n17[".tick.sub [iff]"]:::guarded
  n18[".tick.success [iff]"]:::guarded
  n4 -->|"iff"| n5
  n1 -. "delay" .-> n2
  n2 -. "loop (delay)" .-> n2
  n2 -->|"iff"| n7
  n5 -->|"iff"| n7
  n3 --> n6
  n0 --> n13
  n13 -. "delay" .-> n15
  n15 -. "loop (delay)" .-> n15
  n13 --> n11
  n7 -->|"iff"| n18
  n18 -->|"iff"| n12
  n12 -->|"iff"| n16
  n16 -->|"iff"| n16
  n16 -->|"iff"| n17
  n12 -->|"iff"| n17
  n3 --> n14
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.replay` (nodes=15, edges=13, roots=6, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1([".bus.client.con.success"]):::root
  n2[[".bus.sendTweet"]]:::busSink
  n3([".tick.add.schema"]):::root
  n4([".tick.alter.schema"]):::root
  n5([".tick.eod [iff]"]):::root
  n6[".tick.init.hdb"]:::normal
  n7[".tick.init.schemas"]:::normal
  n8([".tick.logFiles [iff]"]):::root
  n9[".tick.replay.logFile"]:::normal
  n10[".tick.replay.loop [iff, delay]"]:::timer
  n11[".tick.saveTbl [iff, delay]"]:::timer
  n12[".tick.send.cdb.reload [iff]"]:::guarded
  n13[".tick.send.replay.eod [iff]"]:::guarded
  n14[".tick.waitForTick"]:::normal
  h0[".tick.applyAlterReplay [api]"]:::apiPub
  h0 -. ".cdb.reload" .-> n2
  h1[".tick.emitCdbReload [api]"]:::apiPub
  h1 -. ".cdb.reload" .-> n2
  n0 --> n7
  n7 --> n6
  n1 --> n14
  n14 -. ".tick.askForLogs" .-> n2
  n8 -. "delay" .-> n10
  n10 -. "loop (delay)" .-> n10
  n10 --> n9
  n9 -->|"iff"| n12
  n12 -. ".cdb.reload" .-> n2
  n5 -. "delay" .-> n11
  n11 -. "loop (delay)" .-> n11
  n11 -->|"iff"| n13
  n13 -. ".hdb.reload" .-> n2
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.cdb` (nodes=5, edges=3, roots=3, timers=1)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1([".cdb.reload [iff]"]):::root
  n2([".hdb.reload [iff]"]):::root
  n3[".tick.cdb.init"]:::normal
  n4[".tick.cdb.poll [iff, delay]"]:::timer
  n0 --> n3
  n3 -. "delay" .-> n4
  n4 -. "loop (delay)" .-> n4
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.hdb` (nodes=5, edges=4, roots=3, timers=0)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1([".hdb.reload [iff]"]):::root
  n2([".replay.eod [iff]"]):::root
  n3[".tick.hdb.init"]:::normal
  n4[".tick.loadHdb [iff]"]:::guarded
  n0 --> n3
  n3 -->|"iff"| n4
  n1 -->|"iff"| n4
  n2 -->|"iff"| n4
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.gw` (nodes=11, edges=10, roots=3, timers=1)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".hopen.init"]:::normal
  n2[".hopen.loop [delay]"]:::timer
  n3([".hopen.pc"]):::root
  n4([".hopen.po"]):::root
  n5[".hopen.po.internal [iff]"]:::guarded
  n6[".hopen.remove.hdl"]:::normal
  n7[".hopen.success [iff]"]:::guarded
  n8[".tick.gw.init"]:::normal
  n9[".tick.gw.pc"]:::normal
  n10[".tick.gw.success [iff]"]:::guarded
  n4 -->|"iff"| n5
  n1 -. "delay" .-> n2
  n2 -. "loop (delay)" .-> n2
  n2 -->|"iff"| n7
  n5 -->|"iff"| n7
  n3 --> n6
  n0 --> n1
  n0 --> n8
  n7 -->|"iff"| n10
  n3 --> n9
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `tick.legacy` (nodes=14, edges=12, roots=7, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2([".hopen.pc"]):::root
  n3([".tick.add.schema"]):::root
  n4([".tick.alter.schema"]):::root
  n5([".tick.askForLogs [iff]"]):::root
  n6[".tick.init.schemas"]:::normal
  n7[".tick.pc"]:::normal
  n8[".tick.stream.cLogFile [delay]"]:::timer
  n9[".tick.stream.eod [delay]"]:::timer
  n10[".tick.stream.iLogFile"]:::normal
  n11([".tick.sub"]):::root
  n12[".tick.u.sub"]:::normal
  n13([".u.sub"]):::root
  n0 --> n6
  n4 -. ".tick.logFiles" .-> n1
  n6 --> n10
  n10 -. "delay" .-> n8
  n8 -. "loop (delay)" .-> n8
  n8 -. ".tick.logFiles" .-> n1
  n10 -. "delay" .-> n9
  n9 -. "loop (delay)" .-> n9
  n9 -. ".tick.eod" .-> n1
  n2 --> n7
  n5 -. ".tick.logFiles" .-> n1
  n13 --> n12
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```
---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib tick test
q qtx.q -repo btick2 -root blib -lib tick coverage
```
