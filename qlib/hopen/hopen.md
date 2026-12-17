# `hopen` — Managed IPC Connections & Reconnect Loop

`hopen` (`qlib/hopen/hopen.q`) maintains a registry of outgoing kdb+ IPC connections (`.hopen.con`), installs `.z.po`/`.z.pc`/`.z.pw` behaviour hooks, and provides an automatic timer-driven reconnect loop (`.hopen.loop`).

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.hopen.con` | Keyed connection table (`uid` -> `host`, `port`, `user`, `passwd`, `hdl`). Pre-seeded with `` `self `` on handle `0i`. |
| `.hopen.add[arg]` | Add one (dict) or more (table) connection specs (`uid`, `host`, `port`, optional `user`/`passwd` defaulting to `` ` ``/`""`). |
| `.hopen.connect[row]` | Attempt `hopen` with timeout (1000ms local, 2300ms remote), returning `row` with `hdl` set or `0ni`. |
| `.hopen.summary[]` | Return `.poc.con` (incoming/closed connection audit log). |
| `.hopen.host[ip]` | Fast host resolution (returns `.z.h` immediately for `.z.a`, safe `.Q.host` fallback for remote IPs). |

### Behaviour Hooks (`.bt.add`)

| Trigger / Action | Description |
| --- | --- |
| `` `.hopen.init `` | Starts `.hopen.loop` (clearing any duplicate pending loop timers first). |
| `` `.hopen.loop `` | Connects all disconnected (`null hdl`) rows in `.hopen.con` and triggers `` `.hopen.success `` for newly opened handles. |
| `` `.hopen.success `` | Downstream notification hook receiving `result` (table of newly connected rows). |
| `` `.hopen.remove.uid `` | Removes `uid` from `.hopen.con` and closes its handle if open (`hdl > 0i`). |
| `` `.hopen.po `` / `` `.hopen.pc `` / `` `.hopen.pw `` | Behaviour hooks dispatched from `.z.po`, `.z.pc`, and `.z.pw`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib hopen test
q qtx.q -repo btick2 -lib hopen coverage
```
