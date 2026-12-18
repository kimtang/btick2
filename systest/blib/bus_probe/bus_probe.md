# `bus_probe` — Message Bus Subscriber Probe Plugin

Used by `systest/plant/test_bus.json` subscriber processes (`client2`, `client3`). Registers the `.systest.ping` behaviour before `bus.client` initializes so `.bus.topic` automatically advertises `.systest.ping` during the bus handshake, and records all received payloads in `.bus_probe.msgs`.
