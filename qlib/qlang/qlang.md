# `qlang` — kdb+ Atomic Type Metadata

`qlang` (`qlib/qlang/qlang.q`) exposes a reference table (`.qlang.atoms`) mapping every kdb+ atomic type in `.Q.t` to its type character, negative type number, symbolic type name, null atom, zero value, and unit value.

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.qlang.atoms` | Table with columns `t` (type char), `ind` (negative short type code), `k` (type symbol via `key`), `n` (typed null), `z` (zero value), `e` (unit/one value). |
| `.qlang.zeros` | List of zero atoms aligned to `.qlang.atoms`. |
| `.qlang.ones` | List of unit atoms aligned to `.qlang.atoms`. |
| `.qlang.summary[]` | Return `.qlang.atoms`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib qlang test
q qtx.q -repo btick2 -lib qlang coverage
```
