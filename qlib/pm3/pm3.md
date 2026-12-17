# `pm3` — Lightweight Cross-Platform Process Manager

`pm3` (`qlib/pm3/pm3.q`, `pm3_win.q`, `pm3_lin.q`) spawns, lists, and terminates background `q` child processes across Windows (`PowerShell`/`Get-CimInstance`/`Stop-Process`) and Linux/macOS (`nohup`/`ps`/`kill`), tagged with a unique session ID (`.pm3.id`).

Used internally by `compute`, `pm2`, `tp`, and `qtx/pool.q`.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.pm3.init` | `[]` | Generate a fresh unique `.pm3.id` (`pm3_<pid>_<ns>`). |
| `.pm3.start` | `[id;file;sysArg;args2]` | Spawn a detached background `q` process tagged with `.pm3.id` and worker `id`. |
| `.pm3.start0` | `[pid;id;file;sysArg;args2]` | Spawn with explicit session tag `pid`. |
| `.pm3.summary` | `[filter]` | List running `q` processes (`[]`: all q procs; `` ` ``: current `.pm3.id`; symbol: cmd match; `` `all ``: all OS procs). |
| `.pm3.kill` | `[target]` | Terminate processes by OS PID (long/list), worker id(s) (symbol/list), or `` `all `` (all processes for current `.pm3.id`). |
| `.pm3.fmtArg` / `.pm3.fmtArgs` | `[k;v]` / `[dict]` | Format CLI flags without kdb+ type suffixes (`i`, backticks). |
| `.pm3.parseWinCsv` / `.pm3.parsePs` | `[lines]` | Pure output parsers for Windows CIM CSV and POSIX `ps -eo pid=,comm=,args=`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib pm3 test
q qtx.q -repo btick2 -lib pm3 coverage
```
