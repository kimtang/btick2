# `os` — Filesystem Tree & Recursive Deletion

`os` (`qlib/os/os.q`) provides cross-platform filesystem tree traversal (with optional depth limit and wildcard ignore patterns) and safe recursive directory deletion.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.os.tree` | `[path]` | Recursively list all files and directories under `path` (`sym`, `parent`, `child`, `fullPath`). Returns an empty table if `path` does not exist. |
| `.os.treeIgnore` | `[ignore;path]` | Same as `.os.tree`, excluding any `fullPath` matching wildcard pattern(s) in `ignore` (symbol, symbol list, string, or string list). |
| `.os.treen` | `[n;path]` | List files and directories under `path` up to depth `n`. |
| `.os.treeIgnoren` | `[ignore;n;path]` | Bounded-depth traversal with ignore patterns. |
| `.os.hdel` | `[path]` | Recursively delete a file or directory tree (children first). Safe no-op (`0#\``) if `path` does not exist. |

All functions accept strings (with `/` or `\` separators), plain symbols, or `hsym` file symbols.

---

## Examples

```q
.import.require `os

.os.tree `:.
.os.treen[2] .self.btick2
.os.treeIgnore[("*/test*";"*/.git*")] .self.btick2
.os.hdel "/tmp/scratch_dir"
```

---

## Testing

```bat
q qtx.q -repo btick2 -lib os test
q qtx.q -repo btick2 -lib os coverage
```
