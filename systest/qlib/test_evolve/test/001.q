
.qtx.testSuiter[`sys_evolve1;`repo`root`lib`file!`systest`qlib`test_evolve`001;"system test for live schema evolution across 7 plant processes: mid-day alter (HDB + JSON + TP ipd[`alter] + live RDB + replay EOD + gw), opt-in push evolution, redefine, and convertStorage"]
  .qtx.before[{
    .import.require`systest;
    .sev.ctx:.systest.loadPlant `test_evolve;
    .sev.dynDir:.self.btick2,"/systest/plant/test_evolve";
    .systest.stopPlant .sev.ctx;
    .os.hdel .sev.ctx`dataDir;
    .os.hdel .sev.dynDir;
    .systest.startPlant .sev.ctx;
    .sev.hdls:.systest.waitAllIpc[.sev.ctx;15];
    .sev.allConnected:not any null value .sev.hdls;
    .sev.ready:$[.sev.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.sev.hdls `dev.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.sev.hdls `dev.rdb;0];
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.sev.hdls `dev.gw;0];
        (0=cBus) and (1<=cRdb) and 2=cGw
        };15];
      0b];
    .bt.md[`ready] .sev.ready
    }]
  .qtx.after[{
    if[`hdls in key `.sev;.systest.closeHdls .sev.hdls];
    if[`ctx in key `.sev;
      .systest.stopPlant .sev.ctx;
      .os.hdel .sev.ctx`dataDir;
      ];
    if[`dynDir in key `.sev;.os.hdel .sev.dynDir];
    delete sev from `.;
    }]
  .qtx.testCase[`liveSchemaEvolution;"mid-day static alter, TP/RDB/Replay EOD, opt-in push evolution, redefine, and convertStorage"][
    .qtx.shouldTrue[`0;"all 7 plant processes started, connected, and backfill ready with allowAlter=1b";{[ready]
      s:.sev.hdls[`dev.backfill] ".bf.summary[]";
      ready and .sev.allConnected and (`date=s`partition) and s[`allowDynamic] and s[`allowAlter]
      }]
    .qtx.shouldTrue[`1;"backfill historical trade partitions and stream pre-alter live ticks into tick -> rdb";{
      hb:.sev.hdls `dev.backfill;
      ht:.sev.hdls `dev.tick;
      hr:.sev.hdls `dev.rdb;
      hh:.sev.hdls `dev.hdb;
      d1:.z.D - 2;
      d2:.z.D - 1;
      / backfill 2 historical partitions
      j1:hb (`.bf.register;`trade;d1;`replace);
      hb (`.bf.push;j1`jobId;([]time:2#"p"$d1;sym:`AAPL`GOOG;price:100.0 200.0;size:10 20j));
      hb (`.bf.commit;j1`jobId);
      j2:hb (`.bf.register;`trade;d2;`replace);
      hb (`.bf.push;j2`jobId;([]time:enlist "p"$d2;sym:enlist `MSFT;price:enlist 300.0;size:enlist 30j));
      hb (`.bf.commit;j2`jobId);
      okHdb:.systest.waitUntil[{@[{(`trade in x "tables[]") and 3=x "count trade"};.sev.hdls `dev.hdb;0b]};10];
      / publish 2 pre-alter live rows to tick -> rdb
      ht (`upd;`trade;([]time:2#.z.P;sym:`NVDA`META;price:900.0 500.0;size:5 15j));
      okRdb:.systest.waitUntil[{@[{2=x "count trade"};.sev.hdls `dev.rdb;0b]};10];
      okHdb and okRdb
      }]
    .qtx.shouldTrue[`2;"mid-day .bf.alter migrates HDB, writes JSON, propagates .tick.alter.schema to tick/rdb, and supports post-alter live upd + gw merge";{
      hb:.sev.hdls `dev.backfill;
      ht:.sev.hdls `dev.tick;
      hr:.sev.hdls `dev.rdb;
      hh:.sev.hdls `dev.hdb;
      hg:.sev.hdls `dev.gw;
      ops:(
        `op`col`tipe`default`after!(`addCol;`fee;"f";0.002;`price);
        `op`oldCol`newCol!(`renameCol;`price;`px);
        `op`col`tipe!(`castCol;`size;"f")
        );
      res:hb (`.bf.alter;`trade;ops;()!());
      / 1. wait for HDB reload with migrated schema
      okHdb:.systest.waitUntil[{@[{(`date`time`sym`px`fee`size~x "cols trade") and 3=x "count trade"};.sev.hdls `dev.hdb;0b]};10];
      / 2. wait for live RDB to migrate its 2 pre-alter intraday rows in place
      okRdbMig:.systest.waitUntil[{@[{(`time`sym`px`fee`size~x "cols trade") and 2=x "count trade"};.sev.hdls `dev.rdb;0b]};10];
      / 3. wait for tick.stream to update .tick.c & rotate log
      okTick:.systest.waitUntil[{@[{(`time`sym`px`fee`size~x ".tick.c`trade") and 1<=x ".tick.nLogFile"};.sev.hdls `dev.tick;0b]};10];
      / 4. publish post-alter live row to tick -> rdb
      ht (`upd;`trade;([]time:enlist .z.P;sym:enlist `AMZN;px:enlist 180.0;fee:enlist 0.005;size:enlist 25.5));
      okPost:.systest.waitUntil[{@[{3=x "count trade"};.sev.hdls `dev.rdb;0b]};10];
      / 5. verify gw.select merges migrated HDB (3 rows) + live migrated RDB (3 rows) = 6 rows!
      merged:hg (`.tick.gw.select;`trade;.z.D-2;.z.D);
      / 6. verify external JSON validates & preserves defaults via .plant.validate
      val:.plant.validate `repo`plant`root!(`systest;`test_evolve;`$.self.btick2,"/systest");
      vRow:first select from val[`schema] where tname=`trade;
      (`applied=res`status) and okHdb and okRdbMig and okTick and okPost and
      (6=count merged) and (`date`time`sym`px`fee`size~cols merged) and
      (0.002~first exec fee from merged where sym=`AAPL) and
      (0.002~first exec fee from merged where sym=`NVDA) and
      (0.005~first exec fee from merged where sym=`AMZN) and
      (25.5~first exec size from merged where sym=`AMZN) and
      (val`ok) and (0.002~vRow[`defaults]`fee)
      }]
    .qtx.shouldTrue[`3;"EOD rollover replays pre-alter log + ipd[`alter] + post-alter log losslessly into HDB and reloads";{
      ht:.sev.hdls `dev.tick;
      hh:.sev.hdls `dev.hdb;
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      / wait for RDB to clear and HDB to reload with all 6 rows (3 historical + 3 intraday today!)
      okRdbClr:.systest.waitUntil[{@[{0=x "count trade"};.sev.hdls `dev.rdb;0b]};15];
      okHdbEod:.systest.waitUntil[{@[{6=x "count trade"};.sev.hdls `dev.hdb;0b]};15];
      hdbAll:hh "select date,sym:value sym,px,fee,size from trade where date=.z.D";
      okRdbClr and okHdbEod and (3=count hdbAll) and (all `NVDA`META`AMZN in hdbAll`sym) and
      (0.002~first exec fee from hdbAll where sym=`NVDA) and
      (0.005~first exec fee from hdbAll where sym=`AMZN) and
      (5.0~first exec size from hdbAll where sym=`NVDA) and
      (25.5~first exec size from hdbAll where sym=`AMZN)
      }]
    .qtx.shouldTrue[`4;"exploration flow: dynamic splay -> opt-in evolve:1b push -> redefine -> convertStorage (splay -> flat -> partition) -> live gw.select";{
      hb:.sev.hdls `dev.backfill;
      hh:.sev.hdls `dev.hdb;
      hg:.sev.hdls `dev.gw;
      / 1. define dynamic splayed table with defaults & backfill initial rows
      samp:([]dt:(.z.D-2;.z.D-1);sym:`P1`P2;score:0.8 0.9;venue:`poly`poly);
      hb (`.bf.define;`exp_sig;samp;`storage`hattr`defaults`tick`rdb`replay!(`splay;"*p**";enlist[`venue]!enlist `poly;0#`;0#`;0#`));
      j1:hb (`.bf.register;`exp_sig;`;`replace);
      hb (`.bf.push;j1`jobId;samp);
      hb (`.bf.commit;j1`jobId);
      / 2. opt-in evolve:1b push: omits `venue (fills default `poly), adds new column `edge (float), passes int 1i for float `score!
      j2:hb (`.bf.register;`exp_sig;`;`mode`evolve!(`append;1b));
      hb (`.bf.push;j2`jobId;([]dt:enlist .z.D-1;sym:enlist `P3;score:enlist 1i;edge:enlist 0.15));
      hb (`.bf.commit;j2`jobId);
      / 3. declarative redefine renaming `score -> `alpha
      newSamp:([]dt:enlist .z.D-1;sym:enlist `P4;alpha:enlist 0.5;venue:enlist `poly;edge:enlist 0.2);
      hb (`.bf.redefine;`exp_sig;newSamp;enlist[`renames]!enlist enlist[`score]!enlist `alpha);
      / 4. convertStorage: splay -> flat -> partition (using partCol:`dt)
      hb (`.bf.convertStorage;`exp_sig;`flat;()!());
      okFlat:.systest.waitUntil[{@[{(`exp_sig in x "tables[]") and (`dt`sym`alpha`venue`edge~x "cols exp_sig") and 3=x "count exp_sig"};.sev.hdls `dev.hdb;0b]};10];
      hb (`.bf.convertStorage;`exp_sig;`partition;enlist[`partCol]!enlist `dt);
      okPart:.systest.waitUntil[{@[{(`date`dt`sym`alpha`venue`edge~x "cols exp_sig") and 3=x "count exp_sig"};.sev.hdls `dev.hdb;0b]};10];
      qRes:hg (`.tick.gw.select;`exp_sig;.z.D-2;.z.D-1);
      ins:hb (`.bf.inspect;`exp_sig);
      okFlat and okPart and (ins`inSync) and (3=count qRes) and (`P1`P2`P3~asc qRes`sym) and
      (0.15~first exec edge from qRes where sym=`P3) and (`poly~first exec venue from qRes where sym=`P3)
      }]
    .qtx.shouldTrue[`5;"restart durability: restarting backfill and rdb after mid-day alter reloads trade.json (with defaults) and resumes live streaming on altered schema";{
      @[hclose;.sev.hdls `dev.backfill;{()}]; .sev.hdls[`dev.backfill]:0ni;
      @[hclose;.sev.hdls `dev.rdb;{()}]; .sev.hdls[`dev.rdb]:0ni;
      .systest.stopProc[.sev.ctx;`dev;`backfill];
      .systest.stopProc[.sev.ctx;`dev;`rdb];
      .systest.startProc[.sev.ctx;`dev;`backfill];
      .systest.startProc[.sev.ctx;`dev;`rdb];
      bfRow:first select from .sev.ctx[`process] where luid=`dev.backfill;
      rdbRow:first select from .sev.ctx[`process] where luid=`dev.rdb;
      hBf:.systest.waitIpc[bfRow`host;bfRow`port;15];
      hRdb:.systest.waitIpc[rdbRow`host;rdbRow`port;15];
      if[(null hBf) or null hRdb;:0b];
      .sev.hdls[`dev.backfill]:hBf;
      .sev.hdls[`dev.rdb]:hRdb;
      bfTbls:hBf ".bf.tables[]";
      tRow:first select from bfTbls where tname=`trade;
      bfOk:(`time`sym`px`fee`size~tRow`column) and ("psfff"~tRow`tipe) and (0.002~tRow[`defaults]`fee);
      rdbReady:.systest.waitUntil[{
        cSub:@[{x "count select from .tick.con where sub"};.sev.hdls `dev.rdb;0];
        colsOk:@[{`time`sym`px`fee`size~x "cols trade"};.sev.hdls `dev.rdb;0b];
        (1<=cSub) and colsOk
        };15];
      .sev.hdls[`dev.tick] (`upd;`trade;([]time:enlist .z.P;sym:enlist `TSLA;px:enlist 250.0;fee:enlist 0.003;size:enlist 12.5));
      gotPost:.systest.waitUntil[{@[{1<=x "count select from trade where sym=`TSLA"};.sev.hdls `dev.rdb;0b]};10];
      bfOk and rdbReady and gotPost
      }]
    .qtx.shouldTrue[`6;"all 7 plant processes recorded zero unexpected errors";{
      0=count .systest.checkNoErrors .sev.hdls
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
