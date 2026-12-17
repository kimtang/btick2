# `datetime` — Calendar & Date Helpers

`datetime` (`qlib/datetime/datetime.q`) provides vectorized calendar utilities for kdb+ dates and months.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.datetime.week` | `[d]` | Day-of-week symbol (`` `mon ``..`` `sun ``) for a date atom or vector. |
| `.datetime.getYearStart` | `[d]` | First day of the year (`YYYY.01.01`). Defaults to `.z.D` when called as `.datetime.getYearStart[]`. |
| `.datetime.getYearEnd` | `[d]` | Last day of the year (`YYYY.12.31`). Defaults to `.z.D` when called as `.datetime.getYearEnd[]`. |
| `.datetime.getSeason` | `[d]` | Meteorological season (`` `winter ``: Dec–Feb, `` `spring ``: Mar–May, `` `summer ``: Jun–Aug, `` `autumn ``: Sep–Nov) for month, date, datetime, or timestamp inputs. |
| `.datetime.eomonth` | `[d]` | Last calendar day of the month (leap-year aware). |
| `.datetime.summary` | `[]` | List public functions in `.datetime`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib datetime test
q qtx.q -repo btick2 -lib datetime coverage
```
