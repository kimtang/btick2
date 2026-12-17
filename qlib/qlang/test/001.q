
.qtx.testSuiter[`qlang1;`repo`lib`file!`btick2`qlang`001;"test qlang"]
  .qtx.before[{.bt.md[`loadResult] .import.module`qlang}]
  .qtx.testCase[`qlang1;"load and atom table"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"atoms table non-empty with expected columns";{(0<count .qlang.atoms) and all `t`ind`k`n`z`e in cols .qlang.atoms}]
    .qtx.shouldTrue[`2;"zeros and ones match atoms row count";{(count .qlang.atoms) = count .qlang.zeros}]
    .qtx.shouldTrue[`3;"ones matches atoms row count";{(count .qlang.atoms) = count .qlang.ones}]
    .qtx.nil
    ]
  .qtx.nil
  ;
