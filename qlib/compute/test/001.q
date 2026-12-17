
.qtx.testSuiter[`compute1;`repo`lib`file!`btick2`compute`001;"test compute"]
  .qtx.before[{.bt.md[`loadResult] .import.module`compute}]
  .qtx.testCase[`compute1;"load and baseline state"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"not auto-active without explicit start";{not .compute.active}]
    .qtx.shouldEq[`2;"idleThreads empty initially";0;{count .compute.idleThreads[]}]
    .qtx.shouldEq[`3;"summary empty initially";0;{.compute.reset[]; count .compute.summary[]}]
    .qtx.nil
    ]
  .qtx.nil
  ;
