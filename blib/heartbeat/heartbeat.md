# `heartbeat` (blib) — Process Heartbeat & Memory Telemetry Plugin

`heartbeat` (`blib/heartbeat/heartbeat.q`, `server.q`, `client.q`) periodically emits process telemetry (`date`, `time`, `sym`, `pid`, plus `.Q.w[]` memory metrics) over the `bus` plugin to a central `heartbeat.server` receiver (`upd[\`heartbeat]`).

---

## Roles & Behaviours

- **`heartbeat.client`**: On `.bus.client.con.success` / `.bus.server.init`, schedules `.heartbeat.sendHeartbeat` every `.heartbeat.sendTime` (default `2s`) and publishes heartbeats via `.bus.sendTweet` on topic `` `.heartbeat.receiveHeartBeat ``.
- **`heartbeat.server`**: Emits local heartbeats and handles `` `.heartbeat.receiveHeartBeat `` by normalizing `payload` and invoking `upd[\`heartbeat]` if defined.

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib heartbeat test
q qtx.q -repo btick2 -root blib -lib heartbeat coverage
```
