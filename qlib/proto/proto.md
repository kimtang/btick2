# `proto` — Expression Trees, Operator Overloading & Parse-Tree Unparsing

`proto` (`qlib/proto/proto.q` + `unparse.q`) implements a Boost.Proto-inspired expression-template and AST rewriting engine in q, allowing lambdas (and projections of lambdas) to be re-interpreted with custom atom constructors and operator definitions (e.g. dual-number automatic differentiation, big integers, execution logging), plus parse-tree unparsing via `.proto.unp`.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.proto.adefine` | `[typeSym;fn;atomMap]` | Register a custom atom lift function for a kdb+ type name (e.g. `` `float ``, `` `long ``). |
| `.proto.odefine` | `[opSym;fn;opMap]` | Register a custom operator override (e.g. `` `Plus ``, `` `Multiply ``, `` `Colon ``, `` `Return ``, or custom function symbol). |
| `.proto.getb` | `[fnOrProj]` | Inspect a lambda or projection into `` `arg`exn`proj ``. |
| `.proto.proto` | `[a;o;fn]` | Rewrite & return an overloaded callable (arities 1–7) using atom map `a` and operator map `o`. |
| `.proto.prote` | `[a;o;exprStr]` | Evaluate a 1-arg expression string under overrides `a` and `o`. |
| `.proto.proton` | `[a;o;fn]` | AST-evaluating variant supporting explicit assignments (`Colon`) and early returns (`Return`). |
| `.proto.unp` | `[parseTree]` | Unparse a kdb+ parse tree back into an equivalent q source string. |
| `.proto.nil` | `()!()` | Empty override dictionary sentinel. |
| `.proto.summary` | `[]` | Return list of public functions in `.proto`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib proto test
q qtx.q -repo btick2 -lib proto coverage
```
