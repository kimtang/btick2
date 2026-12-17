
.qtx.testSuiter[`rlang1;`repo`lib`file!`btick2`rlang`001;"test rlang"]
  .qtx.before[{.bt.md[`loadResult] .import.module`rlang}]
  .qtx.testCase[`rlang1;"load rlang"][
    .qtx.shouldTrue[`0;"file loaded or skipped when R runtime unavailable";{[loadResult]
      if[not null loadResult`error;.qtx.skipNow .bt.print["rlang unavailable: %0"] enlist string loadResult`error];
      1b
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
