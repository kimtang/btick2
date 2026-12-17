# `remote` — Remote IPC Queries, Proxies & Call Tracing

`remote` (`qlib/remote/remote.q`) builds on `hopen` to provide synchronous/asynchronous remote query helpers, interactive `f)` / `s)` / `b)` evaluation languages, remote function proxying (`.remote.duplicate`, `.remote.fduplicate`), fixed-width output table parsing (`.remote.toTbl`), and function call tracing (`.remote.trace.*`).

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.remote.con` | Keyed connection table (`uid` -> `host`, `port`, `user`, `passwd`). |
| `.remote.add[x]` | Register a single connection dict or table of connections in `.remote.con` (filling default `host`, `user`, `passwd`). |
| `.remote.summary[uid]` | List all configured processes (or filter to `uid`). |
| `.remote.query[proc;q]` | Execute synchronous query on `proc` (or `` `self ``); returns `` `result`error`st`et`proc ``. |
| `.remote.async[proc;q]` | Send asynchronous message to `proc`; returns `` `result`error`st`et`proc ``. |
| `.remote.qthrow[proc;q]` | Execute synchronous query and return `result` directly (signaling on error). |
| `.remote.q[q]` / `.remote.a[q]` | Query `.f.proc` synchronously / asynchronously. |
| `.remote.toTbl[lines]` | Parse fixed-width column text output into a kdb+ table. |
| `.remote.duplicate` / `.remote.fduplicate` | Generate local proxy functions forwarding calls to `.f.proc` or a pinned `proc`. |
| `.remote.trace.*` | Wrap, record, inspect, summarize, and restore local/remote function call traces. |
| `.remote.retryCount` / `.remote.retrySleep` | Retry attempts (default `3`) and delay seconds (default `1`) when connecting on demand. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib remote test
q qtx.q -repo btick2 -lib remote coverage
```
