
.qtx.testSuiter[`%name%1;`repo`lib`file!`%repo%`%name%`001;"test %name% blib behaviour plugin"]
  .qtx.before[{.bt.md[`loadResult] .import.module`%name%}]
  .qtx.testCase[`%name%1;"load %name%"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult]
      null loadResult`error
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
