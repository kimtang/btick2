
.qtx.testSuiter[`sys_ops1;`repo`root`lib`file!`systest`qlib`test_ops`001;"live 8-process ops system test: admin.ctrl crash auto-restart & maint mode, admin.hk post-EOD .hdb.reload retention & HDB safety gate, and watch remote admin.rdb berror alerting"]
  .qtx.before[{
    .import.require`systest`pm3;
    .sops.ctx:.systest.loadPlant `test_ops;
    .systest.stopPlant .sops.ctx;
    .os.hdel .sops.ctx`dataDir;
    / Start core procs + worker first, then start ctrl so ctrl adopts all running sibling procs cleanly
    .systest.startPlant .sops.ctx;
    .sops.hdls:.systest.waitAllIpc[.sops.ctx;20];
    .sops.allConnected:not any null value .sops.hdls;
    / Wait for bus handshakes, rdb sub, ctrl hopen to tick+rdb, hk hopen to tick, and ctrl seeing all 7 siblings alive
    .sops.ready:$[.sops.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.sops.hdls `admin.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.sops.hdls `admin.rdb;0];
        cCtrl:@[{x "(not null .ctrl.con`tick) and not null .ctrl.con`rdb"};.sops.hdls `admin.ctrl;0b];
        cWatch:@[{x "(not null .watch.con`tick) and not null .watch.con`rdb"};.sops.hdls `admin.ctrl;0b];
        cHk:@[{x "not null .hk.con`tick"};.sops.hdls `admin.hk;0b];
        cAlive:@[{x "count select from .ctrl.status[] where alive"};.sops.hdls `admin.ctrl;0];
        (0=cBus) and (1<=cRdb) and cCtrl and cWatch and cHk and 7=cAlive
        };20];
      0b];
    / Mark all 7 running sibling procs as desiredState=UP
    if[.sops.ready;
      .sops.hdls[`admin.ctrl] ".ctrl.procs:update desiredState:`UP from .ctrl.procs";
      ];
    .bt.md[`ready] .sops.ready
    }]
  .qtx.after[{
    if[`hdls in key `.sops;.systest.closeHdls .sops.hdls];
    if[`ctx in key `.sops;
      .systest.stopPlant .sops.ctx;
      .os.hdel .sops.ctx`dataDir;
      ];
    delete sops from `.;
    }]

  .qtx.testCase[`opsControlPlane;"live 8-process ctrl, hk, and watch verification"][
    .qtx.shouldTrue[`0;"all 8 processes started, bus/hopen ready, ctrl adopted siblings, hk scanned disk, and zero errors";{[ready]
      stCtrl:.sops.hdls[`admin.ctrl] ".ctrl.status[]";
      upCnt:count select from stCtrl where alive;
      dHk:.sops.hdls[`admin.hk] ".hk.disk[]";
      errs:.systest.checkNoErrors .sops.hdls;
      ready and .sops.allConnected and (7=count stCtrl) and (7=upCnt) and (0<count dHk) and 0=count errs
      }]

    .qtx.shouldTrue[`1;"killing admin.worker triggers automatic ctrl respawn with new PID and persists ctrl_event to admin.rdb";{
      hc:.sops.hdls `admin.ctrl;
      oldPid:.sops.hdls[`admin.worker] ".z.i";
      / Close our handle to worker and kill its OS PID directly
      @[hclose;.sops.hdls `admin.worker;{()}];
      .sops.hdls[`admin.worker]:0Ni;
      .pm3.kill1 oldPid;
      / Wait for ctrl to respawn admin.worker and for new worker to answer IPC with a different PID
      wRow:first select from .sops.ctx[`process] where luid=`admin.worker;
      respawned:.systest.waitUntil[{[wRow;oldPid;z]
        h:@[hopen;`$":",string[wRow`host],":",string[wRow`port];0Ni];
        if[null h;:0b];
        np:@[h;".z.i";0Ni];
        @[hclose;h;{()}];
        (not null np) and not np=oldPid
        }[wRow;oldPid;];20];
      / Re-open handle to respawned worker and wait for ctrl_event to hit admin.rdb
      if[respawned;.sops.hdls[`admin.worker]:.systest.waitIpc[wRow`host;wRow`port;10]];
      evInRdb:.systest.waitUntil[{
        0<@[{x "count select from ctrl_event where id=`admin.worker, event=`auto_start"};.sops.hdls `admin.rdb;0]
        };10];
      respawned and evInRdb and not null .sops.hdls `admin.worker
      }]

    .qtx.shouldTrue[`2;"ctrl.maint suppresses auto-restart across crash and exiting maint resumes automatic recovery";{
      hc:.sops.hdls `admin.ctrl;
      hc ".ctrl.maint[`admin.worker;1b]";
      oldPid:.sops.hdls[`admin.worker] ".z.i";
      @[hclose;.sops.hdls `admin.worker;{()}];
      .sops.hdls[`admin.worker]:0Ni;
      .pm3.kill1 oldPid;
      / Wait 3 seconds (> 2 poll cycles) and confirm admin.worker is STILL down & in MAINT
      .systest.sleepMs 3000;
      stM:hc "first select from .ctrl.status[] where id=`admin.worker";
      stayedDown:(not stM`alive) and (`MAINT=stM`desiredState) and `MAINT=stM`status;
      / Exit maint -> ctrl must bring admin.worker back up automatically
      hc ".ctrl.maint[`admin.worker;0b]";
      wRow:first select from .sops.ctx[`process] where luid=`admin.worker;
      recovered:.systest.waitUntil[{[wRow;z]
        h:@[hopen;`$":",string[wRow`host],":",string[wRow`port];0Ni];
        if[null h;:0b];
        @[hclose;h;{()}];
        1b
        }[wRow;];20];
      if[recovered;.sops.hdls[`admin.worker]:.systest.waitIpc[wRow`host;wRow`port;10]];
      stayedDown and recovered and not null .sops.hdls `admin.worker
      }]

    .qtx.shouldTrue[`3;"post-EOD .hdb.reload triggers admin.hk compression & pruning with HDB safety gate and publishes hk_event to admin.rdb";{
      hhk:.sops.hdls `admin.hk;
      spec:hhk "first select from .hk.envSpecs where env=`admin";
      hdbD:spec`hdbDir; tickD:spec`tickDir; stgD:spec`stagingDir;
      dOld:.z.D - 14; dMid:.z.D - 4; dNoHdb:.z.D - 6;
      / Seed verified HDB partitions for dOld & dMid (NOT dNoHdb!)
      (hsym `$hdbD,"/",string[dOld],"/trade/") set ([]time:enlist ("p"$dOld)+09:00:00;px:enlist 10f);
      (hsym `$hdbD,"/",string[dMid],"/trade/") set ([]time:enlist ("p"$dMid)+09:00:00;px:enlist 20f);
      / Seed logs & staging dirs
      (hsym `$tickD,"/",string[dOld],"_0001.zip") 0: enlist "expired archive";
      (hsym `$tickD,"/",string[dMid],"_0001") 0: 15#enlist "compressible tick log line 12345";
      (hsym `$tickD,"/",string[dNoHdb],"_0001") 0: enlist "must stay untouched";
      (hsym `$stgD,"/",string[dMid],"/0/trade/") set ([]time:enlist ("p"$dMid)+09:00:00;px:enlist 20f);
      / Broadcast .hdb.reload over the live bus from admin.replay
      .sops.hdls[`admin.replay] ".bt.action[`.bus.sendTweet] `topic`payload!(`.hdb.reload;enlist `env`source!(`admin;`replay))";
      hkDone:.systest.waitUntil[{
        0<@[{x "count select from hk_event where env=`admin"};.sops.hdls `admin.rdb;0]
        };15];
      prunedOld:()~key hsym `$tickD,"/",string[dOld],"_0001.zip";
      compMid:()~key hsym `$tickD,"/",string[dMid],"_0001";
      keptNoHdb:(hsym `$tickD,"/",string[dNoHdb],"_0001")~key hsym `$tickD,"/",string[dNoHdb],"_0001";
      prunedStg:()~key hsym `$stgD,"/",string[dMid];
      diskInRdb:.systest.waitUntil[{
        0<@[{x "count select from disk_usage where env=`admin"};.sops.hdls `admin.rdb;0]
        };10];
      hkDone and prunedOld and compMid and keptNoHdb and prunedStg and diskInRdb
      }]

    .qtx.shouldTrue[`4;"watch detects remote admin.rdb berror spike with persistSec, publishes watch_alert to admin.rdb, and enforces cooldown";{
      / Inject 4 synthetic berror rows into admin.tick (lands in admin.rdb)
      now:.z.P;
      bRows:([]time:4#now;uid:4#`admin.worker;action:4#`.test.err;mode:4#`behaviour;stime:4#now;etime:4#now;seq:1 2 3 4j;eseq:1 2 3 4j;result:4#enlist "";arg:4#enlist "";error:4#`test_boom);
      .sops.hdls[`admin.tick] (`.bt.action;`.tick.upd;`tname`data!(`berror;bRows));
      / Wait for watch (persistSec=1s, poll=1s) to fire berror_burst into admin.rdb watch_alert
      alerted:.systest.waitUntil[{
        0<@[{x "count select from watch_alert where id=`berror_burst, event=`alert"};.sops.hdls `admin.rdb;0]
        };15];
      / Sleep 2.2s and confirm cooldown prevents duplicate alert firing
      .systest.sleepMs 2200;
      cntAl:.sops.hdls[`admin.rdb] "count select from watch_alert where id=`berror_burst, event=`alert";
      rState:.sops.hdls[`admin.ctrl] "first select from .watch.rules[] where id=`berror_burst";
      alerted and (1=cntAl) and (`FIRING=rState`status)
      }]
    .qtx.nil
    ]
  .qtx.nil;
