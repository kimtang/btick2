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
