# `setPort` (blib) â€” Process Port Binding Plugin

`setPort` (`blib/setPort/setPort.q`) is a plant-process behaviour plugin attached to `.action.init` that binds the kdb+ listening port (`\p`) from `plant.json` configuration (`arg.setPort.port`) or selects a random available port with collision retry.

---

## Behaviours & API

| Symbol | Description |
| --- | --- |
| `` `.setPort.init.static `` | Triggered on `.action.init` when `setPort` is present in `allData`; validates and binds `setPort`port`. |
| `` `.setPort.init.random `` | Triggered on `.action.init` when `setPort` is absent; retries random ports up to 20 times, falling back to OS ephemeral `\p 0W`. |
| `.setPort.bind[port]` | Validate `port` in `0..65535` (signaling `` `.setPort.invalid_port `` otherwise) and bind `\p`. |
| `.setPort.bindRandom[]` | Bind a random free port and return `` enlist[`port]!enlist port ``. |
| `.setPort.summary[]` | Return current `\p` as a long. |

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib setPort`

### `setPort` (nodes=3, edges=2, roots=1, timers=0)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".setPort.init.random [iff]"]:::guarded
  n2[".setPort.init.static [iff]"]:::guarded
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
q qtx.q -repo btick2 -root blib -lib setPort test
q qtx.q -repo btick2 -root blib -lib setPort coverage
```
