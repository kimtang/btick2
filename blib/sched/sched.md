# `blib/sched` — Declarative Job Scheduler Plugin

`blib/sched` (`sched.q` + pure headless `engine.q`) is a composable, behaviour-driven job scheduler plugin (`admin.sched`) for `btick2` plants. It schedules external OS commands, bus broadcasts, managed IPC calls, and local Q callbacks using 5-field cron expressions, fixed intervals, `afterJob` chains, and bus-native triggers without blocking the single-threaded KDB+ event loop.

## Key Capabilities

- **Expressive Schedules & Clocks:** Standard 5-field cron (`min hour dom month dow`, plus `@hourly`/`@daily`/`@weekly`/`@monthly` and month/weekday names), multi-cron arrays per job, fixed intervals (`every`), per-job `clock` (`local` vs `utc`), and `excludeDates`.
- **4 First-Class Job Kinds:**
  - `cmd`: Non-blocking detached OS runner writing PID, atomic exit-code sentinel, and per-run dated log (`<jobId>_YYYY.MM.DD_HHMMSS_<runId>.log` — directly compatible with `blib/hk` custom `dirs` retention), polled asynchronously with process-tree timeout termination (`taskkill /T /F` on Windows) and orphan detection.
  - `bus`: Publishes a `.bus.sendTweet` message on `topic`.
  - `ipc`: Invokes `fn` on a peer process resolved dynamically from `.self.process` via `.hopen`.
  - `qfn`: Invokes an in-process Q callback registered via `.sched.registerJob[name; fn]`.
- **Event-Driven & Chained Execution:**
  - `afterJob`: Automatically triggers downstream jobs when an upstream job finishes with status `OK`.
  - `onBus`: Subscribes to bus topics (e.g. `.watch.alert`) with `busFilterCol`/`busFilterIn`/`busEventIn` filters and `busCooldownSec` throttling, plus `.sched.trigger` for explicit bus-triggered runs.
- **Reliability & Persistence:** Overlap guard (`skip` or `queue`), per-job retries (`maxRetries`, `retryDelaySec`), persisted `state.dat` (`paused`, `lastRun`, `lastFireSlot`, `lastStatus`, `failCount`), and misfire policy (`skip` default or opt-in `catchUp` within `misfireWindowSec`).
- **Opt-In Telemetry:** Publishes `sched_run` rows to `admin:tick` (auto-detected from schema or `publishTick: true`) and `.sched.event` on `bus`.

## Configuration (`plant/<plant>.json` `arg.sched`)

| Key | Default | Description |
| :--- | :--- | :--- |
| `pollInterval` | `"00:00:05"` | Scheduler poll & active-job harvest interval (`"00:00:00"` disables timer) |
| `jobsFile` | `""` | External JSON file path declaring jobs (supports `%root%`/`%dataDir%` templates) |
| `jobs` | `[]` | Inline job definitions (merged over `jobsFile` by `id`) |
| `stateFile` | `"%dataDir%/%env%/sched/state.dat"` | Binary state file persisting `paused`, `lastRun`, `lastFireSlot`, `lastStatus`, `failCount` |
| `logDir` | `"%dataDir%/%env%/sched/logs"` | Directory for dated per-run `cmd` logs (`<jobId>_YYYY.MM.DD_HHMMSS_<runId>.log`) |
| `runDir` | `"%dataDir%/%env%/sched/run"` | Scratch directory for transient wrapper scripts, PID, and exit-code sentinels |
| `runTable` | `"sched_run"` | Target table on `admin:tick` for execution audit rows |
| `publishTick` | auto (`sched_run` in schema) | Publish `sched_run` rows to `admin:tick` |
| `publishBus` | `true` | Broadcast `.sched.event` over the message bus |

## Public IPC API

- `.sched.summary[]` — Compact job/paused/running/queued/failed counts and metadata.
- `.sched.status[]` — All configured jobs joined with live state, last run status, and `nextDue`.
- `.sched.jobs[]` — Raw normalized job definitions table.
- `.sched.running[]` — Currently executing external jobs with `activeRunId`, `activePid`, `activeStart`, `activeLog`.
- `.sched.getRuns[n]` — Latest `n` execution audit records.
- `.sched.runNow[id; opts]` — Trigger a job immediately (optional context string or `` `ctx`trigger `` dict).
- `.sched.pause[id]` / `.sched.resume[id]` — Pause or resume a job (persisted to `state.dat`).
- `.sched.cancel[id]` — Terminate a running `cmd` job process tree and mark it `CANCELLED`.
- `.sched.reload[]` — Hot-reload `jobsFile` preserving paused flags, history, and running jobs.
- `.sched.registerJob[name; fn]` — Register a callback for `kind=`qfn` jobs.

## Behaviour Graphs

> Generated via `q btviz.q -mode blib -lib sched -q` (default `-plumbing hide`).

### `sched` (nodes=18, edges=17, roots=5, timers=2)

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
  n9[".sched.emit [iff]"]:::guarded
  n10[".sched.init"]:::normal
  n11[".sched.loop [iff, delay, catch]"]:::timer
  n12[".sched.onPc [iff]"]:::guarded
  n13[".sched.onPeerUp [iff]"]:::guarded
  n14[".sched.onTickUp [iff]"]:::guarded
  n15[".sched.onTrigger [catch]"]:::catchNode
  n16([".sched.trigger"]):::root
  n17([".watch.alert"]):::root
  n5 -->|"iff"| n6
  n2 -. "delay" .-> n3
  n3 -. "loop (delay)" .-> n3
  n3 -->|"iff"| n8
  n6 -->|"iff"| n8
  n4 --> n7
  n16 --> n15
  n0 --> n2
  n2 --> n10
  n8 -->|"iff"| n14
  n8 -->|"iff"| n13
  n4 -->|"iff"| n12
  n10 -. "delay" .-> n11
  n11 -. "loop (delay)" .-> n11
  n11 -->|"iff"| n9
  n15 -->|"iff"| n9
  n9 -. ".sched.event" .-> n1
  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d
  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210
  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a
  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52
  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c
  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d
  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c
```
