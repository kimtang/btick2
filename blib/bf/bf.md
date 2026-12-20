# `bf` (blib) — Historical HDB Backfill & Dynamic Table Plugin

`bf` (`blib/bf/bf.q`) implements a dedicated plant backfill process that maintains empty schema tables in memory, supports **on-the-fly dynamic table creation** (`define` → backfill → `accept` or `drop`), and exposes an external IPC/API backfill lifecycle (`register` → `push` → `commit` or `reject`). It supports all three HDB storage layouts:
- **`partition`**: generic kdb+ partition domain configured on the env (`"partition.s": "date" | "month" | "year" | "int"`, default `date`) → `%dataDir%/%env%/hdb/<partDir>/<table>/`.
- **`splay`**: unpartitioned splayed table at `%dataDir%/%env%/hdb/<table>/` (pass `` part: ` ``).
- **`flat`**: unpartitioned flat table file at `%dataDir%/%env%/hdb/<table>` (pass `` part: ` ``).

On commit, `bf` delegates to `.dbmaint.table.write`, clears memory, and publishes `.hdb.reload` onto `bus` so all `tick.hdb` instances reload automatically. On `.bf.accept`, `bf` writes a pretty-printed external schema JSON under `<root>/plant/<plant>/schemas/<env>/<tname>.json` and broadcasts `.tick.add.schema` over `bus` so live `tick.stream`, `tick.sub` (RDB), and `tick.replay` processes dynamically onboard the table without a plant restart.

---

## Dynamic Table Lifecycle (`static` / `pending` / `accepted`)

1. **Define (`pending`)**: `.bf.define[tname; schemaOrSample; opts]` validates/infers schema from either a schema dict (`column`, `tipe`, optional `rattr`/`hattr`/`storage`/`tick`/`rdb`/`hdb`/`replay`) or a typed sample/empty kdb+ table (`meta` inference). Re-defining is allowed while `pending` and unlocked; `static` and `accepted` tables are protected.
2. **Backfill & Inspect**: While `pending`, run `.bf.register` → `.bf.push` → `.bf.commit` across `partition`, `splay`, or `flat` layouts. HDB reloads automatically so you can inspect data before committing to the schema.
3. **Accept (`accepted`) or Drop (`dropped`)**:
   - `.bf.accept[tname]` (or dict `` `tname`writeJson`schemaDir!... ``) promotes the table to `accepted`, writes pretty-printed `<schemaDir>/<tname>.json` (auto-loaded on future restarts via `.plant.mergeExtSchemas` and validated by `qpm validate`), and broadcasts `.tick.add.schema` over `bus`.
   - `.bf.drop[tname; opts]` discards a `pending` table from `bf` in-memory (`deleteHdb: 0b` default; `deleteHdb: 1b` also removes its on-disk HDB artifacts and emits `.hdb.reload` with `action: `drop` so `hdb` unloads it).
- **Config guardrails** (`plant.json` `arg.bf`): `allowDynamic` defaults to `1b` (set `0b` to lock down strict envs); `schemaDir` overrides the default `<root>/plant/<plant>/schemas/<env>` JSON output path.

---

## Backfill Concurrency & Safety Model

- **One open job per table at a time** (per-table lock preventing concurrent writers from corrupting the same staging table or partition).
- **Write modes** (`opts` on `.bf.register`): `` `replace `` (default), `` `append `` (reads existing un-enumerated copy, merges, re-sorts by `hattr`, rewrites), and `` `newOnly `` (rejects if target already exists).
- **Safety guards**: validates table name, partition/layout, and columns/types on every `push` (tables, keyed tables, dicts, column lists), refuses 0-row commits unless `allowEmpty: 1b`, auto-rejects open jobs on client disconnect (`.hopen.pc`), marks jobs `failed` & unlocks on errors, prunes history at `.bf.maxJobs`, runs `.Q.chk` for partitioned writes, and archives the updated symfile under `%dataDir%/%env%/archive/`.

---

## Public API

| Function | Purpose |
| --- | --- |
| `.bf.summary[]` | Service summary (`hdb`, `env`, `partition`, `tables`, `pendingTables`, `allowDynamic`, `schemaDir`, `openJobs`, `totalJobs`) |
| `.bf.status[]` | Full `.bf.jobs` audit table |
| `.bf.tables[]` | Managed table inventory (`tname`, `storage`, `status`, `schemaFile`, `column`, `tipe`, `rattr`, `hattr`, `tick`, `rdb`, `hdb`, `replay`) |
| `.bf.define[tname;schemaOrSample;opts]` | Register (or re-define while `pending`) a dynamic table from a schema dict or sample kdb+ table |
| `.bf.accept[tnameOrDict]` | Promote a `pending` table to `accepted`, write `<schemaDir>/<tname>.json`, and broadcast `.tick.add.schema` on `bus` |
| `.bf.drop[tname;opts]` | Drop a `pending` table from `bf` (`deleteHdb: 1b` also deletes on-disk HDB data and reloads `hdb`) |
| `.bf.register[tname;part;opts]` | Open a backfill job (`part` coerced for `partition`, `` ` `` for `splay`/`flat`; `opts` = mode or dict with `mode`/`allowEmpty`) |
| `.bf.push[jobId;data]` | Validate and append a table, keyed table, dict, or column list into the job's staging table |
| `.bf.commit[jobId]` | Persist staged rows via `.dbmaint.table.write`, clear memory, and broadcast `.hdb.reload` |
| `.bf.reject[jobId;reason]` | Discard staged rows, clear memory, and mark job rejected |
| `.bf.abort[tname;reason]` | Force-reject the open job for `tname` to release its lock |

---

## Examples

```q
/ 1. Historical backfill on an existing partitioned table
job:h (`.bf.register; `trade; 2025.01m; `replace)
h (`.bf.push; job`jobId; ([]time:2#.z.P; sym:`AAPL`GOOG; price:150.5 2800.0; size:100 50))
h (`.bf.commit; job`jobId)

/ 2. Dynamic on-the-fly splayed table (define -> backfill -> inspect -> accept)
sample:([]runId:`r1`r2; ts:2#.z.P; score:0.85 0.92; note:("base";"v2"))
h (`.bf.define; `exp_ledger; sample; `storage`hattr`tick`rdb`replay!(`splay;"p***";0#`;0#`;0#`))
j:h (`.bf.register; `exp_ledger; `; `replace)
h (`.bf.push; j`jobId; sample)
h (`.bf.commit; j`jobId)
h (`.bf.accept; `exp_ledger)   / writes schemas/<env>/exp_ledger.json + broadcasts .tick.add.schema
```

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib bf test
q qtx.q -repo btick2 -root blib -lib bf coverage
```
