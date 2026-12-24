# `blib/hk` — Post-EOD & Scheduled Housekeeping Plugin

`blib/hk` (`hk.q` + pure headless `engine.q`) is a behaviour-driven disk and log housekeeping plugin (`admin.hk`) for `btick2` plants. It manages multi-tier retention for raw `tick/`, `replay/`, `staging/`, and custom directories across every plant environment while enforcing an HDB partition safety gate before compressing or pruning any log.

## Key Capabilities

- **HDB Partition Safety Gate:** Never touches the active date (`dt >= today`) or any date whose HDB partition directory (`<dataDir>/<env>/hdb/<date>/`) is missing or has no non-empty splayed tables (`.d` + data) when `requireHdbParity: true` (default). Unverified dates are logged as `skip_no_hdb`.
- **Multi-Tier Retention & Auto Compression:** Keeps raw logs for `rawDays` (default `2`), losslessly compresses older logs (`compress: auto` tries `zstd -> gzip -> zip`, with native Windows `GZipStream` / `Compress-Archive` support and post-write verification before removing the uncompressed file), and prunes archives older than `archiveDays` (default `14`) and staging dirs older than `stagingDays` (default `2`).
- **Dual Triggers:** Runs automatically after EOD upon receiving bus `.hdb.reload` (`runOnHdbReload: true`), on a periodic schedule (`pollInterval`, default `01:00:00`), or on demand via `.hk.run[opts]` / `.hk.plan[opts]` (with `dryRun` support).
- **Disk Usage & Low-Disk Warnings:** Tracks per-env, per-subdir (`tick`, `replay`, `staging`, `hdb`) file counts, `usedMB`, and volume `freeVolMB`/`freeVolPct`, emitting `disk_low` events when free space drops below `diskWarnPct`.
- **Opt-In Telemetry:** Publishes `hk_event` and `disk_usage` to `admin:tick` (when present in schema or `publishTick: true`) and `.hk.event` on `bus`.

## Configuration (`plant/<plant>.json` `arg.hk`)

| Key | Default | Description |
| :--- | :--- | :--- |
| `pollInterval` | `"01:00:00"` | Periodic housekeeping timer (`"00:00:00"` disables timer) |
| `runOnHdbReload` | `true` | Automatically trigger env housekeeping when `.hdb.reload` arrives on `bus` |
| `rawDays` | `2` | Days to retain uncompressed raw `tick/` and `replay/` logs |
| `archiveDays` | `14` | Days to retain compressed log archives before pruning |
| `stagingDays` | `2` | Days to retain `replay/hdb/staging/<date>/` directories after HDB EOD |
| `compress` | `"auto"` | Compression backend: `auto`, `zstd`, `gzip`, `zip`, or `none` |
| `requireHdbParity` | `true` | Require verified non-empty HDB partition before compressing/pruning |
| `dryRun` | `false` | Preview actions without modifying or deleting files |
| `clock` | `"auto"` | Date clock for `today` boundary: `auto` (inherits per-env `global.<env>.clock.s`, defaulting to `local`), `local` (`.z.D`), or `utc` (`.z.d`) |
| `diskWarnPct` | `15.0` | Volume free-space % threshold for `disk_low` warnings |
| `dirs` | `[]` | Custom directory rules (`name`, `path`, `pattern`, `rawDays`, `archiveDays`, `compress`) |

## Public IPC API

- `.hk.status[]` / `.hk.summary[]` — Current configuration, run count, total freed MB, and low-disk count.
- `.hk.plan[opts]` — Non-destructive retention plan table (`env`, `category`, `path`, `dt`, `ageDays`, `bytes`, `action`, `reason`).
- `.hk.run[opts]` — Execute retention plan (pass `enlist[\`dryRun]!enlist 1b` for a one-off dry run) and refresh disk metrics.
- `.hk.disk[]` — Latest per-env, per-subdir disk usage & volume free-space table.
- `.hk.getHistory[n]` — Latest `n` housekeeping event rows.

## Behaviour Graphs

> Generated via `q btviz.q -mode blib -lib hk -q` (default `-plumbing hide`).

### `hk` (nodes=16, edges=16, roots=4, timers=2)

```mermaid
flowchart TD
  n0([".action.init"]):::root
  n1[[".bus.sendTweet"]]:::busSink
  n2([".hdb.reload"]):::root
  n3[".hk.emit [iff]"]:::guarded
  n4[".hk.init"]:::normal
  n5[".hk.loop [iff, delay, catch]"]:::timer
  n6[".hk.onHdbReload [iff, catch]"]:::guarded
  n7[".hk.onPc [iff]"]:::guarded
  n8[".hk.onTickUp [iff]"]:::guarded
  n9[".hopen.init"]:::normal
  n10[".hopen.loop [delay]"]:::timer
  n11([".hopen.pc"]):::root
  n12([".hopen.po"]):::root
  n13[".hopen.po.internal [iff]"]:::guarded
  n14[".hopen.remove.hdl"]:::normal
  n15[".hopen.success [iff]"]:::guarded
  n12 -->|"iff"| n13
  n9 -. "delay" .-> n10
  n10 -. "loop (delay)" .-> n10
  n10 -->|"iff"| n15
  n13 -->|"iff"| n15
  n11 --> n14
  n0 --> n9
  n9 --> n4
  n15 -->|"iff"| n8
  n11 -->|"iff"| n7
  n4 -. "delay" .-> n5
  n5 -. "loop (delay)" .-> n5
  n2 -->|"iff"| n6
  n5 -->|"iff"| n3
  n6 -->|"iff"| n3
  n3 -. ".hk.event" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```
