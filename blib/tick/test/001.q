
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
        `tick`rdb`replay`hdb1`hdb2!(
          `lib`arg!("setPort,tick.stream,tick.hft";enlist[`setPort]!enlist enlist[`port.j]!enlist 42001f);
          `lib`arg!("setPort,tick.sub";enlist[`setPort]!enlist enlist[`port.j]!enlist 42002f);
          `lib`arg!("setPort,tick.replay";enlist[`setPort]!enlist enlist[`port.j]!enlist 42003f);
          `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42004f);
          `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 42005f)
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
      (null loadResult`error) and all `addTime`addDate`addCols in .tick.summary[]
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
      (3=count s) and (all `rdb`hdb in exec role from s) and (10 20 10i~picks) and emptyPick and (3=count rot) and
      (`.tick.gw.unavailable=staleErr) and clearedDead and (`.tick.gw.invalid_partition=invPart) and unpartEmpty and revRange and revMonth and revYear and
      (11h=type uTbl`s) and (`A`B~uTbl`s) and (`A`C~first uTbl`sl)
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
      / 3. tick.replay: int-prefixed staging table + storage type tracked
      delete tkt_bus_tbl, tkt_splay_tbl from `.;
      .import.module`tick.replay;
      pRep:first select from .tkt.process where proc=`replay;
      .self.proc:pRep; .self.process:.tkt.process; .self.schema:.tkt.schema;
      .bt.action[`.tick.init.schemas] `proc0`schema`process!(pRep;.tkt.schema;.tkt.process);
      .bt.action[`.tick.add.schema] busMsg;
      okRep:(`tkt_bus_tbl in tables[]) and (`int`time`sym`score~cols get `tkt_bus_tbl) and (`splay=.tick.storage`tkt_splay_tbl) and (not `tkt_other_env in key .tick.t);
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
      stDir:.Q.dd[.tick.hdbPath;(`staging;.z.D;`tkt_trade)];
      stSym:get .Q.dd[.tick.hdbPath;(`staging;.z.D;.tick.symFile)];
      stTbl:flip (`int`time`sym`px`size`fee)!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[stSym;stDir;] each `int`time`sym`px`size`fee;
      okRep:(2=count stTbl) and (150.0 2800.0~stTbl`px) and (10.0 20.5~stTbl`size) and (0.002 0.005~stTbl`fee);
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
    .qtx.nil
    ]
  .qtx.nil
  ;
