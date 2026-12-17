
.qtx.testSuiter[`conem1;`repo`lib`file!`btick2`conem`001;"test conem"]
  .qtx.before[{.bt.md[`loadResult] .import.module`conem}]
  .qtx.testCase[`conem1;"load conem"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"os windowSize dispatch defined";{all "wl" in key .conem.windowSize0}]
    .qtx.nil
    ]
  .qtx.nil
  ;
