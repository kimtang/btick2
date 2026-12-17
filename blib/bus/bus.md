# `bus` (blib) — Plant Message Bus (`bus.server` & `bus.client`)

`bus` (`blib/bus/bus.q`, `server.q`, `client.q`) provides an asynchronous topic-based publish/subscribe message bus between plant processes using `.bt` behaviours over `hopen` IPC.

---

## Architecture

- **`bus.server`**: Discovers peer `bus.server` processes (in other envs) and local `bus.client` processes from `.self.process`, accepts handshakes (`` `.bus.server.con.handshake ``) carrying each client's subscribed behaviour topics, and fans out incoming `tcon` batches to matching subscribers.
- **`bus.client`**: Connects to the environment's `bus.server`, advertises its registered `.bt` behaviour symbols as subscribed topics, buffers outgoing `.bus.sendTweet` messages in `.bus.tcon`, flushes every 500ms via `.bus.publishBulk` (re-queuing if the send fails), and dispatches incoming `.bus.receiveTweet` batches into `.bt.action`.

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib bus test
q qtx.q -repo btick2 -root blib -lib bus coverage
```
