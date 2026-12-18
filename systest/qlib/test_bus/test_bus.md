# `test_bus` — Distributed `blib/bus` System Test

Spawns all 5 plant processes defined in [plant/test_bus.json](../../plant/test_bus.json) (`ex1.bus`, `ex1.client1`, `ex1.client2`, `ex2.bus`, `ex2.client3`) via `pm2`/`action.q` and verifies:

1. Single-env tweet delivery (`ex1.client1` → `ex1.bus` → `ex1.client2`) + zero runtime/load errors across all 5 processes.
2. Topic isolation (unsubscribed `.systest.ignored` tweets are not delivered to `ex1.client2` or `ex2.client3`).
3. Cross-env server-to-server routing (`ex1.client1` → `ex1.bus` → `ex2.bus` → `ex2.client3`).
4. Reconnect resilience (stop & restart `ex1.client2` via `pm2`, confirm `.bus.pc` clears handle, wait for auto-reconnect handshake, verify subsequent tweets arrive).
