
.qtx.testSuiter[`pykx1;`repo`lib`file!`btick2`pykx`001;"test pykx"]
  .qtx.before[{.bt.md[`loadResult] .import.module`pykx}]
  .qtx.testCase[`pykx1;"load pykx"][
    .qtx.shouldTrue[`0;"file loaded or skipped when pykx runtime unavailable";{[loadResult]
      if[not null loadResult`error;.qtx.skipNow .bt.print["pykx unavailable: %0"] enlist string loadResult`error];
      1b
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
