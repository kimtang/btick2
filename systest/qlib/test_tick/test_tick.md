# `test_tick` — Full 8-Process Tick, Multi-HDB & Backfill System Test

Spawns all 8 plant processes defined in [plant/test_tick.json](../../plant/test_tick.json) (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.replay`, `dev.hdb0`, `dev.hdb1`, `dev.gw`, `dev.backfill`) via `pm2`/`action.q` and verifies:

1. Startup, bus handshakes, `rdb` subscription to `tick`, and `gw` connections to `rdb` + both `hdb0` and `hdb1`.
2. Real-time publish (`upd[\`trade]`) on `tick` → TP log file written → live fan-out to `rdb` → `.tick.gw.query` & `.tick.gw.select` via `gw`.
3. `rdb` restart → automatic TP log replay recovers all prior rows and continues receiving live ticks.
4. EOD rollover (`tick.stream.eod`) → `rdb` clears in-memory `trade`, `replay` stages & saves partitioned HDB, emits `.hdb.reload` → both `hdb0` and `hdb1` reload → `gw` round-robins across `hdb0`/`hdb1` and merges historical `hdb` + new live `rdb`.
5. Backfill (`blib/bf`) end-to-end: `reject` discards staged rows without touching HDB, `commit` (`replace` then `append`) writes historical partitions, clears memory, emits `.hdb.reload` → both `hdb0` and `hdb1` reload → `gw` returns all backfilled + EOD + live rows.
6. Resilience: dropping an external IPC client mid-backfill triggers `.hopen.pc` auto-reject & unlock on `backfill`, and stopping `hdb0` triggers seamless `gw` failover to `hdb1` with 0 errors across all running processes.
