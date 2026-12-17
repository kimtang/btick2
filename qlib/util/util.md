# `util` — General-Purpose Utilities

`util` (`qlib/util/util.q`) is loaded automatically during bootstrap by `import.q` and provides qSQL clause parsers, nested dictionary flattening/deep-merging, CLI argument parsing, random seed helpers, GUIDs, path helpers, and unique temp-path generation.

---

## API Reference

### Nested Dictionaries & Deep Merge

| Function | Description |
| --- | --- |
| `.util.ctable[dict]` | Flatten a nested dictionary into `([] sym; v)` where `sym` is the symbol path list. Keyed tables and empty nested dicts are treated as leaves. |
| `.util.ctablen[n;dict]` | Flatten up to depth `n`. |
| `.util.stable[dict]` | Flatten into dot-joined symbol paths (`a.b.c`). |
| `.util.cdict[tbl]` | Reconstruct a nested dictionary from a `.util.ctable` table (returns `()!()` on empty input). |
| `.util.deepMerge[default;arg]` | Deep-merge two nested dictionaries with `arg` taking precedence over `default`. Handles empty dicts cleanly. |

### CLI Argument Parsing

| Function | Description |
| --- | --- |
| `.util.arg` | Combinator that parses positional (`.util.posArg0[name;typeOrFn;default]`) and optional (`.util.optArg0[name;typeOrFn;default]`) arguments from a string list (e.g. `.z.x`) into a dictionary. |

### qSQL Clause Parsers

| Function | Description |
| --- | --- |
| `.util.parsec[str]` | Parse a `where` clause string into a functional select constraint list. |
| `.util.parseb[str]` | Parse a `by` clause string into a functional select grouping dict. |
| `.util.parsea[str]` | Parse a `select` column clause string into a functional select projection dict. |
| `.util.parseda[str]` | Parse a `delete` column list string into a functional delete column list. |

### Seeds, GUIDs, Paths & OS Helpers

| Function | Description |
| --- | --- |
| `.util.setSeed[n]` | Set `\S` explicitly and return the active seed. |
| `.util.randomSeed[x]` | Auto-seed `\S` if still at default `-314159i`; pass `` `reset `` to force a new seed. |
| `.util.setRandomSeed[x]` | Set explicit seed if int/long, otherwise delegate to `.util.randomSeed`. |
| `.util.guid[n]` / `.util.guid0[]` | Generate `n` random GUIDs / single GUID atom. |
| `.util.sguid[n]` / `.util.sguid0[]` | Generate `n` short GUID prefix symbols / single short GUID atom. |
| `.util.genTmpFolder[arg]` | Build a unique temp directory dict (`uid`, `tmpPath`, `path`) using PID + nanosecond timestamp + counter (does not create on disk). |
| `.util.rpath[p]` / `.util.spath[p]` | Strip / ensure leading `:` on path symbols or strings. |
| `.util.pcmd[str]` | Parse `"cmd \|\| a1 ~~ a2"` embedded command syntax into `` `cmd`a1`a2 `` (trimmed). |
| `.util.pwd[]` | Return normalized current working directory as a symbol. |
| `.util.sleep[secs]` | Sleep `secs` seconds cross-platform (`"w"`, `"l"`, `"m"`). |
| `.util.summary[]` / `.util.setOutputTrace[s]` | Inspect or update `.bt.showTrace`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib util test
q qtx.q -repo btick2 -lib util coverage
```
