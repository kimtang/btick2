# `test_part` — Generic Month-Partitioned HDB, Daily EOD Merge & Backfill System Test

Spawns 7 live plant processes defined in [plant/test_part.json](../../plant/test_part.json) (`mon` env with `"partition.s": "month"`: `mon.bus`, `mon.tick`, `mon.rdb`, `mon.replay`, `mon.hdb`, `mon.gw`, `mon.backfill`) via `pm2`/`action.q` and verifies:

1. All 7 processes boot with `partition = \`month`, complete bus handshakes, and connect `rdb` + `gw`.
2. Daily EOD merge across 2 consecutive days in the same month: `mon.replay` merges Day 2 into the existing `YYYY.MM/trade/` partition without overwriting Day 1, and `mon.hdb` reloads with native `month` virtual column.
3. Historical month backfill (`blib/bf`): `replace` on `2025.06m` followed by `append` via date coercion (`2025.06.15` → `2025.06m`) writes `2025.06/trade/` and reloads `mon.hdb`.
4. Unified `gw.select` across historical `month` HDB partitions + live `rdb` rows (accepting both month and date range inputs) returns all merged rows with 0 errors across all 7 processes.
