# `test_cdb` (systest) — Live 9-Process `RDB + CDB + HDB` System Test

End-to-end live integration test for `tick.cdb`, `tick.replay` (`int`-partitioned immutable staging), `tick.sub` (first-class opt-in rolling trim), and `tick.gw` (3-tier routing, fallback, and `.tick.gw.selectOpt` pushdown).

## Plant (`systest/plant/test_cdb.json`, `basePort: 46700`)

9 processes: `bus`, `tick`, `rdb` (rolling trim on `bbo`, untrimmed `trade`, no `cdb_only`), `replay` (`cleanStagingDays: 1`), `cdb0`, `cdb1`, `hdb`, `gw`, `backfill`.

## Running

```bat
q qtx.q -config systest -repo systest -lib test_cdb test
```
