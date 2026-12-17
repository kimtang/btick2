
.qtx.testSuiter[`qlang1;`repo`lib`file!`btick2`qlang`001;"test qlang atomic type metadata table"]
  .qtx.before[{.bt.md[`loadResult] .import.module`qlang}]
  .qtx.testCase[`qlang1;"load, summary, and atom table invariants"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"atoms table non-empty with expected columns";{(0<count .qlang.atoms) and all `t`ind`k`n`z`e in cols .qlang.atoms}]
    .qtx.shouldEq[`2;"summary returns atoms table";1b;{.qlang.atoms~.qlang.summary[]}]
    .qtx.shouldTrue[`3;"zeros and ones match atoms row count";{(count[.qlang.atoms]=count .qlang.zeros) and count[.qlang.atoms]=count .qlang.ones}]
    .qtx.shouldTrue[`4;"standard atomic types match negative ind code for n, z, e";{
      sub:select from .qlang.atoms where ind > -20h;
      (all sub[`ind]=type each sub`n) and
      (all sub[`ind]=type each sub`z) and
      (all sub[`ind]=type each sub`e)
      }]
    .qtx.shouldEq[`5;"short one is 1h and long zero is 0j";(1h;0j);{
      (first exec e from .qlang.atoms where t="h"; first exec z from .qlang.atoms where t="j")
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
