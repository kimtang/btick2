# `dbmaint` — HDB Maintenance & File Utilities

`dbmaint` (`qlib/dbmaint/dbmaint.q`) provides on-disk kdb+ table persistence and re-sorting across four storage layouts (`partition`, `splay`, `flat`, `par`), alongside Unix-style file helpers (`ls`, `touch`, `mkdir`, `cp`, `rm`, `head`, `tail`).

---

## API Reference

### HDB Persistence & Sorting

| Function | Signature | Description |
| --- | --- | --- |
| `.dbmaint.save` | `[arg;data]` | Enumerate (`symFile`), sort (`partAttrCol`, `sortCol`), apply `` `p# ``, compress (`gz`, default `17 1 0`), and save `data` in `` `partition ``, `` `splay ``, `` `flat ``, or `` `par `` layout. Calling with non-dict returns an example `arg` template. |
| `.dbmaint.sortOnly` | `[arg;partTbl]` | Re-sort and re-apply `` `p# `` to existing on-disk data for the partitions specified in `partTbl`. |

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
