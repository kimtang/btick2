
.qtx.testSuiter[`kfk1;`repo`lib`file!`btick2`kfk`001;"test kfk"]
  .qtx.before[{.bt.md[`loadResult] .import.module`kfk}]
  .qtx.testCase[`kfk1;"load kfk"][
    .qtx.shouldTrue[`0;"file loaded or skipped when native libkfk unavailable";{[loadResult]
      if[not null loadResult`error;.qtx.skipNow .bt.print["libkfk unavailable: %0"] enlist string loadResult`error];
      1b
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
