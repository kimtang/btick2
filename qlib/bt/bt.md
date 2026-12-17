# `bt` — Behaviour Tag Engine, String Formatting & Timers

`bt` (`qlib/bt/bt.q`) is the core runtime engine of `btick2`. It provides:

1. **Behaviour graph execution** (`.bt.add`, `.bt.action`, `.bt.actionThrow`, `.bt.addIff`, `.bt.addCatch`, `.bt.addDelay`, `.bt.remove`, `.bt.rem`) — composable, event-driven action pipelines with automatic parameter injection by name.
2. **String formatting** (`.bt.print`, `.bt.printf`, `.bt.md`) — named (`%key%`) and positional (`%0`, `%1`) template interpolation with `%%` escaping.
3. **Timer scheduling** (`.bt.scheduleAt`, `.bt.scheduleIn`, `.bt.ts`, `.bt.tme`, `.bt.clearTme`, `.bt.clearAllTme`) — managed `.z.ts` timer queue with per-task error isolation and bounded retention.
4. **Execution history & debugging** (`.bt.history`, `.bt.errors`, `.bt.clearHistory`, `.bt.putAction`, `.bt.putArg`, `.bt.putResult`).

`bt.q` is loaded automatically during bootstrap by `qlib.q` right after `self.q` and `doc.q`. Set `.bt.noTimer:1b` before loading `qlib.q` if you do not want `bt.q` to enable `\t 300`.

---

## Core Concepts

### Behaviour Graph & Parameter Injection

