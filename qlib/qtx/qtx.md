# qtx — Testing & Coverage Framework for btick2

`qtx` is the built-in unit testing, integration testing, and hybrid coverage framework for `btick2`.

## Components

| File | Purpose |
|---|---|
| `qlib/qtx/qtx.q` | Core test DSL, execution engine, assertion handlers, summary/failure reporting |
| `qlib/qtx/coverage.q` | Hybrid coverage tracker (dynamic namespace function wrapping + `.bt.history`/`.bt.repository` behaviour tracking) |
| `qlib/qtx/pool.q` | Persistent multi-process worker pool runner powered by `qlib/compute` + `qlib/pm3` (`-workers N`) |
| `qlib/qtx/watchTest.q` | File-watcher runner for interactive TDD (`watch` command) |
| `qlib/qtx/bootstrap.q` | Zero-dependency raw-`q` verifier that tests `qtx` independently |
| `qtx.q` *(repo root)* | CLI test runner entrypoint |

---

## CLI Usage

Run from `btick2/src` (with `QHOME`, `QLIC`, and `btick2` configured):

```bat
q qtx.q [-config default] [-repo all] [-root all] [-lib all] [-file all] [-tag all] ^
        [-isolate 0] [-workers 0] [-timeout 60] [-updateData 0] [-coverage 0] [-exit 1] [-port 0N] ^
        [info|test|coverage|debug|watch] [auid|all]
```

### Commands
- `info [auid|all]` — Discover and list matching tests without executing them.
- `test [auid|all]` — Execute matching tests, print summary + any load errors/failures, and exit `0` (all pass) or `1` (any failure or load error).
- `coverage [auid|all]` — Shorthand for `-coverage 1 test [auid|all]`. Prints test summary plus per-module function and `.bt` behaviour coverage.
- `debug <auid>` — Execute and populate the root namespace with the failing assertion's injected arguments via `.qtx.putArg`, keeping the session open on `-port` (default `8012`).
- `watch [auid|all]` — Watch library and test files for changes and re-run automatically.

### Key Options
| Flag | Default | Description |
|---|---|---|
| `-config` | `default` | Config JSON name in `%btick2Home%` (or `~/.config/btick2`) |
| `-repo` | `all` | Comma-separated repository filter (e.g. `btick2`) |
| `-root` | `all` | Comma-separated module root filter (`qlib`, `blib`, or `all`) |
| `-lib` | `all` | Comma-separated library filter (e.g. `qtx,datetime,os`) |
| `-file` | `all` | Comma-separated test file stem filter (e.g. `001`) |
| `-tag` | `all` | Comma-separated suite tag filter (default suite tag is `unit`) |
| `-isolate` | `0` | `1` runs each matching `(repo, root, lib, file)` in its own fresh `q` subprocess sequentially for full state/crash isolation |
| `-workers` | `0` | `> 0` runs matching test files concurrently across `N` persistent `qlib/compute` + `pm3` worker processes over IPC (returns structured results & coverage) |
| `-timeout` | `60` | Watchdog timeout in seconds for `-workers N` runs |
| `-updateData` | `0` | `1` creates or overwrites `.qtx.shouldData` golden snapshot files |
| `-coverage` | `0` | `1` instruments target namespaces and prints a hybrid coverage report |
| `-allowEmpty` | `0` | `0` exits `1` when zero tests match the filter (catches typos in CI); `1` allows zero matches to exit `0` |
| `-exit` | `1` | `1` exits after `info`/`test`/`coverage` with status `0` or `1`; `0` stays in REPL |
| `-port` | `0N` | Listening port when staying open (`debug`, `watch`, or `-exit 0`) |

### Common Examples

```bat
rem Discover tests for a library (instant, no execution)
q qtx.q -repo btick2 -lib qtx info

rem Run all tests for one library
q qtx.q -repo btick2 -lib datetime test all

rem Run a single assertion or suite by auid/uid
q qtx.q -repo btick2 -lib qtx test qtx1.assertions.1

rem Run tests with hybrid function + behaviour coverage
q qtx.q -repo btick2 -lib datetime coverage

rem Run multiple libraries in isolated subprocesses
q qtx.q -repo btick2 -lib qtx,datetime,os -isolate 1 test all

rem Run multiple libraries concurrently across a persistent worker pool (compute + pm3)
q qtx.q -repo btick2 -lib qtx,datetime,os -workers 2 test all
q qtx.q -repo btick2 -lib qtx,datetime,os -workers 2 coverage

rem Create/update golden snapshots for shouldData assertions
q qtx.q -repo btick2 -lib baum -updateData 1 test all

rem Run the standalone raw-q bootstrap verifier
q qlib/qtx/bootstrap.q
```

See [example/ex1.bat](example/ex1.bat) for a runnable Windows batch script.

---

## Writing Tests (v2 DSL)

Each library stores its tests in `qlib/<lib>/test/001.q` (or `blib/<lib>/test/001.q`).

