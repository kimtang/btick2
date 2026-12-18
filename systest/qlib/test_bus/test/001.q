
.qtx.testSuiter[`sys_bus1;`repo`root`lib`file!`systest`qlib`test_bus`001;"system test for blib/bus: 5 live plant processes (ex1+ex2 bus servers & clients), delivery, topic isolation, cross-env routing, and reconnect"]
  .qtx.before[{
    .import.require`systest;
    .sbus.ctx:.systest.loadPlant `test_bus;
    / ensure no leftover processes from any aborted prior run
    .systest.stopPlant .sbus.ctx;
    .os.hdel .sbus.ctx`dataDir;
    .systest.startPlant .sbus.ctx;
    .sbus.hdls:.systest.waitAllIpc[.sbus.ctx;15];
    .sbus.allConnected:not any null value .sbus.hdls;
    / wait until all bus handshakes (clients + peer bus servers) are established
    .sbus.ready:$[.sbus.allConnected;
      .systest.waitUntil[{
        h1:.sbus.hdls `ex1.bus;
        h2:.sbus.hdls `ex2.bus;
        c1:@[{x "count select from .bus.con where null hdl"};h1;99];
        c2:@[{x "count select from .bus.con where null hdl"};h2;99];
        (0=c1) and 0=c2
        };15];
      0b];
    .sbus.hasMsg:{[msgs;txt]
      if[0=count msgs;:0b];
      any {[txt;x] if[not 99h=type x;:0b]; txt~x`msg}[txt;] each msgs
      };
    .bt.md[`ready] .sbus.ready
    }]
  .qtx.after[{
    if[`hdls in key `.sbus;.systest.closeHdls .sbus.hdls];
    if[`ctx in key `.sbus;
      .systest.stopPlant .sbus.ctx;
      .os.hdel .sbus.ctx`dataDir;
      ];
    delete sbus from `.;
    }]
  .qtx.testCase[`busSystemFlow;"multi-process bus delivery, topic isolation, cross-env routing, and reconnect resilience"][
    .qtx.shouldTrue[`0;"all 5 plant processes started, accepted IPC, and completed bus handshakes";{[ready]
      ready and .sbus.allConnected
      }]
    .qtx.shouldTrue[`1;"single-env delivery: tweet sent via ex1.client1 arrives on ex1.client2 with zero process errors";{
      hc1:.sbus.hdls `ex1.client1;
      hc1 "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ping; `seq`msg!(1;\"hello_single\")))";
      got:.systest.waitUntil[{.sbus.hasMsg[.sbus.hdls[`ex1.client2] ".bus_probe.msgs";"hello_single"]};5];
      errs:.systest.checkNoErrors .sbus.hdls;
      got and 0=count errs
      }]
    .qtx.shouldTrue[`2;"topic isolation: unsubscribed topic is not delivered to ex1.client2 while sentinel ping arrives";{
      hc1:.sbus.hdls `ex1.client1;
      hc1 "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ignored; `seq`msg!(2;\"should_not_arrive\")))";
      hc1 "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ping; `seq`msg!(3;\"after_ignored\")))";
      gotSentinel:.systest.waitUntil[{.sbus.hasMsg[.sbus.hdls[`ex1.client2] ".bus_probe.msgs";"after_ignored"]};5];
      msgs:.sbus.hdls[`ex1.client2] ".bus_probe.msgs";
      leaked:.sbus.hasMsg[msgs;"should_not_arrive"];
      gotSentinel and not leaked
      }]
    .qtx.shouldTrue[`3;"cross-env routing: ex1.client1 -> ex1.bus -> ex2.bus -> ex2.client3 delivers subscribed topics only";{
      gotCross:.systest.waitUntil[{
        m:.sbus.hdls[`ex2.client3] ".bus_probe.msgs";
        (.sbus.hasMsg[m;"hello_single"]) and .sbus.hasMsg[m;"after_ignored"]
        };5];
      msgs:.sbus.hdls[`ex2.client3] ".bus_probe.msgs";
      leaked:.sbus.hasMsg[msgs;"should_not_arrive"];
      gotCross and not leaked
      }]
    .qtx.shouldTrue[`4;"reconnect resilience: restarting ex1.client2 clears bus hdl, auto-reconnects, and receives new tweets";{
      @[hclose;.sbus.hdls `ex1.client2;{()}];
      .sbus.hdls[`ex1.client2]:0ni;
      .systest.stopProc[.sbus.ctx;`ex1;`client2];
      cleared:.systest.waitUntil[{
        0<count .sbus.hdls[`ex1.bus] "select from .bus.con where null hdl"
        };5];
      .systest.startProc[.sbus.ctx;`ex1;`client2];
      c2Row:first select from .sbus.ctx[`process] where luid=`ex1.client2;
      hNew:.systest.waitIpc[c2Row`host;c2Row`port;15];
      if[null hNew;:0b];
      .sbus.hdls[`ex1.client2]:hNew;
      reconnected:.systest.waitUntil[{
        0=count .sbus.hdls[`ex1.bus] "select from .bus.con where null hdl"
        };10];
      .sbus.hdls[`ex1.client1] "(.bt.action[`.bus.sendTweet] `topic`payload!(`.systest.ping; `seq`msg!(4;\"after_reconnect\")))";
      gotAfter:.systest.waitUntil[{.sbus.hasMsg[.sbus.hdls[`ex1.client2] ".bus_probe.msgs";"after_reconnect"]};5];
      errs:.systest.checkNoErrors .sbus.hdls;
      cleared and reconnected and gotAfter and 0=count errs
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;