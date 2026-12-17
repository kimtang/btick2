# `tidyq` — Table Pivoting (`dcast`) & Unpivoting (`melt`)

`tidyq` (`qlib/tidyq/tidyq.q`) provides `reshape2`-style table pivoting and unpivoting in q using concise string formulas.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.tidyq.dcast` | `[tbl;ids;formula]` | Pivot a long table into a wide keyed table. `ids` is a comma-separated key column list; `formula` is `"outCol_%dim1%_%dim2% ~~ qExpr \|\| ..."`. |
| `.tidyq.melt` | `[tbl;ids;formula]` | Unpivot a wide (keyed or unkeyed) table back into long format. `formula` is `"keepCols ~~ prefix_%dim1%_%dim2% \|\| ..."`. |
| `.tidyq.summary` | `[]` | Return `` `dcast`melt ``. |

---

## Example

```q
.import.require `tidyq

long:([]sym:`a`a`b`b; side:`B`A`B`A; price:10 11 20 21f; size:100 110 200 210)
wide:.tidyq.dcast[long;"sym";"price_%side% ~~ price || size_%side% ~~ size"]
back:.tidyq.melt[wide;"sym";"price,side ~~ price_%side% || size,side ~~ size_%side%"]
```

---

## Testing

```bat
q qtx.q -repo btick2 -lib tidyq test
q qtx.q -repo btick2 -lib tidyq coverage
```
