
.qtx.testSuiter[`randomSeed1;`repo`root`lib`file!`btick2`blib`randomSeed`001;"test randomSeed blib static/random .action.init branches and validation"]
  .qtx.before[{
    lr:.import.module`randomSeed;
    .rst.savedSeed:system"S";
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    system"S ",string .rst.savedSeed;
    delete rst from `.;
    }]
  .qtx.testCase[`randomSeedCore;"load, static seed, random seed, and validation"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"static .action.init sets exact seed";{
      r:.bt.action[`.action.init] .bt.md[`randomSeed] enlist[`seed]!enlist 424242;
      (424242i~r`seed) and 424242i~.randomSeed.summary[]
      }]
    .qtx.shouldTrue[`2;"random .action.init resets seed to a new value";{
      .util.setSeed 111111;
      r:.bt.action[`.action.init] ()!();
      (not 111111i~r`seed) and r[`seed]~.randomSeed.summary[]
      }]
    .qtx.shouldFail[`3;"static init rejects missing seed key";".randomSeed.invalid_seed";{
      .bt.actionThrow[`.randomSeed.init.static] .bt.md[`randomSeed] ()!()
      }]
    .qtx.shouldFail[`4;"static init rejects non-numeric seed";".randomSeed.invalid_seed";{
      .bt.actionThrow[`.randomSeed.init.static] .bt.md[`randomSeed] enlist[`seed]!enlist `bad
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
