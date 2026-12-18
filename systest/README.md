# `systest/` — Multi-Process System Tests

`systest/` is a portable `btick2` repository dedicated to real multi-process integration/system tests that spawn full plant topologies via `pm2`/`action.q` and test end-to-end IPC behavior across live kdb+ processes.

## Running System Tests

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy Bypass -File .\scripts\test.ps1 -Mode systest
```

```bash
# Linux / macOS (Bash)
./scripts/test.sh --mode systest
```

Or run directly with `qtx.q` / `qpm`:

```bash
# Run all system tests (or a single scenario like test_bus)
q qtx.q -config systest/systest.json -repo systest test all
q qtx.q -config systest/systest.json -repo systest -lib test_bus test

# Inspect or validate systest plants via qpm
qpm -json systest/systest.json validate
qpm -json systest/systest.json info all
```

## Scenarios

| Plant | Test Suite | Coverage |
|---|---|---|
| [plant/test_bus.json](plant/test_bus.json) | [qlib/test_bus/test/001.q](qlib/test_bus/test/001.q) | 5 live processes (`ex1.bus`, `ex1.client1`, `ex1.client2`, `ex2.bus`, `ex2.client3`): single-env delivery, topic isolation, cross-env bus-to-bus routing, reconnect resilience, zero process errors |

## Interactive Debugging (Step-by-Step)

To spawn the live `test_bus` plant, poke processes manually, and step through assertions one by one in a `q)` REPL:

```q
/ 1. Start q from btick2/src and load systest config + test_bus without auto-running
\l qlib.q
.import.json:`$"systest/systest.json"
.import.init[]
.import.require `qtx
.qtx.autoRun:0b
\l systest/qlib/test_bus/test/001.q

/ 2. List steps and run ONLY .qtx.before (spawns all 5 live processes)
.qtx.steps `sys_bus1
.qtx.runBefore `sys_bus1

/ 3. Inspect live processes from q (or open another terminal and run: qpm -json systest/systest.json qcon ex1.bus)
.sbus.hdls
.sbus.hdls[`ex1.bus] ".bus.con"
.sbus.hdls[`ex1.client1] "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ping; `seq`msg!(1;\"manual_test\")))"
.sbus.hdls[`ex1.client2] ".bus_probe.msgs"

/ 4. Step through individual test assertions
.qtx.runStep `sys_bus1.busSystemFlow.1
.qtx.runStep `sys_bus1.busSystemFlow.2

/ 5. Tear down all 5 processes and clean systest/data/test_bus
.qtx.runAfter `sys_bus1
```

See [qlib/qtx/qtx.md](../qlib/qtx/qtx.md#how-to-interactive-step-by-step-debugging) for the full interactive debugging reference.

## Adding a New System Test (e.g. `test_tick`)

1. Add `systest/plant/test_tick.json` defining the target plant topology.
2. Add any test-only plugins under `systest/blib/`.
3. Add `systest/qlib/test_tick/{test_tick.q,test_tick.md,.dignore,test/001.q}` using `.systest.loadPlant`, `.systest.startPlant`, `.systest.waitAllIpc`, `.systest.waitUntil`, `.systest.checkNoErrors`, and `.systest.stopPlant`.
