# `blib/ctrl` — Process Control & Watchdog Plugin

`blib/ctrl` (`ctrl.q` + pure headless `engine.q`) is a behaviour-driven process control plane (`admin.ctrl`) for `btick2` plants. It supervises both native KDB+ plant processes (via `pm2`/`pm3`) and external non-KDB+ services/feeds (via declarative JSON registries) without fighting intentional operator maintenance.

## Key Capabilities

- **Auto-Discovery & Dependency DAG:** Automatically discovers every sibling KDB+ process in `.self.process` (excluding itself, `excludeEnvs`, `excludeProcs`), infers standard `btick2` role tiers (`admin` first, then `bus -> tick -> replay/rdb/cdb/hdb/backfill -> gw -> custom CEPs -> external`), and topologically sorts targets with deterministic `(tier, id)` tie-breaking and cycle fallback.
- **First-Class External Registry:** Loads external processes from `arg.ctrl.externalFile` (supports `%root%`/`%dataDir%` templates) and/or inline `arg.ctrl.external`, tracking `pidFile` / `procMatch` liveness and optional `admin.rdb` health-table staleness.
- **Boot Adoption & Persisted State:** Adopts already-running processes on boot (`adoptRunning: true`) and persists `desiredState` (`UP`/`DOWN`/`MAINT`) and `CRASH_LOOP` quarantine to `<dataDir>/<env>/ctrl/state.dat` so operator maintenance survives `ctrl` restarts.
- **PID-Only Safety & Crash-Loop Quarantine:** Only triggers `AUTO` restarts on dead OS PIDs (never auto-killing busy KDB+ processes on slow heartbeats unless explicitly opted in via `killOnStale: true`); respects `ALERT_ONLY` and `MANUAL` policies; applies exponential backoff (`5s -> 15s -> 60s`) and quarantines after `maxRestartsIn10m` crashes (`CRASH_LOOP`) until `.ctrl.unquarantine[id]`.
- **Managed IPC & Telemetry:** Connects to `admin.tick` and `admin.rdb` via `.hopen`, exposes `.ctrl.{status,summary,getEvents,start,stop,restart,maint,unquarantine,reloadExternal}`, and publishes opt-in `ctrl_event` rows to `admin:tick` and `.ctrl.event` over `bus`.

## Configuration (`plant/<plant>.json` `arg.ctrl`)

| Key | Default | Description |
| :--- | :--- | :--- |
| `pollInterval` | `"00:00:05"` | Watchdog reconciliation loop interval (`"00:00:00"` disables timer) |
| `startOnBoot` | `true` | Default `desiredState` (`UP` vs `DOWN`) for targets not yet running or saved |
| `adoptRunning` | `true` | Adopt already-running targets as `UP` on boot without restarting them |
| `backoffSec` | `[5, 15, 60]` | Exponential backoff schedule (seconds) between auto-restart attempts |
| `crashWindowSec` | `600` | Sliding window (seconds) for crash-loop quarantine counting |
| `stateFile` | `"%dataDir%/%env%/ctrl/state.dat"` | Binary state file persisting `MAINT`, `DOWN`, and `CRASH_LOOP` |
| `externalFile` | `""` | Optional JSON file path declaring external non-KDB+ processes |
| `overrides` | `{}` | Per-`luid` / per-`proc` overrides (`restartPolicy`, `desiredState`, `dependsOn`, `maxRestartsIn10m`, `killOnStale`, `healthTable`, `healthSym`, `healthMaxAgeSec`, `healthClock`: `local`\|`utc`) |
| `publishTick` | auto (`ctrl_event` in schema) | Publish `ctrl_event` rows to `admin:tick` |
| `publishBus` | `true` | Broadcast `.ctrl.event` over the message bus |

## Public IPC API

- `.ctrl.status[]` — Current status table across all supervised KDB+ and external targets.
- `.ctrl.summary[]` — Compact health counts (`total`, `up`, `down`, `degraded`, `maint`, `quarantined`).
- `.ctrl.getEvents[n]` — Latest `n` audit events.
- `.ctrl.start[id]` / `.ctrl.stop[id]` / `.ctrl.restart[id]` — Start/stop/restart target (`id` or `` `all `` in dependency order).
- `.ctrl.maint[id; 1b|0b]` — Enter/exit persisted maintenance mode (suppresses watchdog restarts).
- `.ctrl.unquarantine[id]` — Clear `CRASH_LOOP` quarantine and reset crash history.
- `.ctrl.reloadExternal[]` — Hot-reload `externalFile` preserving current state.

## Behaviour Graphs

> Generated via `q btviz.q -mode blib -lib ctrl -q` (default `-plumbing hide`).

### `ctrl` (nodes=28, edges=29, roots=4, timers=3)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2[".ctrl.emit [iff]"]:::guarded
  n3[".ctrl.init"]:::normal
  n4[".ctrl.loop [iff, delay, catch]"]:::timer
  n5[".ctrl.onPc [iff]"]:::guarded
  n6[".ctrl.onRdbUp [iff]"]:::guarded
  n7[".ctrl.onTickUp [iff]"]:::guarded
  n8[".hopen.init"]:::normal
  n9[".hopen.loop [delay]"]:::timer
  n10([".hopen.pc"]):::root
  n11([".hopen.po"]):::root
  n12[".hopen.po.internal [iff]"]:::guarded
  n13[".hopen.remove.hdl"]:::normal
  n14[".hopen.success [iff]"]:::guarded
  n15([".pm2.action"]):::root
  n16[".pm2.info [iff]"]:::guarded
  n17[".pm2.init"]:::normal
  n18[".pm2.qcon [iff]"]:::guarded
  n19[".pm2.restart [iff]"]:::guarded
  n20[".pm2.sbl [iff]"]:::guarded
  n21[".pm2.sbl.path [iff]"]:::guarded
  n22[".pm2.sbl.screen [iff]"]:::guarded
  n23[".pm2.start [iff]"]:::guarded
  n24[".pm2.start.check [iff, delay]"]:::timer
  n25[".pm2.start.check.output"]:::normal
  n26[".pm2.start.done [iff]"]:::guarded
  n27[".pm2.stop [iff]"]:::guarded
  n15 -->|"iff"| n16
  n15 -->|"iff"| n23
  n19 -->|"iff"| n23
  n23 -. "delay" .-> n24
  n24 -. "loop (delay)" .-> n24
  n24 --> n25
  n23 -->|"iff"| n26
  n24 -->|"iff"| n26
  n15 -->|"iff"| n27
  n15 -->|"iff"| n19
  n15 -->|"iff"| n18
  n15 -->|"iff"| n20
  n20 -->|"iff"| n22
  n20 -->|"iff"| n21
  n11 -->|"iff"| n12
  n8 -. "delay" .-> n9
  n9 -. "loop (delay)" .-> n9
  n9 -->|"iff"| n14
  n12 -->|"iff"| n14
  n10 --> n13
  n0 --> n8
  n8 --> n3
  n14 -->|"iff"| n7
  n14 -->|"iff"| n6
  n10 -->|"iff"| n5
  n3 -. "delay" .-> n4
  n4 -. "loop (delay)" .-> n4
  n4 -->|"iff"| n2
  n2 -. ".ctrl.event" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```
