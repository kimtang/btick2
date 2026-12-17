
.qtx.testSuiter[`setPort1;`repo`root`lib`file!`btick2`blib`setPort`001;"test setPort blib static/random .action.init branches and validation"]
  .qtx.before[{
    lr:.import.module`setPort;
    .spt.savedPort:system"p";
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    if[not .spt.savedPort=system"p";system"p ",string .spt.savedPort];
    delete spt from `.;
    }]
  .qtx.testCase[`setPortCore;"load, static bind, random bind, and invalid port guards"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"static .action.init binds configured port";{
      cand:41000 + (.z.i mod 500);
      r:.bt.action[`.action.init] .bt.md[`setPort] enlist[`port]!enlist cand;
      (cand~r`port) and cand~.setPort.summary[]
      }]
    .qtx.shouldTrue[`2;"random .action.init binds a valid positive port";{
      system"p 0";
      r:.bt.action[`.action.init] ()!();
      (r[`port]>0) and r[`port]~.setPort.summary[]
      }]
    .qtx.shouldFail[`3;"rejects negative port";".setPort.invalid_port";{.setPort.bind -1}]
    .qtx.shouldFail[`4;"rejects port > 65535";".setPort.invalid_port";{.setPort.bind 70000}]
    .qtx.shouldFail[`5;"rejects non-numeric port";".setPort.invalid_port";{.setPort.bind `abc}]
    .qtx.shouldFail[`6;"static init rejects missing port key";".setPort.invalid_port";{
      .bt.actionThrow[`.setPort.init.static] .bt.md[`setPort] ()!()
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
