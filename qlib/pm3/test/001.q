
.qtx.testSuiter[`pm31;`repo`lib`file!`btick2`pm3`001;"test pm3"]
  .qtx.before[{.bt.md[`loadResult] .import.module`pm3}]
  .qtx.testCase[`pm31;"load and argument formatting"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"pm3.id initialized";{not null .pm3.id}]
    .qtx.shouldEq[`2;"fmtArg int without i suffix";"-mainPort 9000";{.pm3.fmtArg[`mainPort;9000i]}]
    .qtx.shouldEq[`3;"fmtArg symbol without backtick";"-id w1";{.pm3.fmtArg[`id;`w1]}]
    .qtx.shouldEq[`4;"fmtArgs empty returns empty string";"";{.pm3.fmtArgs `}]
    .qtx.shouldEq[`5;"fmtArgs multiple keys";"-a 1 -b foo";{.pm3.fmtArgs `a`b!(1;`foo)}]
    .qtx.nil
    ]
  .qtx.nil
  ;
