# `heartbeat` (blib) â€” Process Heartbeat & Memory Telemetry Plugin

`heartbeat` (`blib/heartbeat/heartbeat.q`, `server.q`, `client.q`) periodically emits process telemetry (`time`, `sym`, `pid`, plus `.Q.w[]` memory metrics) over the `bus` plugin to a central `heartbeat.server` receiver (`upd[\`heartbeat]`).

---

## Roles & Behaviours

- **`heartbeat.client`**: On `.bus.client.con.success` / `.bus.server.init`, schedules `.heartbeat.sendHeartbeat` every `.heartbeat.sendTime` (default `2s`) and publishes heartbeats via `.bus.sendTweet` on topic `` `.heartbeat.receiveHeartBeat ``.
- **`heartbeat.server`**: Emits local heartbeats and handles `` `.heartbeat.receiveHeartBeat `` by normalizing `payload` and invoking `upd[\`heartbeat]` if defined.

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib heartbeat`

### `heartbeat.server` (nodes=5, edges=5, roots=2, timers=1)

```mermaid
flowchart TD
  n0([".bus.client.con.success"]):::root
  n1([".bus.server.init"]):::root
  n2[".heartbeat.init"]:::normal
  n3[".heartbeat.receiveHeartBeat"]:::normal
  n4[".heartbeat.sendHeartbeat [delay]"]:::timer
  n0 --> n2
  n1 --> n2
  n2 -. "delay" .-> n4
  n4 -. "loop (delay)" .-> n4
  n4 --> n3
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `heartbeat.client` (nodes=5, edges=5, roots=2, timers=1)

```mermaid
flowchart TD
  n0([".bus.client.con.success"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2([".bus.server.init"]):::root
  n3[".heartbeat.init"]:::normal
  n4[".heartbeat.sendHeartbeat [delay]"]:::timer
  n0 --> n3
  n2 --> n3
  n3 -. "delay" .-> n4
  n4 -. "loop (delay)" .-> n4
  n4 -. ".heartbeat.receiveHeartBeat" .-> n1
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
q qtx.q -repo btick2 -root blib -lib heartbeat test
q qtx.q -repo btick2 -root blib -lib heartbeat coverage
```
