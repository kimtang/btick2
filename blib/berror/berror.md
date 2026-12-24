# `berror` (blib) â€” Behaviour Error Collector Plugin

`berror` (`blib/berror/berror.q`, `server.q`, `client.q`) monitors `.bt.history` incrementally (advancing `.berror.seq` safely without `-0W` resets on quiet intervals) and streams new error rows over the `bus` plugin to `berror.server` (`upd[\`berror]`).

---

## Roles & Behaviours

- **`berror.client`**: Polls `.bt.history` for `seq > .berror.seq, not null error` and publishes batches via `.bus.sendTweet` on topic `` `.berror.receiveError ``.
- **`berror.server`**: Polls local `.bt.history` errors and receives remote `` `.berror.receiveError `` batches, forwarding normalized rows to `upd[\`berror]` when defined.

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib berror`

### `berror.server` (nodes=7, edges=7, roots=3, timers=1)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".berror.checkError [delay]"]:::timer
  n2[".berror.init"]:::normal
  n3[".berror.receiveError"]:::normal
  n4[".berror.upd [iff]"]:::guarded
  n5([".bus.server.init"]):::root
  n6([".library.init"]):::root
  n0 --> n2
  n5 --> n2
  n6 --> n2
  n2 -. "delay" .-> n1
  n1 -. "loop (delay)" .-> n1
  n1 -->|"iff"| n4
  n4 --> n3
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `berror.client` (nodes=6, edges=6, roots=2, timers=1)

```mermaid
flowchart TD
  n0[".berror.bcheckError [delay]"]:::timer
  n1[".berror.init"]:::normal
  n2[".berror.tweet [iff]"]:::guarded
  n3([".bus.client.init"]):::root
  n4[[".bus.sendTweet"]]:::busSink
  n5([".bus.server.init"]):::root
  n3 --> n1
  n5 --> n1
  n1 -. "delay" .-> n0
  n0 -. "loop (delay)" .-> n0
  n0 -->|"iff"| n2
  n2 -. ".berror.receiveError" .-> n4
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
q qtx.q -repo btick2 -root blib -lib berror test
q qtx.q -repo btick2 -root blib -lib berror coverage
```
