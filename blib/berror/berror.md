# `berror` (blib) — Behaviour Error Collector Plugin

`berror` (`blib/berror/berror.q`, `server.q`, `client.q`) monitors `.bt.history` incrementally (advancing `.berror.seq` safely without `-0W` resets on quiet intervals) and streams new error rows over the `bus` plugin to `berror.server` (`upd[\`berror]`).

---

## Roles & Behaviours

- **`berror.client`**: Polls `.bt.history` for `seq > .berror.seq, not null error` and publishes batches via `.bus.sendTweet` on topic `` `.berror.receiveError ``.
- **`berror.server`**: Polls local `.bt.history` errors and receives remote `` `.berror.receiveError `` batches, forwarding normalized rows to `upd[\`berror]` when defined.

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib berror test
q qtx.q -repo btick2 -root blib -lib berror coverage
```
