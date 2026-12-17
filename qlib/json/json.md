# `json` — Typed JSON Key Encoding & Decoding

`json` (`qlib/json/json.q`) preserves kdb+ atomic, list, and expression types across JSON serialization by encoding type suffixes onto dictionary keys (e.g. `port.j`, `dates.D`, `expr.q`).

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.json.j[dict]` | Annotate nested dictionary leaf keys with kdb+ type suffixes (`j`, `J`, `s`, `S`, `d`, `D`, etc.) while leaving JSON-native strings (`C`), floats (`f`), and booleans (`b`) unsuffixed. |
| `.json.k[dict]` | Decode a nested dictionary whose dotted keys end in a kdb+ type suffix back into typed kdb+ values; `.q` keys are evaluated via `reval parse`. Keys without a dot are preserved unchanged. |
| `.json.ap[k;v;tail]` | Prepend `k -> v` to dictionary `tail` while preserving general list value type. |
| `.json.ap0[k;v]` | Create a single-entry general-list-valued dictionary. |
| `.json.summary[]` | Return `.json.atoms`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib json test
q qtx.q -repo btick2 -lib json coverage
```
