# `tp` — Lightweight On-the-Fly Pub/Sub Tickerplant

`tp` (`qlib/tp/tp.q`, `tp_server.q`, `user.q`) is a minimal, zero-config pub/sub tickerplant designed for quickly spinning up a local pub/sub server to test new features on the fly — completely independent of full `plant.json` / `pm2` / `blib/tick` deployments.

---

## Quick Start

```q
.import.require `tp

/ 1. Spawn a standalone local TP on port 5010
s:.tp.spawn 5010

/ 2. Subscribe & publish (from any q process)
h:hopen 5010
h (".u.sub"; `trade; `AAPL`MSFT)
h (".tp.pub"; `trade; ([]sym:`AAPL`GOOG; px:150 2800f))

/ 3. Stop when done
.tp.stop s
```

You can also start it directly from the shell:

```bat
q qlib/tp/tp_server.q -p 5010
```

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.tp.spawn[port]` | Spawn a background local TP on `port` (default `5010`) via `pm3`; returns `` `id`port`hdl ``. |
| `.tp.stop[infoOrId]` | Gracefully exit and clean up a TP spawned by `.tp.spawn`. |
| `.u.sub[topic;ssel]` / `.tp.sub[hdl;topic;ssel]` | Subscribe a handle to `topic` (`` ` `` for all topics) with symbol filter `ssel` (`` ` `` for all symbols). |
| `.u.unsub[topic]` / `.tp.unsub[hdl;topic]` | Unsubscribe a handle from `topic` (or all topics if `` ` ``). |
| `.tp.pub[topic;data]` | Publish `data` to active matching subscribers, applying `.tp.filter[data;ssel]` per subscriber. Safe no-op when there are 0 subscribers. |
| `.tp.filter[data;ssel]` | Filter a table with a `sym` column by `ssel` (pass-through for wildcard or non-table data). |
| `.tp.summary[]` | Return currently active subscriptions in `.tp.con`. |
| `.tp.clear[]` | Reset `.tp.con` to empty. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib tp test
q qtx.q -repo btick2 -lib tp coverage
```
