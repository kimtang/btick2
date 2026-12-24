# `dbmaint` — HDB Maintenance & File Utilities

`dbmaint` (`qlib/dbmaint/dbmaint.q`) provides on-disk kdb+ table persistence and re-sorting across four storage layouts (`partition`, `splay`, `flat`, `par`), alongside Unix-style file helpers (`ls`, `touch`, `mkdir`, `cp`, `rm`, `head`, `tail`).

---

## API Reference

### HDB Persistence & Sorting

| Function | Signature | Description |
| --- | --- | --- |
| `.dbmaint.save` | `[arg;data]` | Enumerate (`symFile`), sort (`partAttrCol`, `sortCol`), apply `` `p# ``, compress (`gz`, default `17 1 0`), and save `data` in `` `partition ``, `` `splay ``, `` `flat ``, or `` `par `` layout (supports `date`, `month`, `year`, `int` partition dirs). Calling with non-dict returns an example `arg` template. |
| `.dbmaint.sortOnly` | `[arg;partTbl]` | Re-sort and re-apply `` `p# `` to existing on-disk data for the partitions specified in `partTbl`. |

### Generic Partition Helpers (`.dbmaint.part.*`)

| Function | Signature | Description |
| --- | --- | --- |
| `.dbmaint.part.valid` | `[ptype]` | Check if `ptype` is a supported partition domain (`` `date ``, `` `month ``, `` `year ``, `` `int ``). |
| `.dbmaint.part.cast` | `[ptype;val]` | Coerce and validate `val` into native kdb+ partition type (`date`/`-14h`, `month`/`-13h`, `year`/`-7h`, `int`/`-7h`). |
| `.dbmaint.part.dirName` | `[ptype;val]` | Format partition directory name (`2026.12.19`, `2026.12`, `2026`, `42`). |
| `.dbmaint.part.today` | `[ptype]` | Return current calendar partition value for `ptype` (`0nj` for `` `int ``). |
| `.dbmaint.part.path` | `[hdbDir;ptype;val;tname]` | Build `:<hdbDir>/<dirName>/<tname>` path. |
| `.dbmaint.part.read` | `[hdbDir;ptype;val;tname;cs;symVec]` | Read partition columns into memory with safe un-enumeration & copy. |
| `.dbmaint.part.write` | `[arg;tbl]` | Write (`replace` or `append`) a generic HDB partition with sorting, enumeration, compression, optional archive, Windows retry on `sym`, and `.Q.chk`. |
| `.dbmaint.part.writeFromSplay` | `[arg;srcDir;srcSym]` | Stream-write an HDB partition directly from a single staging splay column-by-column with low-RAM 2-pass stable `iasc` and per-column `.Q.gc[]`. |
| `.dbmaint.part.listChunks` / `readChunks` / `writeFromChunks` | `[stageDateDir;tname]` / `[srcDirs;cs;srcSym]` / `[arg;srcDirs;srcSym]` | List numerically sorted immutable `int` staging chunks (`0/`, `1/`, ...), read/concat across chunks, and stream-merge multi-chunk staging into an HDB partition column-by-column with per-column `.Q.gc[]`. |
| `.dbmaint.table.splayWrite` | `[arg;tbl]` | Write (`replace` or `append`) an unpartitioned splayed table at `<hdbDir>/<tname>/` with sorting, enumeration, compression, and optional archive. |
| `.dbmaint.table.flatWrite` | `[arg;tbl]` | Write (`replace` or `append`) an unpartitioned flat table file at `<hdbDir>/<tname>` with sorting, enumeration, compression, and optional archive. |
| `.dbmaint.table.write` | `[arg;tbl]` | Unified HDB writer dispatching on `arg`storage` (`` `partition ``, `` `splay ``, or `` `flat ``). |
| `.dbmaint.table.rm` | `[hdbDir;storage;ptype;tname]` | Remove on-disk HDB artifacts for a single table across `partition` (all partition dirs, ignoring splayed tables), `splay`, or `flat`. |

### Schema Evolution (`.dbmaint.type.*`, `.dbmaint.mem.*`, `.dbmaint.table.*`, `.dbmaint.col.*`)

| Function | Signature | Description |
| --- | --- | --- |
| `.dbmaint.type.nullVal` / `inferCol` / `safeWiden` / `castCol` | `[tc]` / `[v]` / `[src;dst]` / `[src;dst;vec;opts]` | Smart kdb+ type/null/widening/casting engine supporting `$`, string parsing, `symFile` un-enum, custom `fn`, overflow checks, and `onError` (`` `fail `` / `` `null `` / `` `default ``). |
| `.dbmaint.mem.alter` | `[tbl;ops;opts]` | Apply an ordered list of schema-evolution ops to an in-memory table + schema metadata dict. |
| `.dbmaint.table.inspect` | `[arg]` | Inspect actual on-disk HDB schema across `partition`, `splay`, or `flat`, detecting cross-partition drift and row counts. |
| `.dbmaint.table.alter` | `[arg;ops;opts]` | Atomic batch schema-evolution engine across `partition`, `splay`, or `flat` with Phase 1 pre-flight validation, Phase 2 staging backup/rollback (`.dbmaint_bak`), `dryRun`, Windows retry/backoff, and O(touched cols) fast path. |
| `.dbmaint.table.convertStorage` | `[arg;targetStorage;opts]` | Convert on-disk table layout between `` `flat ``, `` `splay ``, and `` `partition `` (`keepPartCol`, `partCol`, `partVal`) with pre-flight & rollback. |
| `.dbmaint.col.add` / `drop` / `rename` / `cast` / `fn` / `copy` / `fill` / `setAttr` / `reorder` | `[arg;...]` | Ergonomic single-op column migration wrappers delegating to `.dbmaint.table.alter`. |

### File Helpers

| Function | Signature | Description |
| --- | --- | --- |
| `.dbmaint.ls` / `.dbmaint.ls0` | `[path]` / `[path;depth]` | List files & directories with `mode` (`` `file `` or `` `folder ``). |
| `.dbmaint.touch` | `[path]` | Create an empty file (creating parent directories automatically). |
| `.dbmaint.mkdir` | `[path]` | Create a directory tree. |
| `.dbmaint.cp` | `[from;to]` | Copy file bytes from `from` to `to`. |
| `.dbmaint.rm` | `[path]` | Recursively delete file or directory (safe no-op if missing). |
| `.dbmaint.head` / `.dbmaint.head0` | `[path]` / `[path;n]` | Read first 10 / `n` lines of a text file. |
| `.dbmaint.tail` / `.dbmaint.tail0` | `[path]` / `[path;n]` | Read last 10 / `n` lines of a text file. |
| `.dbmaint.summary` | `[]` | Return list of public functions in `.dbmaint`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib dbmaint test
q qtx.q -repo btick2 -lib dbmaint coverage
```
