# `bus` (blib) â€” Plant Message Bus (`bus.server` & `bus.client`)

`bus` (`blib/bus/bus.q`, `server.q`, `client.q`) provides an asynchronous topic-based publish/subscribe message bus between plant processes using `.bt` behaviours over `hopen` IPC.

---

## Architecture

- **`bus.server`**: Discovers peer `bus.server` processes (in other envs) and local `bus.client` processes from `.self.process`, accepts handshakes (`` `.bus.server.con.handshake ``) carrying each client's subscribed behaviour topics, and fans out incoming `tcon` batches to matching subscribers.
- **`bus.client`**: Connects to the environment's `bus.server`, advertises its registered `.bt` behaviour symbols as subscribed topics, buffers outgoing `.bus.sendTweet` messages in `.bus.tcon`, flushes every 500ms via `.bus.publishBulk` (re-queuing if the send fails), and dispatches incoming `.bus.receiveTweet` batches into `.bt.action`.

---

## Behaviour Graphs

> Reproducible via `q btviz.q -mode blib -lib bus`

### `bus.server` (nodes=18, edges=15, roots=6, timers=1)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".bus.pc [iff]"]:::guarded
  n2([".bus.receiveBulk"]):::root
  n3[".bus.receiveBulk.client [iff]"]:::guarded
  n4[".bus.receiveBulk.server [iff]"]:::guarded
  n5([".bus.sendTweet"]):::busSink
  n6([".bus.server.con.handshake [iff]"]):::root
  n7[".bus.server.con.success [iff]"]:::guarded
  n8[".bus.server.init"]:::normal
  n9[".bus.server.init.con"]:::normal
  n10[".hopen.handshake [iff]"]:::guarded
  n11[".hopen.init"]:::normal
  n12[".hopen.loop [delay]"]:::timer
  n13([".hopen.pc"]):::root
  n14([".hopen.po"]):::root
  n15[".hopen.po.internal [iff]"]:::guarded
  n16[".hopen.remove.hdl"]:::normal
  n17[".hopen.success [iff]"]:::guarded
  n14 -->|"iff"| n15
  n11 -. "delay" .-> n12
  n12 -. "loop (delay)" .-> n12
  n12 -->|"iff"| n17
  n15 -->|"iff"| n17
  n13 --> n16
  n0 --> n11
  n11 --> n8
  n8 --> n9
  n17 -->|"iff"| n7
  n13 -->|"iff"| n1
  n6 -->|"iff"| n10
  n2 -->|"iff"| n4
  n2 -->|"iff"| n3
  n5 -->|"iff"| n3
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```

### `bus.client` (nodes=15, edges=13, roots=5, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[".bus.client.con.success [iff]"]:::guarded
  n2[".bus.client.init"]:::normal
  n3[".bus.loop [delay]"]:::timer
  n4[".bus.pc [iff]"]:::guarded
  n5[".bus.publishBulk [iff]"]:::guarded
  n6([".bus.receiveTweet"]):::root
  n7([".bus.sendTweet"]):::busSink
  n8[".hopen.init"]:::normal
  n9[".hopen.loop [delay]"]:::timer
  n10([".hopen.pc"]):::root
  n11([".hopen.po"]):::root
  n12[".hopen.po.internal [iff]"]:::guarded
  n13[".hopen.remove.hdl"]:::normal
  n14[".hopen.success [iff]"]:::guarded
  n11 -->|"iff"| n12
  n8 -. "delay" .-> n9
  n9 -. "loop (delay)" .-> n9
  n9 -->|"iff"| n14
  n12 -->|"iff"| n14
  n10 --> n13
  n0 --> n8
  n8 --> n2
  n14 -->|"iff"| n1
  n10 -->|"iff"| n4
  n2 -. "delay" .-> n3
  n3 -. "loop (delay)" .-> n3
  n3 -->|"iff"| n5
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
q qtx.q -repo btick2 -root blib -lib bus test
q qtx.q -repo btick2 -root blib -lib bus coverage
```
