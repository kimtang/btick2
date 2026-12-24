# `plant` — Plant Topology, Schema & Config Loader

`qlib/plant` loads, inherits, validates, scaffolds, and parses `plant/<plant>.json` topology definitions into process tables, table schemas, data directories, and per-process override stub files.

## Quick Start

```q
\l qlib.q
.import.require `plant

.plant.list `btick2
jobj:.plant.load `repo`plant!(`btick2;`tick)
arg:`repo`plant`root`jobj!(`btick2;`tick;`$.import.repository.con`btick2;jobj)
.plant.process arg
.plant.schema arg
.plant.validate `repo`plant!(`btick2;`tick)
```

## Plant JSON Features

### 1. Template Inheritance (`"extends"`)
A plant JSON may inherit from one or more base templates under `<root>/plant/`:
```json
{
  "extends": "base",
  "global": { "admin": { "basePort": 34000, "host.s": "localhost" } }
}
```
`"extends"` accepts a single plant name string (`"base"`), a cross-repo reference (`"btick2:base"`), or a JSON array (`["btick2:base", "extra"]`). Parents are deep-merged left-to-right before applying the child's overrides, with circular inheritance detection (`` `.plant.cycle ``).

### 2. Optional External Schemas (`plant/<plant>/schemas/<env>/*.json`)
Schemas can be defined inline under `<env>.schema.<tname>` (primary) and/or placed in individual files under `<root>/plant/<plant>/schemas/<env>/<table>.json`. External schema files are automatically merged on top of inline schemas when `.plant.load` runs (with `"defaults"` overriding inline defaults wholesale, decoded via `.json.k` typed suffixes and filtered to active columns).

### 3. Multi-Instance Processes (`"instance": N`)
Omitting `"instance"` (or setting `"instance": 1`) keeps the process name as-is (e.g., `rdb`). Setting `"instance": N` (`N > 1`) expands the process into `proc0`..`proc(N-1)` with `%id%` (`0..N-1`) available in template expressions:
```json
"hdb": {
  "lib": "randomSeed,setPort,bus.client,tick.hdb",
  "instance": 3,
  "arg": { "setPort": { "port.q": "%basePort% + 20 + %id%" } }
}
```

## Public API

| Function | Purpose |
|---|---|
| `.plant.summary[]` | List public functions |
| `.plant.list[root]` | List available plant names under `<root>/plant/*.json` |
| `.plant.load[arg]` | Load plant JSON with `"extends"` inheritance & external `schemas/` merge |
| `.plant.validate[arg]` | Validate topology (ports, libs, schemas) and return `` `ok`errors`warnings`process`schema `` |
| `.plant.create[root;plant;opts]` | Scaffold a new `plant/<plant>.json` (extending `base` or standalone) |
| `.plant.process[arg]` | Build the process topology table (`uid`, `luid`, `env`, `proc`, `lib`, `port`, `host`, `partition`, `dataDir`, `pm2File`, `fileDir`) |
| `.plant.schema[arg]` | Build table schemas & default routing (`rattr`, `hattr`, `tick`, `rdb`, `hdb`, `replay`, `storage`) |
| `.plant.dataDir[jobj]` | Extract per-environment `dataDir` overrides |
| `.plant.cFile[arg]` | Create empty per-process override `.q` files without overwriting existing files |
| `.plant.getProcs[arg]` | Load a plant by `` `repo`plant `` and return a connection-ready table (`uid`, `host`, `port`, `user`, `passwd`) for `.hopen.add` / `.remote.add` |
