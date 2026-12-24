# `blib/watch` — Declarative KPI Watcher & 3-Tier Alert/Auto-Heal Plugin

`blib/watch` (`watch.q` + pure headless `engine.q`) is a composable declarative KPI threshold and alert-dispatching plugin. It can be co-loaded inside `admin.ctrl` or `admin.hk` (reading local `.ctrl.procs` / `.hk.diskTbl` directly) or run standalone as `admin.watch`, querying `admin.rdb` over managed `.hopen` connections.

## Key Capabilities

- **Declarative Rule Kinds:** Supports `procState`, `diskFree`, `staleTable`, `threshold`, `rowCount`, and `custom` (registered via `.watch.registerCheck[name; fn]`), loaded from `arg.watch.rulesFile` and/or inline `arg.watch.rules`.
- **Anti-Flapping & Budget Controls:** Enforces sustained-breach `persistSec`, per-rule `cooldownSec`, global hourly cap (`maxPerHour`), operator `.watch.ack[id]`, `.watch.silence[id; minutes]`, and automatic `resolved` notifications on recovery.
- **Hard 3-Tier Safety Boundary:**
  - `tier1` (**Auto-Heal**): Permitted to run safe built-in (`ctrl_restart`, `hk_run`) or registered heal actions.
  - `tier2` (**Diagnose / Triage**): Refuses mutating auto-heal actions (stripped on load and blocked at dispatch); writes structured JSON incident packets and invokes pluggable triage handlers / shell commands (e.g., webhook or `agy` CLI).
  - `tier3` (**Alert-Only**): Hard safety lock refusing any auto-heal action; emits critical alerts only.
- **Telemetry & Bus Dispatch:** Publishes `.watch.alert` on `bus` and opt-in `watch_alert` rows to `admin:tick`.

## Configuration (`plant/<plant>.json` `arg.watch`)

| Key | Default | Description |
| :--- | :--- | :--- |
| `pollInterval` | `"00:00:10"` | Rule evaluation interval (`"00:00:00"` disables timer) |
| `maxPerHour` | `10` | Global hourly cap on alert dispatches across all rules |
| `rulesFile` | `""` | Optional external JSON file path containing rule definitions |
| `rules` | `[]` | Inline rule list (`id`, `kind`, `tier`, `severity`, `source`, `table`, `col`, `sym`, `clock`: `local`\|`utc`, `op`, `limit`, `windowSec`, `persistSec`, `cooldownSec`, `action`, `handler`, `handlerCmd`) |
| `packetDir` | `"%dataDir%/%env%/watch/packets"` | Directory where JSON incident packets are written for external `handlerCmd` hooks |
| `publishTick` | auto (`watch_alert` in schema) | Publish `watch_alert` rows to `admin:tick` |
| `publishBus` | `true` | Broadcast `.watch.alert` over `bus` |

## Public IPC API

- `.watch.status[]` / `.watch.summary[]` — Rule/firing/pending/silenced counts and hourly alert budget.
- `.watch.rules[]` — Rule definitions joined with live status, `lastValue`, `fireCount`, `acked`, and `silenceUntil`.
- `.watch.getAlerts[n]` — Latest `n` emitted alert & resolution rows.
- `.watch.evalNow[]` — Trigger an immediate synchronous evaluation pass.
- `.watch.ack[id]` / `.watch.silence[id; minutes]` — Acknowledge or silence a rule.
- `.watch.registerCheck[name; fn]` / `.watch.registerHandler[name; fn]` — Register custom q check predicates or alert/heal handlers.

## Behaviour Graphs

> Generated via `q btviz.q -mode blib -lib watch -q` (default `-plumbing hide`).

### `watch` (nodes=15, edges=15, roots=3, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2[".hopen.init"]:::normal
  n3[".hopen.loop [delay]"]:::timer
  n4([".hopen.pc"]):::root
  n5([".hopen.po"]):::root
  n6[".hopen.po.internal [iff]"]:::guarded
  n7[".hopen.remove.hdl"]:::normal
  n8[".hopen.success [iff]"]:::guarded
  n9[".watch.emit [iff]"]:::guarded
  n10[".watch.init"]:::normal
  n11[".watch.loop [iff, delay, catch]"]:::timer
  n12[".watch.onPc [iff]"]:::guarded
  n13[".watch.onRdbUp [iff]"]:::guarded
  n14[".watch.onTickUp [iff]"]:::guarded
  n5 -->|"iff"| n6
  n2 -. "delay" .-> n3
  n3 -. "loop (delay)" .-> n3
  n3 -->|"iff"| n8
  n6 -->|"iff"| n8
  n4 --> n7
  n0 --> n2
  n2 --> n10
  n8 -->|"iff"| n14
  n8 -->|"iff"| n13
  n4 -->|"iff"| n12
  n10 -. "delay" .-> n11
  n11 -. "loop (delay)" .-> n11
  n11 -->|"iff"| n9
  n9 -. ".watch.alert" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```
