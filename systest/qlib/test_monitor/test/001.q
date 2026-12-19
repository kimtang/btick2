
.qtx.testSuiter[`sys_mon1;`repo`root`lib`file!`systest`qlib`test_monitor`001;"system test for blib/berror and blib/heartbeat across 4 live processes (bus, tick, rdb, worker)"]
  .qtx.before[{
    .import.require`systest;
    .smon.ctx:.systest.loadPlant `test_monitor;
    .systest.stopPlant .smon.ctx;
    .os.hdel .smon.ctx`dataDir;
    .systest.startPlant .smon.ctx;
    .smon.hdls:.systest.waitAllIpc[.smon.ctx;15];
    .smon.allConnected:not any null value .smon.hdls;
    .smon.ready:$[.smon.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.smon.hdls `dev.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.smon.hdls `dev.rdb;0];
        (0=cBus) and 1<=cRdb
        };15];
      0b];
    .bt.md[`ready] .smon.ready
    }]
  .qtx.after[{
    if[`hdls in key `.smon;.systest.closeHdls .smon.hdls];
    if[`ctx in key `.smon;
      .systest.stopPlant .smon.ctx;
      .os.hdel .smon.ctx`dataDir;
      ];
    delete smon from `.;
    }]
  .qtx.testCase[`monitorPipeline;"heartbeat telemetry fan-in and remote/local berror collection into rdb"][
    .qtx.shouldTrue[`0;"all 4 plant processes started, bus handshaked, rdb subscribed, and 0 startup errors";{[ready]
      errs:.systest.checkNoErrors .smon.hdls;
      ready and .smon.allConnected and 0=count errs
      }]
    .qtx.shouldTrue[`1;"live heartbeats from all 4 processes (bus, tick, rdb, worker) flow into rdb heartbeat table";{
      expectedUids:exec uid from .smon.ctx`process;
      gotAll:.systest.waitUntil[{[expU;d]
        syms:@[{x "exec distinct sym from heartbeat"};.smon.hdls `dev.rdb;0#`];
        all expU in syms
        }[expectedUids];15];
      hb:.smon.hdls[`dev.rdb] "select from heartbeat";
      errs:.systest.checkNoErrors .smon.hdls;
      gotAll and (all expectedUids in hb`sym) and (all 0<hb`pid) and (all 0<hb`used) and 0=count errs
      }]
    .qtx.shouldTrue[`2;"remote .bt.action error on worker flows via berror.client -> bus -> berror.server -> rdb";{
      workerUid:first exec uid from .smon.ctx[`process] where luid=`dev.worker;
      hw:.smon.hdls `dev.worker;
      hw ".bt.add[`;`.mon.workerBoom]{'worker_sys_boom}";
      hw ".bt.action[`.mon.workerBoom] ()!()";
      gotErr:.systest.waitUntil[{[wu;d]
        0<@[{[u;h] h "count select from berror where uid=`",string[u],", error=`worker_sys_boom"}[wu];.smon.hdls `dev.rdb;0]
        }[workerUid];10];
      rows:.smon.hdls[`dev.rdb] "select from berror where error=`worker_sys_boom";
      gotErr and (1<=count rows) and (workerUid in rows`uid) and (`.mon.workerBoom in rows`action) and all not null rows`stime
      }]
    .qtx.shouldTrue[`3;"local .bt.action error on tick flows via berror.server -> upd[`berror] -> rdb";{
      tickUid:first exec uid from .smon.ctx[`process] where luid=`dev.tick;
      ht:.smon.hdls `dev.tick;
      ht ".bt.add[`;`.mon.tickBoom]{'tick_sys_boom}";
      ht ".bt.action[`.mon.tickBoom] ()!()";
      gotErr:.systest.waitUntil[{[tu;d]
        0<@[{[u;h] h "count select from berror where uid=`",string[u],", error=`tick_sys_boom"}[tu];.smon.hdls `dev.rdb;0]
        }[tickUid];10];
      rows:.smon.hdls[`dev.rdb] "select from berror where error=`tick_sys_boom";
      / bus and rdb themselves must remain completely error-free
      cleanPeers:0=count .systest.checkNoErrors `dev.bus`dev.rdb#.smon.hdls;
      gotErr and (1<=count rows) and (tickUid in rows`uid) and (`.mon.tickBoom in rows`action) and (all not null rows`stime) and cleanPeers
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
