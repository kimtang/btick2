# `test_monitor` — Monitoring & Telemetry System Test (`berror` + `heartbeat`)

Spawns 4 live plant processes defined in [plant/test_monitor.json](../../plant/test_monitor.json) (`dev.bus`, `dev.tick`, `dev.rdb`, `dev.worker`) via `pm2`/`action.q` and verifies:

1. Startup, bus handshakes, and `rdb` subscription to `tick` for `heartbeat` and `berror` schemas.
2. Live `heartbeat` telemetry emitted by all 4 processes (`bus`, `tick`, `rdb`, `worker`) flows over `bus` → `tick` (`heartbeat.server`) → `rdb` `heartbeat` table with valid `pid` and memory stats.
3. Remote error forwarding: triggering a failing `.bt.action` on `worker` flows via `berror.client` → `bus` → `berror.server` (`tick`) → `upd[\`berror]` → lands in `rdb` `berror` table with matching `uid`, `action`, and `error`.
4. Local error forwarding: triggering a failing `.bt.action` directly on `tick` (`berror.server`) also flows via `upd[\`berror]` → lands in `rdb` `berror` table with matching `uid`, `action`, and `error`.
