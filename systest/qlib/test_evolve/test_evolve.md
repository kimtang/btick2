# `test_evolve` (systest)

Multi-process system test validating end-to-end schema evolution across 7 live plant processes (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.replay`, `dev.hdb`, `dev.gw`, `dev.backfill`):

- Mid-day `.bf.alter` (`addCol` with default, `renameCol`, `castCol`) on static `trade` migrating HDB partitions, writing external schema JSON, propagating `.tick.alter.schema` to `tick.stream` (`ipd[`alter]` + log rotation), migrating live `rdb` rows in place, merging via `gw.select`, and completing lossless `replay` EOD.
- Opt-in push evolution (`evolve: 1b`), declarative `.bf.redefine`, and `.bf.convertStorage` (`splay` → `flat` → `partition`) with live `hdb` reload and `gw.select` verification.
