# `rlang` — Embedded R Bridge (`rserver`)

`rlang` (`qlib/rlang/rlang.q`) embeds an R runtime inside kdb+ via `rserver` shared libraries (`qlib/rlang/r/rserver/<zo>/rserver`), registering the `r)` language handler and providing bidirectional data conversion (data frames, dates, factors, sparse matrices, named lists, knitr tables).

If the `rserver` native library or R runtime is unavailable on the host, `.rlang.init[]` logs a warning and sets `.rlang.available:0b` / `.rlang.calc:0b` instead of failing module load.

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.rlang.init[]` | Load `rserver` bindings, configure GMT timezone, and source `ggplot2_formatter.r`; returns `1b` if R is available, `0b` otherwise. |
| `.rlang.available` / `.rlang.calc` | Boolean flags indicating whether the embedded R runtime initialized and `r)` evaluation is active. |
| `.rlang.summary[]` / `.rlang.setv[tbl]` | Inspect or update `PATH` and `R_HOME` environment variables. |
| `.rlang.con[cmdStr]` | Extract backtick-prefixed kdb+ variable names (`` `var ``) referenced inside an R expression string. |
| `.rlang.Rset` / `.rlang.Rset0` | Push kdb+ variables or tables into the R global environment. |
| `.rlang.rget[rawObj]` | Convert raw `rserver` SEXP return structures (`data.frame`, `Date`, `factor`, `names`, `table`, `noquote`, `knitr_kable`, `dgCMatrix`, `POSIXt`) into native kdb+ values. |
| `.rlang.dot` / `.rlang.at1..7` | Invoke R functions with positional or named kdb+ arguments, cleaning up temporary R variables automatically. |
| `.rlang.sdot` / `.rlang.sdot0..6` | Invoke R functions and assign the result to an R variable name `vname`. |
| `.rlang.source[file]` | Source an `.r` script (interpolating repository path templates such as `%btick2%`). |

---

## Testing

```bat
q qtx.q -repo btick2 -lib rlang test
q qtx.q -repo btick2 -lib rlang coverage
```
