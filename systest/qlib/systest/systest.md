# `systest` — Multi-Process System Test Harness

Provides reusable helpers for spawning real `btick2` plant topologies via `pm2`/`action.q`, polling IPC and behaviour readiness with timeouts, verifying zero errors across all running processes, and guaranteeing clean teardown.
