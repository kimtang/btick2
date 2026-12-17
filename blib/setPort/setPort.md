# `setPort` (blib) — Process Port Binding Plugin

`setPort` (`blib/setPort/setPort.q`) is a plant-process behaviour plugin attached to `.action.init` that binds the kdb+ listening port (`\p`) from `plant.json` configuration (`arg.setPort.port`) or selects a random available port with collision retry.

---

## Behaviours & API

| Symbol | Description |
| --- | --- |
| `` `.setPort.init.static `` | Triggered on `.action.init` when `setPort` is present in `allData`; validates and binds `setPort`port`. |
| `` `.setPort.init.random `` | Triggered on `.action.init` when `setPort` is absent; retries random ports up to 20 times, falling back to OS ephemeral `\p 0W`. |
| `.setPort.bind[port]` | Validate `port` in `0..65535` (signaling `` `.setPort.invalid_port `` otherwise) and bind `\p`. |
| `.setPort.bindRandom[]` | Bind a random free port and return `` enlist[`port]!enlist port ``. |
| `.setPort.summary[]` | Return current `\p` as a long. |

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib setPort test
q qtx.q -repo btick2 -root blib -lib setPort coverage
```
