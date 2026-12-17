# `conem` — Console Size & Screen Utilities

`conem` (`qlib/conem/conem.q`) queries terminal dimensions (`rows cols`) across Windows (`powershell`), Linux, and macOS (`stty size` / `tput`) with a safe headless fallback (`.conem.defaultSize: 24 80`), and provides screen clearing for interactive watch loops such as `qtx/watchTest.q`.

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.conem.defaultSize` | Fallback dimensions (`24 80`) used when no interactive TTY is attached. |
| `.conem.windowSize[]` | Return `(rows; cols)` as a 2-element long vector. |
| `.conem.parseWin[lines]` | Parse PowerShell `WindowSize` table output into `(rows; cols)` (falls back to `.conem.defaultSize`). |
| `.conem.parseLin[lines]` | Parse POSIX `stty size` / `tput` output (`"rows cols"`) into `(rows; cols)` (falls back to `.conem.defaultSize`). |
| `.conem.blankScreen[]` | Return a list of `rows` space-padded strings of width `cols`. |
| `.conem.clear[]` | Print `.conem.blankScreen[]` to stdout to clear the terminal. |
| `.conem.summary[]` | Return `.conem.windowSize[]`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib conem test
q qtx.q -repo btick2 -lib conem coverage
```
