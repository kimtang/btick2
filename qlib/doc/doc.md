# `doc` — Inline Documentation Engine

`doc` (`qlib/doc/doc.q`) implements the custom kdb+ language handler `d)` (via `.d.e`) used across `btick2` to attach inline documentation to libraries and functions, and provides `.doc.summary` and `.doc.example` to query them interactively.

`doc.q` is loaded during bootstrap by `qlib.q` right after `self.q` and before `bt.q`.

---

## `d)` Syntax

kdb+ dispatches any block prefixed with `d)` (and subsequent space-indented lines) to `.d.e`:

### Library Header

```q
d)lib %btick2%/qlib/myMod/myMod.q
 Short description of the module.
 Additional description lines.
 q) .import.require `myMod
```

- Path format: `%<repo>%/(qlib|blib)/<lib>/<file>`.
- Indented lines starting with `?)` (e.g. `q)`) are collected into `example`; all other indented lines are collected into `description`.
- Registered into `.doc.conLib` (keyed on `` `repo`root`lib`file ``).

### Function Doc Block

```q
.myMod.add:{[a;b] a+b}

d).myMod.add
 Add two numbers together
 q) .myMod.add[2;3]
```

- Leading/trailing whitespace and `\r` are trimmed automatically from the header symbol.
- Source location (`repo`, `root`, `lib`, `file`) is inferred via `.d.getPath` (unwrapping lambdas and projections) or passed explicitly by `.import.summary` via `.d.e1`.
- Registered into `.doc.conFunc` (keyed on `` `repo`root`lib`file`fnc ``).

### Ignored Text Block

```q
d)txt
 Free-form comment ignored by .doc.conLib and .doc.conFunc.
```

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.d.e[doc]` | kdb+ language handler invoked automatically for `d)` blocks during script loading. |
| `.d.e1[fullPath;doc]` | Static parser entry point used by `.import.summary` when scanning `.q` files on disk without executing them. |
| `.d.getPath[fnOrSym]` | Resolve the source file path of a lambda, projection, or function symbol. |
| `.doc.parsePath[fullPath]` | Parse a normalized path (Windows or POSIX) into `` `repo`root`lib`file `` across all `.import.roots` (`qlib`, `blib`). |
| `.doc.conLib` | Keyed table (`repo`, `root`, `lib`, `file` -> `description`, `example`) of documented libraries. |
| `.doc.conFunc` | Keyed table (`repo`, `root`, `lib`, `file`, `fnc` -> `description`, `example`, `body`) of documented functions. |
| `.doc.summary[x]` | Query docs: `[]`/`lib` -> `.doc.conLib`; `` `fnc `` -> `.doc.conFunc`; `` `qlib ``/`` `blib `` -> filter `.doc.conLib` by root; symbol -> match `lib` or `fnc`; string -> wildcard `like` match; symbol list -> map; function value -> match `body`. |
| `.doc.example[x]` | Return the `example` string when `.doc.summary x` resolves to a single function record, otherwise return the summary result. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib doc test
q qtx.q -repo btick2 -lib doc coverage
```
