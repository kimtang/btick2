# `test_dyn` (systest) — Live Multi-Process Dynamic Table Creation & Propagation

End-to-end system test spawning 7 live processes (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.replay`, `dev.hdb`, `dev.gw`, `dev.backfill`) under a `month`-partitioned plant (`systest/plant/test_dyn.json`) and verifying:

1. `.bf.define` on the fly for `partition` (schema dict), unpartitioned `splay` (sample table, backfill-only routing), and unpartitioned `flat` (sample table).
2. Backfill (`register` → `push` → `commit`) while `pending` across all 3 storage layouts, automatic `.hdb.reload`, and unified `.tick.gw.select` queries for both partitioned and unpartitioned (`startPart: \`` / `endPart: \``) tables.
3. `.bf.drop` with `deleteHdb: 1b` removing a discarded pending table from both `bf` memory and HDB disk.
4. `.bf.accept` writing pretty-printed external schema JSON files under `systest/plant/test_dyn/schemas/dev/*.json` (verified via `.plant.validate`) and broadcasting `.tick.add.schema` over `bus` to `tick`, `rdb`, and `replay`.
5. Live `upd` on `tick` for the newly accepted table flowing to `rdb` in real time, merging in `gw` with historical HDB rows, and persisting cleanly through `replay` EOD into `hdb` with zero process errors.