```q
.qtx.testSuiter[`mylib1;`repo`lib`file!`btick2`mylib`001;"test mylib"]
  .qtx.before[{.bt.md[`loadResult] .import.module`mylib}]
  .qtx.after[{ / optional cleanup }]
  .qtx.argument[`x`y!10 20]
  .qtx.testCase[`basic;"basic operations"][
    .qtx.shouldTrue[`0;"loaded cleanly";{[loadResult] null loadResult`error}]
    .qtx.shouldEq[`1;"addition";30;{[x;y] x+y}]
    .qtx.shouldFail[`2;"throws on bad input";`type;{[x] x+`bad}]
    .qtx.should[`3;"produce arg for next test";{[x] .qtx.out[`z!enlist x*2;1b]}]
    .qtx.shouldEq[`4;"uses propagated arg";20;{[z] first z}]
    .qtx.skip[`5;"optional static skip reason"]
    .qtx.nil
    ]
  .qtx.nil
  ;
```

### Suite Registration: `testSuiter` vs `testSuite`
- `.qtx.testSuiter`: Registers the suite into `.qtx.con` and auto-executes it when `.qtx.autoRun` is `1b` (default in an interactive REPL). Under `qtx.q` CLI, `.qtx.autoRun` is set to `0b`, so `testSuiter` registers only (making `info` instant and preventing double execution in `test`).
- `.qtx.testSuite`: Registers into `.qtx.con` without executing.
- `.qtx.testSuite0` / `.qtx.execute0`: Pure non-mutating variants (useful when testing `qtx` internals without touching `.qtx.con` / `.qtx.res`).

### Assertions

| Assertion | Signature | Behaviour |
|---|---|---|
| `.qtx.shouldTrue` | `[uid;desc;fnc]` | Passes iff `fnc` returns boolean `1b`. Non-boolean returns error `wrong_type`. |
| `.qtx.shouldEq` | `[uid;desc;expected;fnc]` | Passes iff `expected ~ result` with no error. |
| `.qtx.shouldFail` | `[uid;desc;failMsg;fnc]` | Passes iff `fnc` throws an error matching `failMsg` (exact symbol, `"wildcard*"` string, or `` ` `` for any error). |
| `.qtx.should` | `[uid;desc;fnc]` | Expects `.qtx.out[ret;pass]` (`return`/`test` dict). When `pass` is `1b` and `ret` is a dict, `ret` merges into injected args for subsequent assertions in the test case. |
| `.qtx.shouldData` | `[uid;desc;dataPath;fnc]` | Compares `fnc` output against a single-file `-8!`/`-9!` binary snapshot at `dataPath`. Fails with `missing_data` if absent unless `.qtx.updateData` is `1b` (`-updateData 1`). |
| `.qtx.skip` | `[uid;desc]` | Unconditionally marks the assertion `status=`skip` (excluded from `pass_ratio`). |
| `.qtx.skipNow` | `[reason]` | Call inside any assertion body (e.g. `if[not hasPykx; .qtx.skipNow"pykx unavailable"]`) to skip dynamically at runtime. |

### Hooks & Argument Precedence
Arguments merge in order (later overrides earlier):
1. Suite `.qtx.argument`
2. Suite `.qtx.before` (if returning a dict)
3. Test case `.qtx.argument` (scoped to that test case only; does not leak to sibling test cases)
4. Test case `.qtx.before` (if returning a dict)
5. Passing `.qtx.should` return dicts (within the test case)

---

## Coverage Tracking

`qlib/qtx/coverage.q` measures both:
- **Function coverage (`fn_total`, `fn_hit`, `fn_pct`)**: Wraps callable functions (`100h` lambdas and `104h` projections) in `.<lib>.*` while preserving arity and parameter names, automatically re-instruments if a `before` hook reloads the module via `.import.module`, and restores all originals unconditionally after execution.
- **Behaviour coverage (`bt_total`, `bt_hit`, `bt_pct`)**: Compares registered `.bt.repository` behaviours (`mode=`behaviour`) matching `.<lib>.*` against actions executed in `.bt.history` during the test run.
- **`uncovered`**: Lists any unhit functions and unhit `.bt` behaviours.

---

## Interactive Debugging & Inline Docs

```q
\l qlib.q
.import.module`qtx

.doc.summary`qtx                 / list inline d) docs for all qtx functions
.doc.example`.qtx.shouldEq       / show usage example for a function

.qtx.rsummary[]                  / summary table across runs
.qtx.shortReport[]               / single-row totals (cnt, pass, fail, skip, ratio, dtime)
.qtx.failures[]                  / detailed table of failed/errored assertions
.qtx.loadErrors                  / any test files that failed to load
.qtx.putArg`qtx1.assertions.0    / load injected args into root namespace for debugging
```

## How-To: Interactive Step-by-Step Debugging

Every `qtx` test file (both unit tests and `systest/` multi-process suites) can be loaded without auto-running and stepped through interactively in a `q)` session:

```q
/ 1. Load qtx with autoRun disabled, then load the test file
\l qlib.q
.import.require `qtx
.qtx.autoRun:0b
\l qlib/plant/test/001.q         / registers suite into .qtx.con without running it

/ 2. Inspect all steps in the suite
.qtx.steps `plant1

/ 3. Run ONLY .qtx.before (caches injected args in .qtx.dbgArg[`plant1])
.qtx.runBefore `plant1

/ 4. Run individual assertions one by one (or run ad-hoc expressions in q)
.qtx.runStep `plant1.plantCore.2
.qtx.runStep `plant1.plantExtendsAndMulti.0

/ 5. Run ONLY .qtx.after to clean up temp files / spawned processes
.qtx.runAfter `plant1
```

| Helper | Purpose |
|---|---|
| `.qtx.steps[uid]` | List `idx`, `auid`, `mode`, `desc0` for all steps in suite `uid` |
| `.qtx.runBefore[uid]` | Execute `.qtx.before` only and cache returned args in `.qtx.dbgArg[uid]` |
| `.qtx.runStep[auid]` | Execute a single assertion body using cached `.qtx.dbgArg` |
| `.qtx.runAfter[uid]` | Execute `.qtx.after` only and clear `.qtx.dbgArg[uid]` |
| `.qtx.putArg[auid]` | Copy injected argument values from the last run into the root namespace |
