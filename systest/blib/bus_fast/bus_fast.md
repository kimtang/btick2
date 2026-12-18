# `bus_fast` — Fast Reconnect Plugin for System Tests

Sets `.hopen.loopDelay:00:00:00.5` so `hopen`/`bus` processes in `systest/` plants connect and reconnect within ~500ms instead of the production 7–14s jitter window.
