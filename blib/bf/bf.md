# `bf` (blib) — Historical HDB Backfill Process Plugin

`bf` (`blib/bf/bf.q`) implements a dedicated plant backfill process that keeps empty schema tables in memory and exposes an external IPC/API lifecycle (`register` → `push` → `commit` or `reject`). It supports any kdb+ HDB partition domain configured on the environment (`"partition.s": "date" | "month" | "year" | "int"`, defaulting to `date`). On commit, it delegates to `.dbmaint.part.write` to write compressed, `hattr`-sorted partitions into `%dataDir%/%env%/hdb/<partDir>/<table>/`, clears memory, and publishes `.hdb.reload` onto the `bus` so all `tick.hdb` instances reload automatically.

---

## Lifecycle & Concurrency Model

- **One open job per table at a time** (per-table lock preventing concurrent writers from corrupting the same in-memory table or partition).
- **Write modes** (`opts` on `.bf.register`):
  - `` `replace `` (default): overwrites the target `(date, tname)` partition in HDB.
  - `` `append ``: reads the existing on-disk partition, un-enumerates symbols, merges with staged rows, re-sorts by `hattr`, and rewrites.
  - `` `newOnly ``: rejects registration/commit if the `(date, tname)` partition already exists on disk.
- **Safety guards**: validates table name, date type, schema columns/types on every `push` (tables, keyed tables, dicts, column lists), refuses 0-row commits unless `allowEmpty:1b`, auto-rejects open jobs if an IPC client disconnects (`.hopen.pc`), marks jobs `failed` & unlocks on write/read errors, prunes closed audit history at `.bf.maxJobs`, runs `.Q.chk` to keep multi-table HDB partitions consistent, and archives the updated symfile under `%dataDir%/%env%/archive/<date>/`.

---

## Public API

| Function | Purpose |
| --- | --- |
| `.bf.summary[]` | Return backfill service summary (`hdb`, `env`, `partition`, `tables`, `openJobs`, `totalJobs`) |
| `.bf.status[]` | Return the full `.bf.jobs` audit table |
| `.bf.register[tname;part;opts]` | Open a backfill job for `(tname; part)` coerced to the env partition domain (`date`/`month`/`year`/`int`) with `opts` (`()!()`, mode symbol, or dict with `mode`/`allowEmpty`) |
| `.bf.push[jobId;data]` | Validate and append a table, dict, or column list into the job's in-memory table |
| `.bf.commit[jobId]` | Persist staged rows to HDB, clear memory, and broadcast `.hdb.reload` via `bus` |
| `.bf.reject[jobId;reason]` | Discard staged rows, clear memory, and mark the job rejected (no disk write, no reload) |
| `.bf.abort[tname;reason]` | Force-reject the currently open job for a table name to release its lock and clear memory |

---

## Example

```q
/ From an external q client connected to backfill (e.g. via hopen)
job:h (`.bf.register; `trade; 2025.01.10; `replace)
h (`.bf.push; job`jobId; ([]time:2#.z.P; sym:`AAPL`GOOG; price:150.5 2800.0; size:100 50))
h (`.bf.commit; job`jobId)
```

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib bf test
q qtx.q -repo btick2 -root blib -lib bf coverage
```
