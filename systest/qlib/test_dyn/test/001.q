
.qtx.testSuiter[`sys_dyn1;`repo`root`lib`file!`systest`qlib`test_dyn`001;"system test for dynamic tables in bf + bus .tick.add.schema propagation: 7 live processes, define/backfill/drop/accept across partition/splay/flat, JSON persistence, live tick->rdb->replay EOD, and gw unpartitioned select"]
  .qtx.before[{
    .import.require`systest;
    .sdyn.ctx:.systest.loadPlant `test_dyn;
    .sdyn.dynDir:.self.btick2,"/systest/plant/test_dyn";
    .systest.stopPlant .sdyn.ctx;
    .os.hdel .sdyn.ctx`dataDir;
    .os.hdel .sdyn.dynDir;
    .systest.startPlant .sdyn.ctx;
    .sdyn.hdls:.systest.waitAllIpc[.sdyn.ctx;15];
    .sdyn.allConnected:not any null value .sdyn.hdls;
    .sdyn.ready:$[.sdyn.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.sdyn.hdls `dev.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.sdyn.hdls `dev.rdb;0];
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.sdyn.hdls `dev.gw;0];
        (0=cBus) and (1<=cRdb) and 2=cGw
        };15];
      0b];
    .bt.md[`ready] .sdyn.ready
    }]
  .qtx.after[{
    if[`hdls in key `.sdyn;.systest.closeHdls .sdyn.hdls];
    if[`ctx in key `.sdyn;
      .systest.stopPlant .sdyn.ctx;
      .os.hdel .sdyn.ctx`dataDir;
      ];
    if[`dynDir in key `.sdyn;.os.hdel .sdyn.dynDir];
    delete sdyn from `.;
    }]
  .qtx.testCase[`dynTableLifecycle;"define, backfill (partition/splay/flat), drop+deleteHdb, accept (JSON + bus), live upd->rdb->replay->hdb, and gw select"][
    .qtx.shouldTrue[`0;"all 7 plant processes started, connected, and backfill ready with allowDynamic=1b";{[ready]
      s:.sdyn.hdls[`dev.backfill] ".bf.summary[]";
      ready and .sdyn.allConnected and (`month=s`partition) and s[`allowDynamic] and (s[`schemaDir] like "*/plant/test_dyn/schemas/dev")
      }]
    .qtx.shouldTrue[`1;"define and backfill pending partition, splay, and flat tables; hdb reloads and gw.select queries all 3 layouts";{
      hb:.sdyn.hdls `dev.backfill;
      hh:.sdyn.hdls `dev.hdb;
      hg:.sdyn.hdls `dev.gw;
      curM:"m"$.z.D;
      prevM:curM - 1;
      / 1. define 3 dynamic tables + 1 scratch table
      dPart:hb (`.bf.define;`dyn_quote;`column`tipe`rattr`hattr`storage!("time,sym,bid,ask";"psff";"sg**";"Sp**";`partition);()!());
      sSample:([]runId:`r1`r2;ts:2#.z.P;score:0.85 0.92;note:("baseline";"v2"));
      dSplay:hb (`.bf.define;`dyn_ledger;sSample;`storage`hattr`tick`rdb`replay!(`splay;"p***";0#`;0#`;0#`));
      fSample:([]k:`alpha`beta;v:1.5 2.5);
      dFlat:hb (`.bf.define;`dyn_cfg;fSample;`storage`hattr`tick`rdb`replay!(`flat;"p*";0#`;0#`;0#`));
      hb (`.bf.define;`dyn_scratch;([]sym:`$();px:0#0f);`storage`tick`rdb`replay!(`splay;0#`;0#`;0#`));
      / 2. backfill all 4 while pending
      jp:hb (`.bf.register;`dyn_quote;prevM;`replace);
      hb (`.bf.push;jp`jobId;([]time:2#"p"$"d"$prevM;sym:`AAPL`GOOG;bid:150.0 2800.0;ask:150.5 2801.0));
      hb (`.bf.commit;jp`jobId);
      js:hb (`.bf.register;`dyn_ledger;`;`replace);
      hb (`.bf.push;js`jobId;sSample);
      hb (`.bf.commit;js`jobId);
      jf:hb (`.bf.register;`dyn_cfg;`;`replace);
      hb (`.bf.push;jf`jobId;fSample);
      hb (`.bf.commit;jf`jobId);
      jsc:hb (`.bf.register;`dyn_scratch;`;`replace);
      hb (`.bf.push;jsc`jobId;([]sym:enlist `TMP;px:enlist 9.9));
      hb (`.bf.commit;jsc`jobId);
      / 3. wait for hdb reload of all 4 dynamic tables
      hdbOk:.systest.waitUntil[{
        ts:@[{x "tables[]"};.sdyn.hdls `dev.hdb;0#`];
        all `dyn_quote`dyn_ledger`dyn_cfg`dyn_scratch in ts
        };15];
      / 4. query all 3 layouts through gw.select (partition range + unpartitioned ` ` + range-on-unpartitioned)
      qPart:hg (`.tick.gw.select;`dyn_quote;prevM;curM);
      qSplay:hg (`.tick.gw.select;`dyn_ledger;`;`);
      qSplayRange:hg (`.tick.gw.select;`dyn_ledger;prevM;curM);
      qFlat:hg (`.tick.gw.select;`dyn_cfg;`;`);
      errs:.systest.checkNoErrors .sdyn.hdls;
      (`pending=dPart`status) and (`splay=dSplay`storage) and (`flat=dFlat`storage) and hdbOk and
      (2=count qPart) and (`AAPL`GOOG~qPart`sym) and
      (2=count qSplay) and (`r1`r2~qSplay`runId) and (("baseline";"v2")~qSplay`note) and (2=count qSplayRange) and
      (2=count qFlat) and (`alpha`beta~qFlat`k) and 0=count errs
      }]
    .qtx.shouldTrue[`2;"drop pending scratch table with deleteHdb:1b removes it from bf and HDB disk and reloads hdb";{
      hb:.sdyn.hdls `dev.backfill;
      dr:hb (`.bf.drop;`dyn_scratch;enlist[`deleteHdb]!enlist 1b);
      goneFromHdb:.systest.waitUntil[{
        ts:@[{x "tables[]"};.sdyn.hdls `dev.hdb;0#`];
        not `dyn_scratch in ts
        };15];
      goneFromBf:not `dyn_scratch in (hb ".bf.summary[]")`tables;
      errs:.systest.checkNoErrors .sdyn.hdls;
      (`dropped=dr`status) and (1=count dr`removed) and goneFromHdb and goneFromBf and 0=count errs
      }]
    .qtx.shouldTrue[`3;"accept writes external schema JSON files (validating cleanly via .plant.validate) and propagates routed tables over bus to tick, rdb, and replay";{
      hb:.sdyn.hdls `dev.backfill;
      ac1:hb (`.bf.accept;`dyn_quote);
      ac2:hb (`.bf.accept;`dyn_ledger);
      ac3:hb (`.bf.accept;`dyn_cfg);
      / wait for bus .tick.add.schema propagation on tick, rdb, and replay
      propOk:.systest.waitUntil[{
        okT:@[{`dyn_quote in x ".tick.t"};.sdyn.hdls `dev.tick;0b];
        okR:@[{(`dyn_quote in x "tables[]") and `dyn_quote in key x ".tick.t"};.sdyn.hdls `dev.rdb;0b];
        okRep:@[{(`dyn_quote in x "tables[]") and `dyn_quote in key x ".tick.t"};.sdyn.hdls `dev.replay;0b];
        okSub:@[{1<=x "count select from .tick.con where tname=`dyn_quote, not null hdl"};.sdyn.hdls `dev.tick;0b];
        okT and okR and okRep and okSub
        };15];
      / verify backfill-only dyn_ledger was NOT pushed into tick/rdb/replay
      notInLive:(not `dyn_ledger in .sdyn.hdls[`dev.tick] ".tick.t") and
                (not `dyn_ledger in .sdyn.hdls[`dev.rdb] "tables[]") and
                (not `dyn_ledger in .sdyn.hdls[`dev.replay] "tables[]");
      / verify written external schema JSONs validate via .plant.validate
      val:.plant.validate `repo`plant`root!(`systest;`test_dyn;`$.self.btick2,"/systest");
      errs:.systest.checkNoErrors .sdyn.hdls;
      (`accepted=ac1`status) and (`accepted=ac2`status) and (`accepted=ac3`status) and
      (not ()~key hsym `$ac1`schemaFile) and (not ()~key hsym `$ac2`schemaFile) and (not ()~key hsym `$ac3`schemaFile) and
      propOk and notInLive and val[`ok] and (all `trade`dyn_quote`dyn_ledger`dyn_cfg in val[`schema]`tname) and 0=count errs
      }]
    .qtx.shouldTrue[`4;"live upd on newly accepted dyn_quote flows tick->rdb->gw merge and persists via replay EOD into hdb";{
      ht:.sdyn.hdls `dev.tick;
      hg:.sdyn.hdls `dev.gw;
      curM:"m"$.z.D;
      prevM:curM - 1;
      / publish 2 live ticks for dyn_quote without restarting any process
      ht "upd[`dyn_quote;([]time:2#.z.P;sym:`MSFT`NVDA;bid:410.0 900.0;ask:410.5 901.0)]";
      gotRdb:.systest.waitUntil[{2=.sdyn.hdls[`dev.rdb] "count dyn_quote"};10];
      / gw merges historical prevM (2 rows) + live curM rdb (2 rows) = 4 rows
      mergedLive:hg (`.tick.gw.select;`dyn_quote;prevM;curM);
      / trigger EOD rollover -> rdb clears, replay saves curM partition, hdb reloads -> 4 rows in HDB!
      rcBefore:.sdyn.hdls[`dev.hdb] ".tick.reloadCnt";
      ht ".bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] .self.proc";
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      rdbCleared:.systest.waitUntil[{0=.sdyn.hdls[`dev.rdb] "count dyn_quote"};10];
      hdbPersisted:.systest.waitUntil[{[rc0;d]
        rc:@[{x ".tick.reloadCnt"};.sdyn.hdls `dev.hdb;0j];
        if[not rc>rc0;:0b];
        4=@[{x "count select from dyn_quote"};.sdyn.hdls `dev.hdb;0]
        }[rcBefore];15];
      mergedAfterEod:hg (`.tick.gw.select;`dyn_quote;prevM;curM);
      errs:.systest.checkNoErrors .sdyn.hdls;
      gotRdb and (4=count mergedLive) and (all `AAPL`GOOG`MSFT`NVDA in mergedLive`sym) and
      rdbCleared and hdbPersisted and (4=count mergedAfterEod) and (all `AAPL`GOOG`MSFT`NVDA in mergedAfterEod`sym) and 0=count errs
      }]
    .qtx.shouldTrue[`5;"restart durability: restarting backfill and rdb automatically reloads accepted schema JSONs and resumes live streaming for accepted tables";{
      / restart backfill and rdb cleanly
      @[hclose;.sdyn.hdls `dev.backfill;{()}]; .sdyn.hdls[`dev.backfill]:0ni;
      @[hclose;.sdyn.hdls `dev.rdb;{()}]; .sdyn.hdls[`dev.rdb]:0ni;
      .systest.stopProc[.sdyn.ctx;`dev;`backfill];
      .systest.stopProc[.sdyn.ctx;`dev;`rdb];
      .systest.startProc[.sdyn.ctx;`dev;`backfill];
      .systest.startProc[.sdyn.ctx;`dev;`rdb];
      bfRow:first select from .sdyn.ctx[`process] where luid=`dev.backfill;
      rdbRow:first select from .sdyn.ctx[`process] where luid=`dev.rdb;
      hBf:.systest.waitIpc[bfRow`host;bfRow`port;15];
      hRdb:.systest.waitIpc[rdbRow`host;rdbRow`port;15];
      if[(null hBf) or null hRdb;:0b];
      .sdyn.hdls[`dev.backfill]:hBf;
      .sdyn.hdls[`dev.rdb]:hRdb;
      / verify backfill reloaded all 4 tables (trade + 3 accepted dynamic tables) as static from JSON
      bfTbls:hBf ".bf.tables[]";
      bfOk:(all `trade`dyn_quote`dyn_ledger`dyn_cfg in bfTbls`tname) and
           (`splay=first exec storage from bfTbls where tname=`dyn_ledger) and
           (`flat=first exec storage from bfTbls where tname=`dyn_cfg) and
           (all `static=bfTbls`status);
      / wait for rdb re-subscription on dyn_quote and verify live tick delivery
      rdbReady:.systest.waitUntil[{
        cSub:@[{x "count select from .tick.con where sub"};.sdyn.hdls `dev.rdb;0];
        tHas:@[{`dyn_quote in x "tables[]"};.sdyn.hdls `dev.rdb;0b];
        (1<=cSub) and tHas
        };15];
      .sdyn.hdls[`dev.tick] "upd[`dyn_quote;([]time:enlist .z.P;sym:enlist `META;bid:enlist 520.0;ask:enlist 520.5)]";
      gotPostRestart:.systest.waitUntil[{1=.sdyn.hdls[`dev.rdb] "count dyn_quote"};10];
      noLedgerInRdb:not `dyn_ledger in .sdyn.hdls[`dev.rdb] "tables[]";
      errs:.systest.checkNoErrors .sdyn.hdls;
      bfOk and rdbReady and gotPostRestart and noLedgerInRdb and 0=count errs
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
