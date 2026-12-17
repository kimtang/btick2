# `plant` — Plant Topology & Schema Parser

`plant` (`qlib/plant/plant.q`) parses declarative `plant/<plant>.json` files into normalized process tables (`.plant.process`), table schemas & routing metadata (`.plant.schema`), data directories (`.plant.dataDir`), and per-process stub files (`.plant.cFile`).

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.plant.process` | `[arg]` | Expand `global` template placeholders and return the process topology table (`uid`, `luid`, `env`, `proc`, `lib`, `arg`, `port`, `host`, `dataDir`, `pm2File`, `fileDir`). |
| `.plant.schema` | `[arg]` | Extract table schemas (`column`, `tipe`, `rattr`, `hattr`, `tick`, `rdb`, `hdb`, `cdb`, `replay`, `upd`, `storage`) keyed on `env,tname`. |
| `.plant.dataDir` | `[jobj]` | Extract per-environment `dataDir` overrides from `jobj`. |
| `.plant.cFile` | `[arg]` | Create empty `<fileDir>/<proc>.q` stub files for processes that do not have one yet. |
| `.plant.summary` | `[]` | Return list of public functions in `.plant`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib plant test
q qtx.q -repo btick2 -lib plant coverage
```
