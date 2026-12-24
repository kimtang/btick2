
.qtx.testSuiter[`sys_cdb1;`repo`root`lib`file!`systest`qlib`test_cdb`001;"system test for RDB + CDB + HDB: 9 live processes (bus, tick, rdb w/ rolling trim, replay w/ int-partitioned staging, cdb0, cdb1, hdb, gw, backfill), multi-chunk CDB reload, zero-duplicate 3-tier selectOpt pushdown/aggs, CDB-only & RDB-down fallback, live alter on CDB, and zero-gap EOD"]
  .qtx.before[{
    .import.require`systest;
    .scdb.ctx:.systest.loadPlant `test_cdb;
    .systest.stopPlant .scdb.ctx;
    .os.hdel .scdb.ctx`dataDir;
    .systest.startPlant .scdb.ctx;
    .scdb.hdls:.systest.waitAllIpc[.scdb.ctx;15];
    .scdb.allConnected:not any null value .scdb.hdls;
    / Wait for bus handshakes, rdb subscription, and gw connected to rdb + cdb0 + cdb1 + hdb (4 handles)
    .scdb.ready:$[.scdb.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.scdb.hdls `dev.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.scdb.hdls `dev.rdb;0];
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.scdb.hdls `dev.gw;0];
        (0=cBus) and (1<=cRdb) and 4=cGw
        };20];
      0b];
    .bt.md[`ready] .scdb.ready
    }]
  .qtx.after[{
    if[`hdls in key `.scdb;.systest.closeHdls .scdb.hdls];
    if[`ctx in key `.scdb;
      .systest.stopPlant .scdb.ctx;
      .os.hdel .scdb.ctx`dataDir;
      ];
    delete scdb from `.;
    }]
  .qtx.testCase[`cdbPipeline;"live 9-process RDB + CDB + HDB pipeline"][
    .qtx.shouldTrue[`0;"all 9 processes started, bus handshaked, rdb holds trade+bbo (not cdb_only), and gw connected to rdb+cdb0+cdb1+hdb";{[ready]
      rdbTbls:.scdb.hdls[`dev.rdb] "tables[]";
      gwRoles:.scdb.hdls[`dev.gw] "exec role from .tick.gw.con where not null hdl";
      errs:.systest.checkNoErrors .scdb.hdls;
      ready and .scdb.allConnected and (`trade in rdbTbls) and (`bbo in rdbTbls) and (not `cdb_only in rdbTbls) and
      (1=sum gwRoles=`rdb) and (2=sum gwRoles=`cdb) and (1=sum gwRoles=`hdb) and 0=count errs
      }]
    .qtx.shouldTrue[`1;"multi-log flush writes immutable int-partitioned staging chunks, reloads cdb0+cdb1 via .cdb.reload, round-robins cdb, and untrimmed trade skips CDB";{
      / 1. Seed HDB with yesterday's bbo (2 rows) and trade (2 rows) via backfill
      hb:.scdb.hdls `dev.backfill;
      yest:.z.D - 1;
      j1:hb (`.bf.register;`bbo;yest;`replace);
      hb (`.bf.push;j1`jobId;([]time:("p"$yest)+09:00:00 09:01:00;sym:`SOL`BTC;bid:100.0 50000.0;ask:100.5 50010.0));
      hb (`.bf.commit;j1`jobId);
      j2:hb (`.bf.register;`trade;yest;`replace);
      hb (`.bf.push;j2`jobId;([]time:("p"$yest)+09:00:00 09:01:00;sym:`SOL`BTC;price:100.2 50005.0;size:10 20j));
      hb (`.bf.commit;j2`jobId);
      hdbReady:.systest.waitUntil[{2=@[{if[not x "`bbo in tables[]";:0]; x "count select from bbo"};.scdb.hdls `dev.hdb;0]};15];
      / 2. Stream 3 logs (chunk 0, chunk 1, chunk 2) with a deliberate tie timestamp on bbo row 5 & 6!
      ht:.scdb.hdls `dev.tick;
      tBase:.z.p - 0D00:30:00;
      .scdb.tBase:tBase;
      / Log 0: 2 trade, 3 bbo (t+1,2,3), 1 cdb_only
      ht (`.bt.action;`.tick.upd;`tname`data!(`trade;([]time:tBase + 0D00:00:01 * 1 2;sym:`SOL`BTC;price:101.0 50100.0;size:5 6j)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`bbo;([]time:tBase + 0D00:00:01 * 1 2 3;sym:`SOL`BTC`SOL;bid:101.0 50100.0 102.0;ask:101.5 50110.0 102.5)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`cdb_only;([]time:enlist tBase + 0D00:00:01;sym:enlist `SOL;val:enlist 1.0)));
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      / Log 1: 2 trade, 3 bbo (t+4, 4, 5 -> tie at t+4 splits across maxRows=4!), 1 cdb_only
      ht (`.bt.action;`.tick.upd;`tname`data!(`trade;([]time:tBase + 0D00:00:01 * 4 5;sym:`ETH`SOL;price:3000.0 103.0;size:7 8j)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`bbo;([]time:tBase + 0D00:00:01 * 4 4 5;sym:`BTC`SOL`ETH;bid:50200.0 103.0 3000.0;ask:50210.0 103.5 3005.0)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`cdb_only;([]time:enlist tBase + 0D00:00:04;sym:enlist `BTC;val:enlist 2.0)));
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      / Log 2: 2 trade, 2 bbo (t+6, 7), 1 cdb_only
      ht (`.bt.action;`.tick.upd;`tname`data!(`trade;([]time:tBase + 0D00:00:01 * 6 7;sym:`BTC`ETH;price:50300.0 3010.0;size:9 10j)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`bbo;([]time:tBase + 0D00:00:01 * 6 7;sym:`SOL`BTC;bid:104.0 50300.0;ask:104.5 50310.0)));
      ht (`.bt.action;`.tick.upd;`tname`data!(`cdb_only;([]time:enlist tBase + 0D00:00:06;sym:enlist `ETH;val:enlist 3.0)));
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      / Wait until BOTH cdb0 and cdb1 load all 3 chunks (0, 1, 2) with 8 bbo rows & 3 cdb_only rows!
      cdbsLoaded:.systest.waitUntil[{
        c0:@[{if[not x "`bbo in tables[]";:0]; x "count select from bbo"};.scdb.hdls `dev.cdb0;0];
        c1:@[{if[not x "`bbo in tables[]";:0]; x "count select from bbo"};.scdb.hdls `dev.cdb1;0];
        ch0:@[{count x ".tick.cdb.chunks"};.scdb.hdls `dev.cdb0;0];
        (8=c0) and (8=c1) and 3=ch0
        };20];
      / Verify gw round-robins across both dev.cdb0 and dev.cdb1
      rrLuids:{.scdb.hdls[`dev.gw] ".tick.gw.query[`cdb;\".self.proc`luid\"]"} each til 4;
      rrBoth:all `dev.cdb0`dev.cdb1 in rrLuids;
      / Verify untrimmed trade returns exact 6 rows today (zero duplicates!) and 8 rows across [yest; today]
      trToday:.scdb.hdls[`dev.gw] (`.tick.gw.select;`trade;.z.D;.z.D);
      trAll:.scdb.hdls[`dev.gw] (`.tick.gw.select;`trade;yest;.z.D);
      errs:.systest.checkNoErrors .scdb.hdls;
      hdbReady and cdbsLoaded and rrBoth and (6=count trToday) and (8=count trAll) and (not `int in cols trToday) and 0=count errs
      }]
    .qtx.shouldTrue[`2;"rolling RDB trim + live tail -> zero-duplicate 3-tier gw.select & gw.selectOpt (where/cols pushdown, includeInt, exact post-merge by/aggs)";{
      yest:.z.D - 1;
      tBase:.scdb.tBase;
      / Trim bbo on RDB (maxRows=4 on 8 rows with tie at indices 3/4 = t+4 -> must keep whole timestamps t+5, t+6, t+7 = 3 rows, NOT split t+4!)
      trRes:.scdb.hdls[`dev.rdb] ".tick.rdb.trimTable `bbo";
      wm:.scdb.hdls[`dev.rdb] "first select from .tick.rdb.watermark[] where tname=`bbo";
      / Publish 2 brand-new live rows (NOT rotated yet -> ONLY in RDB, NOT in CDB!)
      ht:.scdb.hdls `dev.tick;
      ht (`.bt.action;`.tick.upd;`tname`data!(`bbo;([]time:tBase + 0D00:00:01 * 8 9;sym:`SOL`ETH;bid:105.0 3020.0;ask:105.5 3025.0)));
      gotLive:.systest.waitUntil[{5=.scdb.hdls[`dev.rdb] "count bbo"};5];
      / Total ground truth for bbo: HDB(yest)=2, CDB(today < t+5)=5, RDB(today >= t+5)=5 -> today=10, [yest;today]=12!
      bboToday:.scdb.hdls[`dev.gw] (`.tick.gw.select;`bbo;.z.D;.z.D);
      bboAll:.scdb.hdls[`dev.gw] (`.tick.gw.select;`bbo;yest;.z.D);
      / Verify exact SOL bids across all 3 tiers: yest(100) + CDB(101,102,103) + RDB(104,105) -> 6 SOL rows, avg=102.5!
      solProj:.scdb.hdls[`dev.gw] (`.tick.gw.selectOpt;`bbo;yest;.z.D;`where`cols!((enlist `sym)!enlist `SOL;`date`sym`bid));
      solAgg:.scdb.hdls[`dev.gw] (`.tick.gw.selectOpt;`bbo;yest;.z.D;`where`by`aggs!(enlist (=;`sym;enlist `SOL);`sym;`n`avgBid!((count;`i);(avg;`bid))));
      / Verify includeInt:1b exposes CDB chunk int (populated on CDB rows, null on RDB rows)
      withInt:.scdb.hdls[`dev.gw] (`.tick.gw.selectOpt;`bbo;.z.D;.z.D;enlist[`includeInt]!enlist 1b);
      / Hardening: date-only projection returns exact 1-col table; nonexistent cols returns empty ();
      / AND backfilling an UNRELATED pending table (chk_other) for today (creating 0-row .Q.chk bbo stub in HDB today!) must NOT drop CDB bbo rows!
      dateOnly:.scdb.hdls[`dev.gw] (`.tick.gw.selectOpt;`bbo;yest;.z.D;enlist[`cols]!enlist enlist `date);
      badColRes:.scdb.hdls[`dev.gw] (`.tick.gw.selectOpt;`bbo;yest;.z.D;enlist[`cols]!enlist enlist `no_such_col);
      hb:.scdb.hdls `dev.backfill;
      hb (`.bf.define;`chk_other;([]time:0#0np;sym:0#`;v:0#0f);enlist[`storage]!enlist `partition);
      jChk:hb (`.bf.register;`chk_other;.z.D;`replace);
      hb (`.bf.push;jChk`jobId;([]time:enlist tBase;sym:enlist `CHK;v:enlist 9.9));
      hb (`.bf.commit;jChk`jobId);
      hdbHasTodayPart:.systest.waitUntil[{.z.D in @[{x ".Q.pv"};.scdb.hdls `dev.hdb;0#0nd]};10];
      bboAfterChkStub:.scdb.hdls[`dev.gw] (`.tick.gw.select;`bbo;yest;.z.D);
      hb (`.bf.drop;`chk_other;enlist[`deleteHdb]!enlist 1b);
      errs:.systest.checkNoErrors .scdb.hdls;
      (wm`trimmed) and (3=trRes`after) and gotLive and (10=count bboToday) and (12=count bboAll) and
      (not `int in cols bboToday) and (`date`sym`bid~cols solProj) and (6=count solProj) and (100 101 102 103 104 105f~asc solProj`bid) and
      (1=count solAgg) and (6=first solAgg`n) and (102.5=first solAgg`avgBid) and
      (`int in cols withInt) and (5=sum not null withInt`int) and (5=sum null withInt`int) and
      ((enlist `date)~cols dateOnly) and (12=count dateOnly) and (()~badColRes) and hdbHasTodayPart and (12=count bboAfterChkStub) and 0=count errs
      }]
    .qtx.shouldTrue[`3;"CDB-only table works cleanly, RDB-down falls back to CDB, and CDB0-down fails over to CDB1";{
      / 1. CDB-only table (not in RDB at all) served cleanly from CDB
      co:.scdb.hdls[`dev.gw] (`.tick.gw.select;`cdb_only;.z.D;.z.D);
      okCdbOnly:(3=count co) and (`BTC`ETH`SOL~asc co`sym);
      / 2. Stop RDB -> gw gracefully serves flushed trade (6 rows) and bbo (8 rows) from CDB without failing!
      @[hclose;.scdb.hdls `dev.rdb;{()}];
      .scdb.hdls[`dev.rdb]:0ni;
      .systest.stopProc[.scdb.ctx;`dev;`rdb];
      gwSawRdbDown:.systest.waitUntil[{0=.scdb.hdls[`dev.gw] "count select from .tick.gw.con where role=`rdb, not null hdl"};10];
      trFallback:.scdb.hdls[`dev.gw] (`.tick.gw.select;`trade;.z.D;.z.D);
      bboFallback:.scdb.hdls[`dev.gw] (`.tick.gw.select;`bbo;.z.D;.z.D);
      / 3. Stop CDB0 -> gw seamlessly fails over to CDB1!
      @[hclose;.scdb.hdls `dev.cdb0;{()}];
      .scdb.hdls[`dev.cdb0]:0ni;
      .systest.stopProc[.scdb.ctx;`dev;`cdb0];
      gwSawCdb0Down:.systest.waitUntil[{1=.scdb.hdls[`dev.gw] "count select from .tick.gw.con where role=`cdb, not null hdl"};10];
      coFailover:.scdb.hdls[`dev.gw] (`.tick.gw.select;`cdb_only;.z.D;.z.D);
      / 4. Restart RDB and CDB0 and wait for full recovery
      .systest.startProc[.scdb.ctx;`dev;`rdb];
      .systest.startProc[.scdb.ctx;`dev;`cdb0];
      rRow:first select from .scdb.ctx[`process] where luid=`dev.rdb;
      cRow:first select from .scdb.ctx[`process] where luid=`dev.cdb0;
      .scdb.hdls[`dev.rdb]:.systest.waitIpc[rRow`host;rRow`port;15];
      .scdb.hdls[`dev.cdb0]:.systest.waitIpc[cRow`host;cRow`port;15];
      recovered:.systest.waitUntil[{
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.scdb.hdls `dev.gw;0];
        cRdb:@[{x "count trade"};.scdb.hdls `dev.rdb;0];
        cCdb0:@[{if[not x "`bbo in tables[]";:0]; x "count select from bbo"};.scdb.hdls `dev.cdb0;0];
        (4=cGw) and (6=cRdb) and (8=cCdb0)
        };20];
      errs:.systest.checkNoErrors .scdb.hdls;
      okCdbOnly and gwSawRdbDown and (6=count trFallback) and (8=count bboFallback) and
      gwSawCdb0Down and (3=count coFailover) and recovered and 0=count errs
      }]
    .qtx.shouldTrue[`4;"live schema evolution (.bf.addCol on trade) migrates int-partitioned staging and reloads CDB0/CDB1 cleanly";{
      hb:.scdb.hdls `dev.backfill;
      altRes:hb (`.bf.addCol;`trade;`fee;"f";`default`writeJson!(0.002;0b));
      / Wait for tick and rdb to receive .tick.alter.schema over bus before publishing post-alter row
      ht:.scdb.hdls `dev.tick;
      okTickAlt:.systest.waitUntil[{@[{`fee in x ".tick.c`trade"};.scdb.hdls `dev.tick;0b]};10];
      okRdbAlt:.systest.waitUntil[{@[{`fee in x "cols trade"};.scdb.hdls `dev.rdb;0b]};10];
      / Publish 1 post-alter trade row and rotate log so replay flushes post-alter chunk + CDB reloads!
      ht (`.bt.action;`.tick.upd;`tname`data!(`trade;([]time:enlist .scdb.tBase + 0D00:00:10;sym:enlist `NVDA;price:enlist 900.0;size:enlist 15j;fee:enlist 0.005)));
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      cdbAltered:.systest.waitUntil[{
        c0:@[{if[not x "`trade in tables[]";:0]; if[not `fee in x "cols trade";:0]; x "count select from trade"};.scdb.hdls `dev.cdb0;0];
        c1:@[{if[not x "`trade in tables[]";:0]; if[not `fee in x "cols trade";:0]; x "count select from trade"};.scdb.hdls `dev.cdb1;0];
        (7=c0) and 7=c1
        };20];
      gwTr:.scdb.hdls[`dev.gw] (`.tick.gw.select;`trade;.z.D;.z.D);
      errs:.systest.checkNoErrors .scdb.hdls;
      (`applied=altRes`status) and okTickAlt and okRdbAlt and cdbAltered and (`fee in cols gwTr) and (7=count gwTr) and (0.005=max gwTr`fee) and 0=count errs
      }]
    .qtx.shouldTrue[`5;"EOD rollover streams multi-chunk staging into HDB via writeFromChunks, transitions CDB off EOD date on .hdb.reload, and gw serves exact totals with 0 errors";{
      yest:.z.D - 1;
      ht:.scdb.hdls `dev.tick;
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      rdbCleared:.systest.waitUntil[{0=.scdb.hdls[`dev.rdb] "count bbo"};10];
      / HDB reloads with all 12 bbo (2 yest + 10 today), 9 trade (2 yest + 7 today), 3 cdb_only
      hdbLoaded:.systest.waitUntil[{
        cb:@[{if[not x "`bbo in tables[]";:0]; x "count select from bbo"};.scdb.hdls `dev.hdb;0];
        ct:@[{if[not x "`trade in tables[]";:0]; x "count select from trade"};.scdb.hdls `dev.hdb;0];
        cc:@[{if[not x "`cdb_only in tables[]";:0]; x "count select from cdb_only"};.scdb.hdls `dev.hdb;0];
        (12=cb) and (9=ct) and 3=cc
        };20];
      / CDB0 & CDB1 transitioned off .z.D on .hdb.reload (minDate = .z.D + 1, unloaded cleanly!)
      cdbUnloaded:.systest.waitUntil[{
        d0:@[{x ".tick.cdb.date"};.scdb.hdls `dev.cdb0;.z.D];
        d1:@[{x ".tick.cdb.date"};.scdb.hdls `dev.cdb1;.z.D];
        m0:@[{x ".tick.cdb.minDate"};.scdb.hdls `dev.cdb0;0nd];
        (null d0) and (null d1) and (.z.D+1)=m0
        };15];
      / Gateway queries return exact HDB totals with zero duplicates!
      gwBbo:.scdb.hdls[`dev.gw] (`.tick.gw.select;`bbo;yest;.z.D);
      gwTr:.scdb.hdls[`dev.gw] (`.tick.gw.select;`trade;yest;.z.D);
      gwCo:.scdb.hdls[`dev.gw] (`.tick.gw.select;`cdb_only;yest;.z.D);
      errs:.systest.checkNoErrors .scdb.hdls;
      rdbCleared and hdbLoaded and cdbUnloaded and (12=count gwBbo) and (9=count gwTr) and (3=count gwCo) and 0=count errs
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
