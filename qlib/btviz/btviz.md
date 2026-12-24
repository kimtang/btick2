# `btviz` — Behaviour-Graph Extractor & Mermaid Visualizer

`btviz` (`qlib/btviz/btviz.q`, CLI `src/btviz.q`) introspects `bt.q` behaviour DAGs (`.bt.behaviours` + `.bt.repository` + optional `.bt.history` execution trace) and renders rich **Mermaid** (`flowchart TD` / `LR`) diagrams with zero external dependencies.

---

## Features

- **In-session extraction (`.btviz.extract` + `.btviz.mermaid`):** Inspects the live `.bt.behaviours` graph, distinguishing root/bus-topic entries, `iff` guards, `delay` timer loops, `catch` fault handlers, outbound `.bus.sendTweet` topics, imperative API bus publishers (e.g. `.bf.commit`, `.bf.accept`, `.bf.alter`), and optional `.bt.history` runtime trace coloring (`green` = executed, `red` = errored, `gray` = unreached).
- **Isolated per-plugin inspection (`.btviz.inspectLibs` / `.btviz.blibReport`):** Spawns a clean short-lived `q` worker (`qlib/btviz/worker.q`) to load plugins **without** calling `.action.init`, preventing symbol collisions across overlapping plugins (`tick.sub`, `tick.replay`, `tick.cdb`, `tick.hdb`).
- **Full `plant.json` & Cross-Process Bus Choreography (`.btviz.inspectPlant` / `.btviz.plantChoreography` / `.btviz.plantReport`):** Inspects every process in any `plant.json` (collapsing multi-instance roles like `hdb0`/`hdb1`, `cdb0`/`cdb1` cleanly into `×2`), loads any `fileDir/*.q` overrides, and automatically links emitted bus topics to subscribing processes across the plant.
- **Plumbing Filter (`-plumbing hide|compact|show`):** Hides pure ops plumbing (`heartbeat`, `berror`, `setPort`, `randomSeed`) by default while preserving `hopen` and `bus` links that connect to business behaviours (and never hides a plumbing module's own behaviours when inspected directly).

---

## CLI Usage (`src/btviz.q`)

```bash
# Visualize all blib plugins (or just tick)
q btviz.q -mode blib -lib all -out blib_graphs.md
q btviz.q -mode blib -lib tick -plumbing hide

# Visualize an entire plant (cross-process choreography + per-process graphs)
q btviz.q -mode plant -repo btick2 -plant cdb -out cdb_graphs.md
q btviz.q -mode plant -repo btick2 -plant cdb -proc cdb -plumbing compact

# Visualize an arbitrary combination of plugins
q btviz.q -mode plugin -libs "bus.client,tick.cdb"
```

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.btviz.extract` | `[opts]` | Extract current session `nodes`, `edges`, and `helperEmits` (supports `withHistory: 1b`). |
| `.btviz.mermaid` | `[g;opts]` | Render an extracted graph as Mermaid `flowchart` (`dir`, `plumbing`, `ownNs`, `showArgs`, `withHistory`, `showHelpers`). |
| `.btviz.inspectLibs` | `[libs;opts]` | Isolated subprocess extraction for a list of libs (+ optional `extraFiles` / `json`). |
| `.btviz.inspectPlant` | `[arg;opts]` | Isolated subprocess extraction across every process of a `plant.json` (`env`, `proc`, `expandInstances`). |
| `.btviz.plantChoreography` | `[plantRes;opts]` | Render cross-process Mermaid `flowchart LR` linking emitted bus topics to subscribing processes. |
| `.btviz.blibReport` | `[opts]` | Generate a complete Markdown document of Mermaid graphs for `blib` plugins. |
| `.btviz.plantReport` | `[arg;opts]` | Generate a complete Markdown document with plant choreography + per-process Mermaid graphs. |
| `.btviz.summary` | `[]` | Return list of public functions in `.btviz`. |

---

## Testing

```bat
q qtx.q -repo btick2 -root qlib -lib btviz test
q qtx.q -repo btick2 -root qlib -lib btviz coverage
```
