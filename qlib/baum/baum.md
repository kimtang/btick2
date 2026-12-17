# `baum` — Hierarchical Treetables

`baum` (`qlib/baum/baum.q`) builds interactive hierarchical treetables (roll-ups with expandable/collapsible drill-down paths and hierarchy-preserving sorting).

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.baum.tbaum` | `[tbl;formula;openList]` | Construct a keyed treetable (key `n_`) from `tbl`, `"G1,G2 ~~ agg1:...,agg2:..."`, and open path list. |
| `.baum.open` | `[pathExpr;openList]` | Add a drill-down path (e.g. `"A:\`a,B:\`x"`) to an open list (starting from `.baum.nil`). |
| `.baum.sort` | `[sortFormula;treeTbl]` | Sort sibling rows at every level of `treeTbl` (e.g. `"sum_v:idesc"`). |
| `.baum.opento` / `.baum.openat` / `.baum.closeat` | Low-level path state builders | Open all nodes down to a grouping column or toggle individual paths. |
| `.baum.isopen` / `.baum.isleaf` / `.baum.level` | Tree predicates | Query open state, leaf status, and nesting depth of rows in a treetable. |
| `.baum.nul` | `[vec]` | Aggregation helper returning the unique value if all elements are equal, otherwise a typed null. |
| `.baum.summary` | `[]` | Return list of public functions in `.baum`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib baum test
q qtx.q -repo btick2 -lib baum coverage
```