Every behaviour is identified by a symbol (e.g. `` `.demo.step1 ``) and stored in `.bt.repository` with up to four modes:

| Mode | Registration | Purpose |
| --- | --- | --- |
| `` `behaviour `` | `.bt.add[trigger;sym;fn]` / `.bt.addBehaviour[sym;fn]` | Main action function; returning a dictionary merges its keys into `allData`. |
| `` `iff `` | `.bt.addIff[sym;fn]` | Boolean guard predicate. Behaviour only runs when it returns `1b`. Non-boolean returns fail with `` `wrong_type ``. |
| `` `catch `` | `.bt.addCatch[sym;fn]` | Error handler invoked with `error` (symbol) plus `allData` keys when `behaviour` throws. Default re-throws (`.bt.throw_error`). |
| `` `delay `` | `.bt.addDelay[sym;fn]` | Returns `` `tipe`time!(`noDelay;0np) ``, `` `tipe`time!(`in;00:00:01) ``, or `` `tipe`time!(`at;.z.P+...) `` to defer downstream triggers onto `.bt.tme`. |

When `.bt.action[sym;allData]` executes a function, `.bt.getArg` inspects its parameter names and injects matching keys from `allData`:
- Any parameter named `allData` receives the full argument dictionary.
- Every key `k` is also exposed as `k0` (e.g. `proc0` for `proc`) to avoid shadowing q reserved words or local variables.
- If a behaviour returns a dictionary (`99h`), its keys are merged into `allData` before triggering downstream behaviours attached to `sym` in `.bt.behaviours`.

---

## API Reference

### Behaviour Registration & Execution

| Function | Signature | Description |
| --- | --- | --- |
| `.bt.add` | `[trigger;sym;fn]` | Register behaviour `fn` under `sym` and attach it to one or more triggers (use `` ` `` for a root action). |
| `.bt.addOnlyBehaviour` | `[trigger;sym]` | Attach an already-registered `sym` to additional trigger(s). |
| `.bt.addBehaviour` | `[sym;fn]` | Register or replace the `` `behaviour `` function for `sym`. |
| `.bt.addIff` | `[sym;fn]` | Register a boolean guard predicate for `sym`. |
| `.bt.addCatch` | `[sym;fn]` | Register a catch handler for `sym`. |
| `.bt.addDelay` | `[sym;fn]` | Register a delay function for `sym`. |
| `.bt.action` | `[sym;allData]` | Run `sym` and downstream triggers; errors are caught and recorded in `.bt.history`. |
| `.bt.actionThrow` | `[sym;allData]` | Same as `.bt.action`, but re-signals errors from `iff` or `behaviour`/`catch`. |
| `.bt.remove` | `[sym]` | Remove one or more behaviour symbols from `.bt.behaviours` and `.bt.repository`. |
| `.bt.rem` | `[trigger;sym]` | Remove a single `(trigger;sym)` link from `.bt.behaviours`. |
| `.bt.getArg` | `[fn]` | Return unbound parameter names of a lambda, projection, or function symbol. |
| `.bt.execute` | `[fn;argDict]` | Call `fn` directly with named arguments injected from `argDict`. |

### String Formatting & Utilities

| Function | Signature | Description |
| --- | --- | --- |
| `.bt.print` | `[tmpl;arg]` | Format `tmpl` with named `%key%` (when `arg` is a dictionary) or positional `%0`, `%1` placeholders. `%%` renders a literal `%`. |
| `.bt.md` | `[k;v]` | Build a single-entry dictionary `` (`,k)!({};v) `` that preserves general list value types. |
| `.bt.stdOut` | `[level;msg]` | Print `LEVEL|TIME|msg` to stdout (`level`: `` `info ``, `` `warn ``, `` `error ``, or custom symbol). |
| `.bt.stdOut0` | `[level;lib;msg]` | Print `LEVEL|TIME|lib|msg` to stdout. |
| `.bt.guid0` / `.bt.guid1` | `[n]` / `[]` | Generate `n` random GUIDs or a single GUID. |

### Timers

| Function | Signature | Description |
| --- | --- | --- |
| `.bt.scheduleAt` | `[fn;arg;ts]` | Schedule `fn . arg` at timestamp `ts`; returns monotonic timer `id`. |
| `.bt.scheduleIn` | `[fn;arg;dur]` | Schedule `fn . arg` at `.z.P + dur`; returns monotonic timer `id`. |
| `.bt.ts` | `[x]` | Run due timers (or, if `x` is a symbol, immediately run pending timers whose first arg matches `x`). |
| `.bt.clearTme` | `[]` | Drop completed rows from `.bt.tme` while keeping pending timers. |
| `.bt.clearAllTme` | `[]` | Clear all rows from `.bt.tme`. |
| `.bt.maxTme` | `long` | Maximum rows retained in `.bt.tme` (default `10000`; pending timers are never pruned). |

### History, Tracing & Debugging

| Function | Signature | Description |
| --- | --- | --- |
| `.bt.history` | table | Execution log (`action`, `mode`, `time`, `etime`, `seq`, `eseq`, `result`, `arg`, `error`). |
| `.bt.maxHistory` | `long` | Maximum rows retained in `.bt.history` (default `10000`; `0` disables pruning). |
| `.bt.clearHistory` | `[]` | Clear `.bt.history` while keeping its schema intact. |
| `.bt.errors` | `[]` | Select rows from `.bt.history` where `error` is non-null. |
| `.bt.putAction` | `[sym]` | Restore arguments from the latest execution of `sym` into the root namespace. |
| `.bt.putArg` | `[seq]` | Restore arguments from `.bt.history` sequence `seq` into the root namespace. |
| `.bt.putResult` | `[seq]` | Restore result dictionary keys from sequence `seq` into the root namespace. |
| `.bt.trace` | `trace0`/`trace1`/`trace2` | Configurable trace recorder (full / omit result / omit result & arg). |
| `.bt.outputTrace` | `outputTrace0`/`1`/`2` | Configurable stdout trace printer (filtered by `.bt.showTrace` in `outputTrace0`). |

---

## Examples

```q
/ 1. Chained behaviours with guard and catch
.bt.add[`;`.demo.parse]{[raw] .bt.md[`n] "J"$raw}
.bt.addIff[`.demo.double]{[n] not null n}
.bt.add[`.demo.parse;`.demo.double]{[n] .bt.md[`out] n*2}
.bt.action[`.demo.parse] .bt.md[`raw] "21"
/ -> (`raw`n`out!("21";21;42))

/ 2. Formatting
.bt.print["%host%:%port% (100%%)"] `host`port!(`localhost;5000)
/ -> "localhost:5000 (100%)"

/ 3. Delayed trigger & timer tick
.bt.addDelay[`.demo.later]{`tipe`time!(`in;00:00:05)}
.bt.add[`.demo.parse;`.demo.later]{[n] .bt.md[`done] 1b}
.bt.action[`.demo.parse] .bt.md[`raw] "7"
.bt.ts `.demo.later   / trigger pending timer immediately
```

---

## Testing

```bat
q qtx.q -repo btick2 -lib bt test
q qtx.q -repo btick2 -lib bt coverage
```
