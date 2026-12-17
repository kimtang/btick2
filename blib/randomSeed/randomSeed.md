# `randomSeed` (blib) — Process Random Seed Plugin

`randomSeed` (`blib/randomSeed/randomSeed.q`) is a plant-process behaviour plugin attached to `.action.init` that sets the kdb+ random seed (`\S`), delegating to `.util.randomSeed` and `.util.setSeed`.

---

## Behaviours & API

| Symbol | Description |
| --- | --- |
| `` `.randomSeed.init.static `` | Triggered on `.action.init` when `randomSeed` is present in `allData`; validates numeric `randomSeed`seed` and applies `.util.setSeed`. |
| `` `.randomSeed.init.random `` | Triggered on `.action.init` when `randomSeed` is absent; delegates to `.util.randomSeed \`reset`. |
| `.randomSeed.summary[]` | Return the current `\S` seed. |

---

## Testing

```bat
q qtx.q -repo btick2 -root blib -lib randomSeed test
q qtx.q -repo btick2 -root blib -lib randomSeed coverage
```
