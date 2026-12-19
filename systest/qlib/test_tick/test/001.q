
.qtx.testSuiter[`sys_tick1;`repo`root`lib`file!`systest`qlib`test_tick`001;"system test for blib/tick + blib/bf: 8 live processes (bus, tick, rdb, replay, hdb0, hdb1, gw, backfill), live pub/sub, rdb restart log replay, EOD -> replay -> multi-hdb reload, gw round-robin + merge, and backfill reject/commit"]
  .qtx.before[{
    .import.require`systest;
    .stck.ctx:.systest.loadPlant `test_tick;
    .systest.stopPlant .stck.ctx;
    .os.hdel .stck.ctx`dataDir;
    .systest.startPlant .stck.ctx;
    .stck.hdls:.systest.waitAllIpc[.stck.ctx;15];
    .stck.allConnected:not any null value .stck.hdls;
    / wait until bus handshakes, rdb subscription, and gw rdb+hdb0+hdb1 handles (3) are all ready
    .stck.ready:$[.stck.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.stck.hdls `dev.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.stck.hdls `dev.rdb;0];
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.stck.hdls `dev.gw;0];
        (0=cBus) and (1<=cRdb) and 3=cGw
        };15];
      0b];
    .bt.md[`ready] .stck.ready
    }]
  .qtx.after[{
    if[`hdls in key `.stck;.systest.closeHdls .stck.hdls];
    if[`ctx in key `.stck;
      .systest.stopPlant .stck.ctx;
      .os.hdel .stck.ctx`dataDir;
      ];
    delete stck from `.;
    }]
  .qtx.testCase[`tickPipeline;"live stream->rdb, gw queries, rdb restart replay, EOD->replay->multi-hdb->gw, and backfill reject/commit"][
    .qtx.shouldTrue[`0;"all 8 plant processes started, bus handshaked, rdb subscribed, gw connected to rdb+hdb0+hdb1, and backfill ready";{[ready]
      bfEmpty:0=@[{x "count trade"};.stck.hdls `dev.backfill;-1];
      ready and .stck.allConnected and bfEmpty
      }]
    .qtx.shouldTrue[`1;"live publish on tick writes TP log, fans out to rdb, and is queryable via gw";{
      ht:.stck.hdls `dev.tick;
      ht "upd[`trade;([]time:2#.z.P;sym:`AAPL`GOOG;price:150.5 2800.25;size:100 50)]";
      gotRdb:.systest.waitUntil[{2=.stck.hdls[`dev.rdb] "count trade"};5];
      gwCnt:.stck.hdls[`dev.gw] ".tick.gw.query[`rdb;\"count trade\"]";
      gwSel:.stck.hdls[`dev.gw] ".tick.gw.select[`trade;.z.D;.z.D]";
      errs:.systest.checkNoErrors .stck.hdls;
      gotRdb and (2=gwCnt) and (2=count gwSel) and (`AAPL`GOOG~gwSel`sym) and 0=count errs
      }]
    .qtx.shouldTrue[`2;"restarting rdb automatically replays TP log from tick and recovers all rows";{
      @[hclose;.stck.hdls `dev.rdb;{()}];
      .stck.hdls[`dev.rdb]:0ni;
      .systest.stopProc[.stck.ctx;`dev;`rdb];
      .systest.startProc[.stck.ctx;`dev;`rdb];
      rdbRow:first select from .stck.ctx[`process] where luid=`dev.rdb;
      hNew:.systest.waitIpc[rdbRow`host;rdbRow`port;15];
      if[null hNew;:0b];
      .stck.hdls[`dev.rdb]:hNew;
      recovered:.systest.waitUntil[{2=.stck.hdls[`dev.rdb] "count trade"};10];
      / verify new live tick also arrives after recovery
      .stck.hdls[`dev.tick] "upd[`trade;([]time:enlist .z.P;sym:enlist `MSFT;price:enlist 410.0;size:enlist 25)]";
      gotLive:.systest.waitUntil[{3=.stck.hdls[`dev.rdb] "count trade"};5];
      recovered and gotLive
      }]
    .qtx.shouldTrue[`3;"EOD rollover clears rdb, replay persists HDB, both hdb0 & hdb1 reload on .hdb.reload, and gw round-robins & merges hdb+rdb";{
      ht:.stck.hdls `dev.tick;
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      rdbCleared:.systest.waitUntil[{0=.stck.hdls[`dev.rdb] "count trade"};10];
      / verify BOTH hdb0 and hdb1 reload on .hdb.reload
      hdbsLoaded:.systest.waitUntil[{
        c0:@[{if[not x "`trade in tables[]";:0]; x "count select from trade"};.stck.hdls `dev.hdb0;0];
        c1:@[{if[not x "`trade in tables[]";:0]; x "count select from trade"};.stck.hdls `dev.hdb1;0];
        (3=c0) and 3=c1
        };15];
      / publish 1 new live row after EOD -> rdb has 1, hdb0/hdb1 have 3
      ht "upd[`trade;([]time:enlist .z.P;sym:enlist `NVDA;price:enlist 900.0;size:enlist 10)]";
      gotNew:.systest.waitUntil[{1=.stck.hdls[`dev.rdb] "count trade"};5];
      gwReady:.systest.waitUntil[{3=.stck.hdls[`dev.gw] "count select from .tick.gw.con where not null hdl"};10];
      / verify gw round-robins across both dev.hdb0 and dev.hdb1
      rrLuids:{.stck.hdls[`dev.gw] ".tick.gw.query[`hdb;\".self.proc`luid\"]"} each til 4;
      rrBoth:(all `dev.hdb0`dev.hdb1 in rrLuids);
      merged:.stck.hdls[`dev.gw] ".tick.gw.select[`trade;.z.D-1;.z.D+1]";
      errs:.systest.checkNoErrors .stck.hdls;
      rdbCleared and hdbsLoaded and gotNew and gwReady and rrBoth and
      (4=count merged) and (all `AAPL`GOOG`MSFT`NVDA in merged`sym) and 0=count errs
      }]
    .qtx.shouldTrue[`4;"backfill reject discards without writing; backfill commit (replace then append) writes HDB and reloads both hdb0 & hdb1";{
      hb:.stck.hdls `dev.backfill;
      bfDate:.z.D - 5;
      / 1. register + push + reject -> memory cleared, HDB unchanged (still 3 rows)
      jRej:hb (`.bf.register;`trade;bfDate;`replace);
      hb (`.bf.push;jRej`jobId;([]time:enlist "p"$bfDate;sym:enlist `BAD;price:enlist 1.0;size:enlist 1));
      hb (`.bf.reject;jRej`jobId;"bad_source");
      rejOk:(0=hb "count trade") and (3=.stck.hdls[`dev.hdb0] "count select from trade");
      / 2. register + push + commit (replace) -> writes 2 rows for bfDate and reloads hdb0 + hdb1
      jRep:hb (`.bf.register;`trade;bfDate;`replace);
      hb (`.bf.push;jRep`jobId;([]time:("p"$bfDate)+00:01:00 00:02:00;sym:`IBM`ORCL;price:180.0 140.0;size:30 40));
      cRep:hb (`.bf.commit;jRep`jobId);
      reloaded1:.systest.waitUntil[{
        c0:@[{x "count select from trade"};.stck.hdls `dev.hdb0;0];
        c1:@[{x "count select from trade"};.stck.hdls `dev.hdb1;0];
        (5=c0) and 5=c1
        };15];
      / 3. register + push + commit (append) -> adds 1 row (`META) to bfDate -> 6 HDB rows, 7 merged via gw
      rc0Before:.stck.hdls[`dev.hdb0] ".tick.reloadCnt";
      rc1Before:.stck.hdls[`dev.hdb1] ".tick.reloadCnt";
      jApp:hb (`.bf.register;`trade;bfDate;`append);
      hb (`.bf.push;jApp`jobId;([]time:enlist ("p"$bfDate)+00:03:00;sym:enlist `META;price:enlist 520.0;size:enlist 15));
      cApp:hb (`.bf.commit;jApp`jobId);
      reloaded2:.systest.waitUntil[{[r0;r1;d]
        rc0:@[{x ".tick.reloadCnt"};.stck.hdls `dev.hdb0;0j];
        rc1:@[{x ".tick.reloadCnt"};.stck.hdls `dev.hdb1;0j];
        if[not (rc0>r0) and rc1>r1;:0b];
        c0:@[{x "count select from trade"};.stck.hdls `dev.hdb0;0];
        c1:@[{x "count select from trade"};.stck.hdls `dev.hdb1;0];
        (6=c0) and 6=c1
        }[rc0Before;rc1Before];15];
      merged:.stck.hdls[`dev.gw] (`.tick.gw.select;`trade;bfDate;.z.D+1);
      bfClean:(0=hb "count trade") and (`rejected`committed`committed~exec status from hb ".bf.status[]");
      errs:.systest.checkNoErrors .stck.hdls;
      rejOk and (`committed=cRep`status) and reloaded1 and (`committed=cApp`status) and (3=cApp`rows) and reloaded2 and bfClean and
      (7=count merged) and (all `IBM`ORCL`META`AAPL`GOOG`MSFT`NVDA in merged`sym) and 0=count errs
      }]
    .qtx.shouldTrue[`5;"resilience: backfill auto-rejects open job on client disconnect, and gw seamlessly fails over to hdb1 when hdb0 stops";{
      / 1. Open temporary IPC handle to backfill, register + push, then drop socket without commit/reject
      bfRow:first select from .stck.ctx[`process] where luid=`dev.backfill;
      hTmp:.systest.waitIpc[bfRow`host;bfRow`port;5];
      if[null hTmp;:0b];
      jTmp:hTmp (`.bf.register;`trade;.z.D-6;`replace);
      hTmp (`.bf.push;jTmp`jobId;([]time:enlist "p"$.z.D-6;sym:enlist `DROP;price:enlist 1.0;size:enlist 1));
      hclose hTmp;
      autoCleared:.systest.waitUntil[{[jid;d]
        hb:.stck.hdls `dev.backfill;
        st:first exec status from hb ".bf.status[]" where jobId=jid;
        (`rejected=st) and 0=hb "count trade"
        }[jTmp`jobId];5];
      / 2. Stop dev.hdb0 -> gw must seamlessly fail over to dev.hdb1 and still return all 7 merged rows
      @[hclose;.stck.hdls `dev.hdb0;{()}];
      .stck.hdls[`dev.hdb0]:0ni;
      .systest.stopProc[.stck.ctx;`dev;`hdb0];
      gwDropped:.systest.waitUntil[{2=.stck.hdls[`dev.gw] "count select from .tick.gw.con where not null hdl"};10];
      servedBy:.stck.hdls[`dev.gw] ".tick.gw.query[`hdb;\".self.proc`luid\"]";
      merged:.stck.hdls[`dev.gw] (`.tick.gw.select;`trade;.z.D-5;.z.D+1);
      aliveHdls:((key .stck.hdls) except `dev.hdb0)#.stck.hdls;
      errs:.systest.checkNoErrors aliveHdls;
      autoCleared and gwDropped and (`dev.hdb1=servedBy) and (7=count merged) and 0=count errs
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
