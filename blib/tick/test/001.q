
.qtx.testSuiter[`tick1;`repo`root`lib`file!`btick2`blib`tick`001;"test blib/tick helpers, stream logging/EOD, hft publish, sub replay/EOD, legacy .u.sub, replay init, and hdb"]
  .qtx.before[{
    .tkt.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .tkt.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .tkt.savedSelfSchema:$[`schema in key `.self;.self.schema;(::)];
    .tkt.savedUpd:$[`upd in key `.;get `upd;(::)];
    .tkt.savedIpd:$[`ipd in key `.;get `ipd;(::)];
    .tkt.tmp:.self.normPath[.self.userTmp],"/tkt_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`pm3;
    lr:.import.module`tick;
    .tkt.jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";"42000");
      `process`schema!(
        `tick`rdb`replay`hdb1`hdb2`cdb1`cdb2!(
          `lib`arg!("setPort,tick.stream,tick.hft";enlist[`setPort]!enlist enlist[`port.j]!enlist 42001f);
          `lib`arg!("setPort,tick.sub";enlist[`setPort]!enlist enlist[`port.j]!enlist 42002f);
          `lib`arg!("setPort,tick.replay";enlist[`setPort]!enlist enlist[`port.j]!enlist 42003f);
          `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42004f);
          `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42005f);
          `lib`arg!("setPort,tick.cdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42006f);
          `lib`arg!("setPort,tick.cdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42007f)
          );
        enlist[`tkt_trade]!enlist `column`tipe`storage.s!("time,sym,price,size";"psfj";"partition")
        )
      );
    .tkt.pArg:`repo`plant`root`jobj!(`btick2;`tktplant;`$.tkt.tmp;.tkt.jobj);
    .tkt.process:.plant.process .tkt.pArg;
    .tkt.schema:0!.plant.schema .tkt.pArg;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    if[`l in key `.tick;@[hclose;.tick.l;{()}]];
    delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) like ".tick.*";
    .os.hdel .tkt.tmp;
    {if[x in key `.;![`.;();0b;enlist x]]} each `tkt_trade`tkt_quote`tkt_bus_tbl`tkt_other_env`tkt_splay_tbl`tkt_zero_tbl`tkt_drop_me;
    $[(::)~.tkt.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.tkt.savedSelfProc];
    $[(::)~.tkt.savedSelfProcess;if[`process in key `.self;delete process from `.self];.self.process:.tkt.savedSelfProcess];
    $[(::)~.tkt.savedSelfSchema;if[`schema in key `.self;delete schema from `.self];.self.schema:.tkt.savedSelfSchema];
    $[(::)~.tkt.savedUpd;if[`upd in key `.;delete upd from `.];`upd set .tkt.savedUpd];
    $[(::)~.tkt.savedIpd;if[`ipd in key `.;delete ipd from `.];`ipd set .tkt.savedIpd];
    delete tkt from `.;
    }]
  .qtx.testCase[`tickHelpers;"tick.q addTime, addDate, addCols, summary, and gw"][
    .qtx.shouldTrue[`0;"tick loaded cleanly and summary lists helpers";{[loadResult]
      (null loadResult`error) and all `addTime`addDate`addCols`normClock`resolveClock`todayFor`today`eodScheduleAt in .tick.summary[]
      }]
    .qtx.shouldTrue[`0b;"UTC clock helpers (resolveClock, todayFor, eodScheduleAt, dbmaint.part.todayFor) align stream/cdb/gw EOD boundaries cleanly";{
      pUtc:`clock`arg!(`utc;()!());
      pArgUtc:`clock`arg!(`local;`tick`x!((enlist[`clock]!enlist "utc");0));
      pBad:`clock`arg!(`mars;()!());
      okRes:(`utc=.tick.resolveClock pUtc) and (`utc=.tick.resolveClock pArgUtc) and (`local=.tick.resolveClock pBad);
      okToday:(.z.d=.tick.todayFor `utc) and (.z.D=.tick.todayFor `local) and
        (.z.d=.dbmaint.part.todayFor[`date;`utc]) and (.z.D=.dbmaint.part.todayFor[`date;`local]);
      / Verify eodScheduleAt converts UTC midnight rollover into local .z.P clock using exact (.z.P - .z.p) offset
      dt:2026.12.24; eodT:23:59:59.999;
      locSched:.tick.eodScheduleAt[dt;eodT;`local];
      utcSched:.tick.eodScheduleAt[dt;eodT;`utc];
      diffNs:abs ("j"$utcSched - locSched) - ("j"$.z.P - .z.p);
      okSched:(locSched=("p"$dt)+"n"$eodT) and diffNs < 1000000000j;
      / Verify gw.init picks up env UTC clock
      .import.module`tick.gw;
      pGw:first select from .tkt.process where proc=`hdb1;
      pGw[`clock]:`utc;
      .bt.action[`.tick.gw.init] `process`proc0!(.tkt.process;pGw);
      okGw:`utc=.tick.gw.clock;
      .tick.gw.clock:`local; .tick.clock:`local;
      okRes and okToday and okSched and okGw
      }]
    .qtx.shouldTrue[`1;"addTime and addDate handle list, table, and dict";{
      t:([]sym:`a`b;px:1 2f);
      d:`sym`px!(`a;1f);
      l:(`a;1f);
      (`time=first cols .tick.addTime t) and (`time=first key .tick.addTime d) and (3=count .tick.addTime l) and
      (`date=first cols .tick.addDate t) and (`date=first key .tick.addDate d) and (3=count .tick.addDate l)
      }]
    .qtx.shouldTrue[`2;"addCols converts list, dict, and table using .tick.c";{
      .tick.c:enlist[`tkt_trade]!enlist `sym`px;
      t1:.tick.addCols[`tkt_trade;(`a;1f)];
      t2:.tick.addCols[`tkt_trade;(`a`b;1 2f)];
      t3:.tick.addCols[`tkt_trade;`sym`px!(`a;1f)];
      t4:.tick.addCols[`tkt_trade;([]sym:`a`b;px:1 2f)];
      (1=count t1) and (2=count t2) and (1=count t3) and (2=count t4)
      }]
    .qtx.shouldTrue[`3;"tick.gw initializes rdb/hdb backend routing table, round-robins, handles stale dead handles, and validates select/unenum";{
      .import.module`tick.gw;
      pGw:first select from .tkt.process where proc=`tick;
      .bt.action[`.tick.gw.init] `process`proc0!(.tkt.process;pGw);
      s:.tick.gw.summary[];
      picks:.tick.gw.pickHdl each 3#enlist 10 20i;
      emptyPick:null .tick.gw.pickHdl 0#0i;
      rot:.tick.gw.rotateHdls 10 20 30i;
      / stale handle not in .z.W gets marked null and raises unavailable
      update hdl:9999i from `.tick.gw.con where role=`rdb;
      staleErr:@[{.tick.gw.query[`rdb;"1+1"]};::;{`$x}];
      clearedDead:all null exec hdl from .tick.gw.con where role=`rdb;
      / select validation & unenum on keyed table + nested enum list
      invPart:@[{.tick.gw.select[`tkt_trade;0nd;.z.D]};::;{`$x}];
      unpartEmpty:()~.tick.gw.select[`tkt_trade;`;`];
      revRange:()~.tick.gw.select[`tkt_trade;.z.D+1;.z.D];
      .tick.gw.partition:`month;
      revMonth:()~.tick.gw.select[`tkt_trade;2026.12m;2026.01m];
      .tick.gw.partition:`year;
      revYear:()~.tick.gw.select[`tkt_trade;2027i;2025i];
      .tick.gw.partition:`date;
      `tkt_dom set `A`B`C;
      uTbl:.tick.gw.unenum 1!([]k:`x`y;s:`tkt_dom?`A`B;sl:(`tkt_dom?`A`C;`tkt_dom?enlist `B));
      delete tkt_dom from `.;
      (5=count s) and (all `rdb`cdb`hdb in exec role from s) and (10 20 10i~picks) and emptyPick and (3=count rot) and
      (`.tick.gw.unavailable=staleErr) and clearedDead and (`.tick.gw.invalid_partition=invPart) and unpartEmpty and revRange and revMonth and revYear and
      (11h=type uTbl`s) and (`A`B~uTbl`s) and (`A`C~first uTbl`sl)
      }]
    .qtx.shouldTrue[`4;"tick.gw.normWhere handles dict filters, ranges, and functional parse trees; mergeTables merges safely";{
      w1:.tick.gw.normWhere (enlist `sym)!enlist `AAPL;
      w2:.tick.gw.normWhere `sym`time!(`AAPL`GOOG;2026.12.24D09:00:00.0 2026.12.24D10:00:00.0);
      w3:.tick.gw.normWhere (=;`sym;enlist `MSFT);
      w4:.tick.gw.normWhere enlist (>;`price;100f);
      w0:.tick.gw.normWhere ()!();
      badW:@[{.tick.gw.normWhere 42};::;{`$x}];
      badKeyed:@[{.tick.gw.normWhere 1!([]a:`x`y;b:1 2)};::;{`$x}];
      badOpts:@[{.tick.gw.selectOpt[`tkt_trade;.z.D;.z.D;42]};::;{`$x}];
      badCols:@[{.tick.gw.selectOpt[`tkt_trade;.z.D;.z.D;enlist[`cols]!enlist 123]};::;{`$x}];
      stW:.tick.gw.stripPartWhere[((-1_((within;`date;(.z.D;.z.D));(=;`sym;enlist `AAPL))),enlist (=;`sym;enlist `AAPL));`date];
      / dead handle cleanup inside hdbExec/rdbExec/cdbExec
      update hdl:9998i from `.tick.gw.con where role=`cdb;
      cDead:.tick.gw.cdbExec[enlist 9998i;`tname`pcol`sp`ep`unpart`hdbParts`rdbMeta`wc`cols`incInt`addPcol!(`tkt_trade;`date;.z.D;.z.D;0b;();`ok`hasT`trimmed`minTime!(0b;0b;0b;0np);();0#`;0b;1b)];
      cdbCleared:all null exec hdl from .tick.gw.con where role=`cdb;
      m1:.tick.gw.mergeTables (();([]a:1 2;b:10 20);([]a:enlist 3;b:enlist 30));
      m0:.tick.gw.mergeTables (();0#([]a:1 2);());
      (1=count w1) and (2=count w2) and ("within"~string first w2 1) and (1=count w3) and (1=count w4) and (0=count w0) and
      (`.tick.gw.invalid_where=badW) and (`.tick.gw.invalid_where=badKeyed) and (`.tick.gw.invalid_opts=badOpts) and (`.tick.gw.invalid_cols=badCols) and
      (1=count stW) and (not cDead`ok) and cdbCleared and (3=count m1) and (0=count m0)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`tickStreamHftLegacy;"tick.stream + tick.hft + tick.legacy logging, rotation, EOD, and .u.sub"][
    .qtx.shouldTrue[`0;"stream init creates log file, hft upd logs & handles 0 subs, legacy .u.sub filters, cLogFile & eod roll cleanly";{
      .import.module`tick.stream;
      .import.module`tick.hft;
      .import.module`tick.legacy;
      pTick:first select from .tkt.process where proc=`tick;
      .self.proc:pTick; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema!(pTick;.tkt.schema);
      okLog:(.tick.L~key .tick.L) and (0=.tick.nLogFile);
      / publish with zero subscribers (must not fail on -25!)
      upd[`tkt_trade;([]time:enlist .z.P;sym:enlist `AAPL;price:enlist 150f;size:enlist 100)];
      upd[`tkt_trade;([]time:enlist .z.P;sym:enlist `GOOG;price:enlist 2800f;size:enlist 50)];
      okCounts:(3=.tick.i) and 3=.tick.j;
      / test legacy .u.sub filter selector
      .u.sub[`tkt_trade;enlist `AAPL];
      selFn:last exec sel from .tick.con where tname=`tkt_trade;
      filt:selFn ([]sym:`AAPL`GOOG;price:1 2f);
      / test .tick.sub, .tick.pc, .tick.askForLogs, and .tick.add.schema
      subCon:enlist `env`proc`tname!(`dev;`rdb;`tkt_trade);
      subRes:.bt.action[`.tick.sub] `uid`con!(`dev.rdb;subCon);
      askRes:.bt.action[`.tick.askForLogs] .bt.md[`payload] enlist pTick;
      .bt.action[`.tick.pc] .bt.md[`zw] 0i;
      extraSchema:first update tname:`tkt_quote from .tkt.schema;
      .bt.action[`.tick.add.schema] extraSchema;
      okExtra:(`L in key subRes) and (`.tick.logFiles~askRes`topic) and (`tkt_quote in .tick.t);
      / rotate log file and verify old log file recorded
      firstLog:.tick.L;
      .tkt.savedLog:firstLog;
      .bt.action[`.tick.stream.cLogFile] .bt.md[`proc0] pTick;
      okRot:(1=.tick.nLogFile) and firstLog in .tick.logFiles;
      / trigger EOD rollover
      dBefore:.tick.d;
      eodRes:.bt.action[`.tick.stream.eod] .bt.md[`proc0] pTick;
      @[hclose;.tick.l;{()}];
      .tick.l:0ni;
      okLog and okCounts and (enlist[`AAPL]~filt`sym) and okExtra and okRot and ((dBefore+1)=.tick.d) and `.tick.eod~eodRes`topic
      }]
    .qtx.nil
    ]
  .qtx.testCase[`tickSubReplayHdb;"tick.sub RDB replay & EOD reset, tick.replay init, and tick.hdb init"][
    .qtx.shouldTrue[`0;"tick.sub initializes tables, replays TP log file, calls getLogFiles, and clears on EOD";{
      .import.module`tick.sub;
      pRdb:first select from .tkt.process where proc=`rdb;
      pTick:first select from .tkt.process where proc=`tick;
      .self.proc:pRdb; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdb;.tkt.schema;.tkt.process);
      lg:.tick.getLogFiles[];
      / replay the TP log file created in the previous testCase!
      -11!.tkt.savedLog;
      cntAfterReplay:count get `tkt_trade;
      / trigger EOD clear
      .bt.action[`.tick.eod] .bt.md[`payload] enlist pTick;
      cntAfterEod:count get `tkt_trade;
      (1=count lg) and (2=cntAfterReplay) and 0=cntAfterEod
      }]
    .qtx.shouldTrue[`1;"tick.replay initializes schemas, queues logFiles, replays TP log to staging, and waitForTick emits askForLogs";{
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      pTick:first select from .tkt.process where proc=`tick;
      .self.proc:pRep; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRep;.tkt.schema;.tkt.process);
      symP:`$.bt.print["%hdbPath%/root/%symFile%"] .tick;
      parP:`$.bt.print["%hdbPath%/root/par.txt"] .tick;
      wt:.bt.action[`.tick.waitForTick] ()!();
      .bt.action[`.tick.logFiles] .bt.md[`payload] enlist pTick,`d`logFiles!(.z.D;enlist .tkt.savedLog);
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.replay.loop~/:{[a] @[{x 0};a;`]} each arg;
      .bt.action[`.tick.replay.loop] ()!();
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.replay.loop~/:{[a] @[{x 0};a;`]} each arg;
      replayedOk:(1=count .tick.files) and first .tick.files`replay;
      stagedDir:.Q.dd[.tick.hdbPath;`staging,.z.D];
      stagedOk:0<count key stagedDir;
      (`devsym~.tick.symFile) and (`odevsym~.tick.osymFile) and (symP~key symP) and (parP~key parP) and (0<count .tick.hattr) and
      (`.tick.askForLogs~wt`topic) and replayedOk and stagedOk
      }]
    .qtx.shouldTrue[`2;"tick.hdb initializes hdb path, env, summary, and safely guards .hdb.reload/.replay.eod payloads";{
      .import.module`tick.hdb;
      pHdb:first select from .tkt.process where proc=`hdb1;
      .bt.action[`.tick.hdb.init] `process`proc0`schema!(.tkt.process;pHdb;.tkt.schema);
      hs:.tick.hdb.summary[];
      iffFn:(.bt.sel[`.hdb.reload]`iff)`fnc;
      okBadTbl:not iffFn ([]other:enlist `dev);
      okWrongEnv:not iffFn enlist[`env]!enlist `prod;
      okRightEnv:iffFn enlist[`env]!enlist `dev;
      okBatchEnv:iffFn ([]env:`prod`dev);
      (.tick.hdbDir like "*/dev/hdb") and (`dev=.tick.env) and (`dev.replay in .tick.replay) and
      (0j=hs`reloadCnt) and okBadTbl and okWrongEnv and okRightEnv and okBatchEnv
      }]
    .qtx.shouldTrue[`3;"bus .tick.add.schema propagates cleanly to tick.stream, tick.sub (RDB), and tick.replay with env/routing filters";{
      baseRow:first .tkt.schema;
      busRow:baseRow,`tname`column`tipe`rattr`hattr!(`tkt_bus_tbl;`time`sym`score;"psf";"sg*";"Sp*");
      splayRow:baseRow,`tname`column`tipe`rattr`hattr`storage!(`tkt_splay_tbl;`sym`val;"sf";"g*";"p*";`type`mode!`splay`auto);
      wrongEnvRow:baseRow,`env`tname!(`prod;`tkt_other_env);
      busMsg:`topic`payload!(`.tick.add.schema;(busRow;splayRow;wrongEnvRow));
      / unwrapSchemas handles bus batch payload
      unw:.tick.unwrapSchemas busMsg;
      / 1. tick.stream
      .import.module`tick.stream;
      pTick:first select from .tkt.process where proc=`tick;
      .self.proc:pTick; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema!(pTick;.tkt.schema);
      .bt.action[`.tick.add.schema] busMsg;
      okStream:(`tkt_bus_tbl in .tick.t) and (`tkt_splay_tbl in .tick.t) and (not `tkt_other_env in .tick.t) and (`time`sym`score~.tick.c`tkt_bus_tbl);
      @[hclose;.tick.l;{()}]; .tick.l:0ni;
      / 2. tick.sub (RDB): exact columns (no bogus date col), upd works immediately
      .import.module`tick.sub;
      pRdb:first select from .tkt.process where proc=`rdb;
      .self.proc:pRdb; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdb;.tkt.schema;.tkt.process);
      .bt.action[`.tick.add.schema] busMsg;
      upd[`tkt_bus_tbl;([]time:enlist .z.P;sym:enlist `AAPL;score:enlist 9.5)];
      okSub:(`tkt_bus_tbl in tables[]) and (`time`sym`score~cols get `tkt_bus_tbl) and (1=count get `tkt_bus_tbl) and (not `tkt_other_env in key .tick.t);
      / 3. tick.replay: exact schema columns (no physical int col; chunks use int partition dir) + storage type tracked
      delete tkt_bus_tbl, tkt_splay_tbl from `.;
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      .self.proc:pRep; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRep;.tkt.schema;.tkt.process);
      .bt.action[`.tick.add.schema] busMsg;
      okRep:(`tkt_bus_tbl in tables[]) and (`time`sym`score~cols get `tkt_bus_tbl) and (`splay=.tick.storage`tkt_splay_tbl) and (not `tkt_other_env in key .tick.t);
      (3=count unw) and okStream and okSub and okRep
      }]
    .qtx.shouldTrue[`4;"hardening: zero-static-schema replay onboarding adds tick to .tick.con, malformed .tick.add.schema ignored, and .hdb.reload action=`drop unloads table";{
      baseRow:first .tkt.schema;
      zeroRow:baseRow,`tname`column`tipe`rattr`hattr`storage!(`tkt_zero_tbl;`time`sym`px;"psf";"sg*";"Sp*";`type`mode!`flat`auto);
      / 1. tick.replay initialized with 0 static schemas -> .tick.add.schema adds tick to .tick.con
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      .self.proc:pRep; .self.process:.tkt.process; .self.schema:0#.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRep;0#.tkt.schema;.tkt.process);
      conBefore:count .tick.con;
      / malformed payload must be safely ignored
      .bt.action[`.tick.add.schema] `topic`payload!(`.tick.add.schema;enlist (enlist `bogus)!enlist 1);
      / valid schema adds table AND registers tick in .tick.con
      .bt.action[`.tick.add.schema] `topic`payload!(`.tick.add.schema;enlist zeroRow);
      conAfter:count .tick.con;
      okZeroRep:(0=conBefore) and (1=conAfter) and (`tkt_zero_tbl in tables[]) and (`flat=.tick.storage`tkt_zero_tbl);
      / 2. tick.hdb .hdb.reload with action=`drop unloads table from `.` (ignores wrong env)
      .import.module`tick.hdb;
      pHdb:first select from .tkt.process where proc=`hdb1;
      .bt.action[`.tick.hdb.init] `process`proc0`schema!(.tkt.process;pHdb;.tkt.schema);
      `tkt_drop_me set ([]a:1 2);
      .bt.action[`.hdb.reload] .bt.md[`payload] `env`action`tname!(`prod;`drop;`tkt_drop_me);
      stillThere:`tkt_drop_me in key `.;
      .bt.action[`.hdb.reload] .bt.md[`payload] `env`action`tname!(`dev;`drop;`tkt_drop_me);
      unloaded:not `tkt_drop_me in key `.;
      okZeroRep and stillThere and unloaded
      }]
    .qtx.shouldTrue[`5;"live .tick.alter.schema + ipd[`alter] propagation across tick.stream (log marker + rotation), tick.sub (live in-memory migrate + mid-day restart replay), tick.replay (staging alter + EOD), and tick.hdb convertStorage unload";{
      baseRow:first .tkt.schema;
      altOps:(`op`col`tipe`default!(`addCol;`fee;"f";0.002);`op`oldCol`newCol!(`renameCol;`price;`px);`op`col`tipe!(`castCol;`size;"f"));
      newRow:baseRow,`column`tipe`rattr`hattr`defaults!(`time`sym`px`size`fee;"psfff";"sg***";"Sp***";enlist[`fee]!enlist 0.002);
      altEvt:`alterUid`env`tname`schema`ops`storageBefore`storageAfter!(first -1?0Ng;`dev;`tkt_trade;newRow;altOps;`partition;`partition);
      busAlt:`topic`payload!(`.tick.alter.schema;enlist altEvt);
      unw:.tick.unwrapAlters busAlt;
      / 1. tick.stream: log pre-alter upd -> receive .tick.alter.schema (logs ipd[`alter] + rotates!) -> log post-alter upd
      .import.module`tick.stream;
      .import.module`tick.hft;
      pTick:first select from .tkt.process where proc=`tick;
      .self.proc:pTick; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema!(pTick;.tkt.schema);
      log0:.tick.L;
      upd[`tkt_trade;([]time:enlist 2026.05.01D09:00:00.0;sym:enlist `AAPL;price:enlist 150.0;size:enlist 10j)];
      rotTweet:.bt.action[`.tick.alter.schema] busAlt;
      log1:.tick.L;
      upd[`tkt_trade;([]time:enlist 2026.05.01D09:05:00.0;sym:enlist `GOOG;px:enlist 2800.0;size:enlist 20.5;fee:enlist 0.005)];
      @[hclose;.tick.l;{()}]; .tick.l:0ni;
      okStream:(log0<>log1) and (`.tick.logFiles~rotTweet`topic) and (`time`sym`px`size`fee~.tick.c`tkt_trade);
      / 2. tick.sub (live RDB): receives pre-alter upd, then .tick.alter.schema migrates live rows in place, then post-alter upd, plus idempotent duplicate alter ignored!
      .import.module`tick.sub;
      pRdb:first select from .tkt.process where proc=`rdb;
      .self.proc:pRdb; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdb;.tkt.schema;.tkt.process);
      upd[`tkt_trade;([]time:enlist 2026.05.01D09:00:00.0;sym:enlist `AAPL;price:enlist 150.0;size:enlist 10j)];
      .bt.action[`.tick.alter.schema] busAlt;
      .bt.action[`.tick.alter.schema] busAlt; / duplicate alterUid -> no-op
      upd[`tkt_trade;([]time:enlist 2026.05.01D09:05:00.0;sym:enlist `GOOG;px:enlist 2800.0;size:enlist 20.5;fee:enlist 0.005)];
      rdbLive:get `tkt_trade;
      okRdbLive:(2=count rdbLive) and (`time`sym`px`size`fee~cols rdbLive) and (150.0 2800.0~rdbLive`px) and (10.0 20.5~rdbLive`size) and (0.002 0.005~rdbLive`fee);
      / 3. tick.sub (mid-day restart with NEW schema): replays log0 (pre-alter + ipd[`alter]) then log1 (post-alter) losslessly!
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdb;enlist newRow;.tkt.process);
      .tick.replaying:1b;
      -11!log0;
      -11!log1;
      .tick.replaying:0b;
      rdbRestart:get `tkt_trade;
      okRdbRestart:(2=count rdbRestart) and (`time`sym`px`size`fee~cols rdbRestart) and (150.0 2800.0~rdbRestart`px) and (10.0 20.5~rdbRestart`size) and (0.002 0.005~rdbRestart`fee);
      / 4. tick.replay: clean staging dir first, replay log0 (pre-alter + ipd[`alter]) and log1 (post-alter) -> stages cleanly with migrated schema!
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      .self.proc:pRep; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRep;.tkt.schema;.tkt.process);
      .dbmaint.rm .Q.dd[.tick.hdbPath;`staging,.z.D];
      .bt.action[`.tick.alter.schema] busAlt;
      .bt.action[`.tick.logFiles] .bt.md[`payload] enlist pTick,`d`logFiles!(.z.D;(log0;log1));
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.replay.loop~/:{[a] @[{x 0};a;`]} each arg;
      .bt.action[`.tick.replay.loop] ()!();
      .bt.action[`.tick.replay.loop] ()!();
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.replay.loop~/:{[a] @[{x 0};a;`]} each arg;
      stBase:.Q.dd[.tick.hdbPath;(`staging;.z.D)];
      chList:.dbmaint.part.listChunks[stBase;`tkt_trade];
      stSym:get .Q.dd[stBase;.tick.symFile];
      srcDirs:{[sd;c] .Q.dd[sd;(c;`tkt_trade)]}[stBase;] each chList;
      stTbl:.dbmaint.part.readChunks[srcDirs;`time`sym`px`size`fee;stSym];
      okRep:(2=count chList) and (2=count stTbl) and (150.0 2800.0~stTbl`px) and (10.0 20.5~stTbl`size) and (0.002 0.005~stTbl`fee);
      / 5. tick.hdb .hdb.reload action=`convertStorage unloads table var cleanly
      .import.module`tick.hdb;
      pHdb:first select from .tkt.process where proc=`hdb1;
      .bt.action[`.tick.hdb.init] `process`proc0`schema!(.tkt.process;pHdb;.tkt.schema);
      `tkt_drop_me set ([]a:1 2);
      .bt.action[`.hdb.reload] .bt.md[`payload] `env`action`tname!(`dev;`convertStorage;`tkt_drop_me);
      okHdbConv:not `tkt_drop_me in key `.;
      / 6. Hardening: type-only castCol alter (same column names!) mid-day RDB & replay restart alignment via ipd[`info]
      castOps:enlist `op`col`tipe!(`castCol;`size;"f");
      castRow:baseRow,`tipe`defaults!("psff";()!());
      castEvt:`alterUid`env`tname`schema`ops`storageBefore`storageAfter!(first -1?0Ng;`dev;`tkt_trade;castRow;castOps;`partition;`partition);
      .import.module`tick.stream;
      .import.module`tick.hft;
      .self.proc:pTick; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema!(pTick;.tkt.schema);
      cLog0:.tick.L;
      upd[`tkt_trade;([]time:enlist 2026.05.02D09:00:00.0;sym:enlist `IBM;price:enlist 120.0;size:enlist 50j)];
      .bt.action[`.tick.alter.schema] `topic`payload!(`.tick.alter.schema;enlist castEvt);
      cLog1:.tick.L;
      upd[`tkt_trade;([]time:enlist 2026.05.02D09:05:00.0;sym:enlist `ORCL;price:enlist 140.0;size:enlist 75.5)];
      @[hclose;.tick.l;{()}]; .tick.l:0ni;
      / RDB restarts mid-day with NEW float-size schema and replays cLog0 (long size + ipd[`alter]) + cLog1 (float size)
      .import.module`tick.sub;
      .self.proc:pRdb; .self.process:.tkt.process; .self.schema:enlist castRow;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdb;enlist castRow;.tkt.process);
      .tick.replaying:1b;
      -11!cLog0;
      -11!cLog1;
      .tick.replaying:0b;
      castRdb:get `tkt_trade;
      okCastRestart:(2=count castRdb) and (50.0 75.5~castRdb`size) and (9h=type castRdb`size);
      (1=count unw) and okStream and okRdbLive and okRdbRestart and okRep and okHdbConv and okCastRestart
      }]
    .qtx.shouldTrue[`6;"tick.sub opt-in rolling trim preserves whole-timestamp boundaries, tracks watermarks, filters replay, and resets on EOD";{
      .import.module`tick.sub;
      pRdb:first select from .tkt.process where proc=`rdb;
      pTick:first select from .tkt.process where proc=`tick;
      trimArg:(enlist `tick)!enlist (enlist `trim)!enlist `interval`replayFilter`tables!("0D00:05:00";1b;(enlist `tkt_trade)!enlist `window`maxRows!("0D02:00:00";3j));
      pRdbT:@[pRdb;`arg;:;.dbmaint.mem.dmerge[pRdb`arg;trimArg]];
      .self.proc:pRdbT; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdbT;.tkt.schema;.tkt.process);
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.rdb.trimLoop~/:{[a] @[{x 0};a;`]} each arg;
      / Insert 6 rows with a tie at t2 (timestamps t1, t1, t2, t2, t3, t4) and maxRows=3 -> must NOT split t2!
      t0:.z.p - 0D00:10:00;
      ts:t0 + 0D00:00:01 * 1 1 2 2 3 4;
      upd[`tkt_trade;([]time:ts;sym:`A`B`C`D`E`F;price:1 2 3 4 5 6f;size:1 2 3 4 5 6j)];
      wmBefore:first select from .tick.rdb.watermark[] where tname=`tkt_trade;
      tr:.tick.rdb.trimTable `tkt_trade;
      afterTbl:get `tkt_trade;
      wmAfter:first select from .tick.rdb.watermark[] where tname=`tkt_trade;
      tsum:.tick.rdb.trimSummary[];
      / Test replayFilter drops rows older than window and marks trimmed=1b
      .bt.action[`.tick.eod] .bt.md[`payload] enlist pTick;
      wmEod:first select from .tick.rdb.watermark[] where tname=`tkt_trade;
      .tick.replaying:1b;
      upd[`tkt_trade;([]time:(.z.p - 0D03:00:00;.z.p - 0D00:05:00);sym:`OLD`NEW;price:1 2f;size:1 2j)];
      .tick.replaying:0b;
      repTbl:get `tkt_trade;
      wmRep:first select from .tick.rdb.watermark[] where tname=`tkt_trade;
      / Hardening: wildcard "*" trim rule + all-same-timestamp table preserved (not emptied/split) + .tick.rdb.trim[]
      wcArg:(enlist `tick)!enlist (enlist `trim)!enlist `interval`replayFilter`tables!("0D00:00:00";1b;(enlist `$"*")!enlist `window`maxRows!("";2j));
      pRdbW:@[pRdb;`arg;:;.dbmaint.mem.dmerge[pRdb`arg;wcArg]];
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRdbW;.tkt.schema;.tkt.process);
      sameT:.z.p;
      upd[`tkt_trade;([]time:4#sameT;sym:`A`B`C`D;price:1 2 3 4f;size:1 2 3 4j)];
      trAll:.tick.rdb.trim[];
      sameKept:4=count get `tkt_trade;
      (not wmBefore`trimmed) and (6=wmBefore`rows) and (2=count afterTbl) and (`E`F~afterTbl`sym) and
      (wmAfter`trimmed) and ((ts 4)=wmAfter`minTime) and (4=tr`dropped) and (`interval in key tsum) and
      (not wmEod`trimmed) and (0=wmEod`rows) and (1=count repTbl) and (enlist[`NEW]~repTbl`sym) and (wmRep`trimmed) and
      (1=count trAll) and sameKept
      }]
    .qtx.shouldTrue[`7;"tick.cdb loads int-partitioned staging, handles .cdb.reload, ignores stale/malformed events, defers next-day during EOD until .hdb.reload, sets minDate, and unloads cleanly; replay.cleanStaging prunes old dates only";{
      .import.module`tick.cdb;
      pCdb:first select from .tkt.process where proc=`cdb1;
      .self.proc:pCdb; .self.process:.tkt.process; .self.schema:.tkt.schema;
      / Create 2 staging dates (d1 < d2) with chunks + junk file inside chunk 0
      d0:.z.D - 3; d1:.z.D - 1; d2:.z.D;
      stRoot:.bt.print["%dataDir%/%env%/replay/hdb/staging"] pCdb;
      .dbmaint.rm stRoot;
      cs:`time`sym`price`size;
      tTipe:2!([]tname:4#`tkt_trade;column:cs;tipe:"psfj");
      tHattr:2!([]tname:4#`tkt_trade;column:cs;hattr:"Sp**");
      w0:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(stRoot,"/",string d0;`int;0j;`tkt_trade;cs;tTipe;tHattr;`devsym;17 1 0;`replace;0b);
      .dbmaint.part.write[w0;([]time:enlist ("p"$d0)+09:00:00;sym:enlist `OLD;price:enlist 5f;size:enlist 1j)];
      w1:@[w0;`hdbDir;:;stRoot,"/",string d1];
      .dbmaint.part.write[w1;([]time:enlist ("p"$d1)+09:00:00;sym:enlist `YEST;price:enlist 10f;size:enlist 1j)];
      / Init CDB (d0 and d1 exist -> loads d1; unrelated root table must NOT appear in loadedTables or be unloaded!)
      `tkt_unrelated set ([]x:1 2);
      pCdbNoPoll:@[pCdb;`arg;:;.dbmaint.mem.dmerge[pCdb`arg;enlist[`tick]!enlist enlist[`pollInterval]!enlist "00:00:00"]];
      .bt.action[`.tick.cdb.init] `process`proc0`schema!(.tkt.process;pCdbNoPoll;.tkt.schema);
      s1:.tick.cdb.summary[];
      cnt1:count select from tkt_trade;
      noJunk:not `tkt_unrelated in s1`tables;
      / Hardening: stale older-date .cdb.reload (d0 < d1) & malformed payloads must NOT regress date!
      .bt.action[`.cdb.reload] .bt.md[`payload] `env`action`date`logNum`tables!(`dev;`flush;d0;0j;enlist `tkt_trade);
      .bt.action[`.cdb.reload] .bt.md[`payload] (42; enlist[`bogus]!enlist 1);
      noRegress:d1=.tick.cdb.date;
      / Write chunk 0 for d2 and send .cdb.reload -> must DEFER (keep d1 loaded until .hdb.reload!)
      w2:@[w1;`hdbDir;:;stRoot,"/",string d2];
      .dbmaint.part.write[w2;([]time:enlist ("p"$d2)+09:00:00;sym:enlist `TODAY;price:enlist 20f;size:enlist 2j)];
      .bt.action[`.cdb.reload] .bt.md[`payload] `env`action`date`logNum`tables!(`dev;`flush;d2;0j;enlist `tkt_trade);
      stillD1:(d1=.tick.cdb.date) and d2=.tick.cdb.pendingDate;
      / Non-replay .hdb.reload (e.g. backfill) must NOT trigger CDB unload
      .bt.action[`.hdb.reload] .bt.md[`payload] `env`source!(`dev;`backfill);
      stillD1AfterBf:d1=.tick.cdb.date;
      / Now send .hdb.reload (source=`replay, eod for d1) -> CDB transitions immediately to d2 and sets minDate=d2!
      eodTbl:([]date:enlist d1;staging:enlist hsym `$stRoot,"/",string d1;tname:enlist `tkt_trade;saved:enlist 1b);
      .bt.action[`.hdb.reload] .bt.md[`payload] `env`source`eod!(`dev;`replay;eodTbl);
      s2:.tick.cdb.state[];
      cnt2:count select from tkt_trade;
      sym2:`#value exec sym from select from tkt_trade;
      / Stale d1 .cdb.reload after minDate=d2 must be ignored
      .bt.action[`.cdb.reload] .bt.md[`payload] `env`action`date`logNum`tables!(`dev;`flush;d1;0j;enlist `tkt_trade);
      stillD2:d2=.tick.cdb.date;
      / Add chunk 1 for d2 and reload
      .dbmaint.part.write[@[w2;`part;:;1j];([]time:enlist ("p"$d2)+09:05:00;sym:enlist `TODAY2;price:enlist 30f;size:enlist 3j)];
      .tick.cdb.reload[];
      cnt3:count select from tkt_trade;
      / Clean unload restores cwd and removes loaded tables so .os.hdel succeeds on Windows
      .tick.cdb.unload[];
      unloaded:(null .tick.cdb.date) and (not `tkt_trade in key `.) and `tkt_unrelated in key `.;
      delete tkt_unrelated from `.;
      / Test replay.cleanStaging removes d0 (< d2-1) while keeping d1 and d2 intact!
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      .tick.hdbPath:`$.bt.print[":%dataDir%/%env%/%proc%/hdb"] pRep;
      .tick.cleanStagingDays:1j;
      pruned:.tick.cleanStaging d2;
      okPrune:((`$string d0) in pruned) and (()~key hsym `$stRoot,"/",string d0) and (not ()~key hsym `$stRoot,"/",string d1) and not ()~key hsym `$stRoot,"/",string d2;
      msgEmit:.tick.emitCdbReload[`flush;d2;0j;stRoot,"/",string d2;enlist `tkt_trade];
      .tick.cleanStagingDays:0nj;
      delete devsym from `.;
      (d1=s1`date) and (1=cnt1) and noJunk and noRegress and stillD1 and stillD1AfterBf and (d2=s2`date) and (d2=.tick.cdb.minDate) and (1=cnt2) and (enlist[`TODAY]~sym2) and stillD2 and (2=cnt3) and unloaded and okPrune and `.cdb.reload~msgEmit`topic
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
