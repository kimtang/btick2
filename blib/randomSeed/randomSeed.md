# `randomSeed` (blib) â€” Process Random Seed Plugin

`randomSeed` (`blib/randomSeed/randomSeed.q`) is a plant-process behaviour plugin attached to `.action.init` that sets the kdb+ random seed (`\S`), delegating to `.util.randomSeed` and `.util.setSeed`.

---

## Behaviours & API

| Symbol | Description |
| --- | --- |
| `` `.randomSeed.init.static `` | Triggered on `.action.init` when `randomSeed` is present in `allData`; validates numeric `randomSeed`seed` and applies `.util.setSeed`. |
| `` `.randomSeed.init.random `` | Triggered on `.action.init` when `randomSeed` is absent; delegates to `.util.randomSeed \`reset`. |
| `.randomSeed.summary[]` | Return the current `\S` seed. |

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib randomSeed`

### `randomSeed` (nodes=3, edges=2, roots=1, timers=0)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".randomSeed.init.random [iff]"]:::guarded
  n2[".randomSeed.init.static [iff]"]:::guarded
  n0 -->|"iff"| n1
  n0 -->|"iff"| n2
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
q qtx.q -repo btick2 -root blib -lib randomSeed test
q qtx.q -repo btick2 -root blib -lib randomSeed coverage
```
