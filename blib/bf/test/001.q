
.qtx.testSuiter[`bf1;`repo`root`lib`file!`btick2`blib`bf`001;"test blib/bf backfill lifecycle: init, register, push, reject, commit (replace/append/newOnly), validation guards, and .hdb.reload emission"]
  .qtx.before[{
    .bft.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .bft.savedBusSend:$[`.bus.sendTweet in exec sym from .bt.repository;(.bt.sel[`.bus.sendTweet]`behaviour)`fnc;(::)];
    .bft.tmp:.self.normPath[.self.userTmp],"/bft_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`pm3;
    lr:.import.module`bf;
    .bft.tweets:();
    .bt.addBehaviour[`.bus.sendTweet]{[allData] .bft.tweets,:enlist `topic`payload#allData; };
    .bft.jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";"42100");
      `process`schema!(
        enlist[`backfill]!enlist `lib`arg!("setPort,bf";enlist[`setPort]!enlist enlist[`port.j]!enlist 42101f);
        enlist[`bft_trade]!enlist `column`tipe`rattr`hattr`storage.s!("time,sym,price,size";"psfj";"sg**";"Sp**";"partition")
        )
      );
    .bft.pArg:`repo`plant`root`jobj!(`btick2;`bftplant;`$.bft.tmp;.bft.jobj);
    .bft.process:.plant.process .bft.pArg;
    .bft.schema:0!.plant.schema .bft.pArg;
    .bft.proc0:first select from .bft.process where proc=`backfill;
    .self.proc:.bft.proc0;
    .bt.action[`.bf.init] `proc0`schema!(.bft.proc0;.bft.schema);
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .os.hdel .bft.tmp;
    if[`bft_trade in key `.;delete bft_trade from `.];
    if[`devsym in key `.;delete devsym from `.];
    $[(::)~.bft.savedBusSend;.bt.remove `.bus.sendTweet;.bt.addBehaviour[`.bus.sendTweet] .bft.savedBusSend];
    $[(::)~.bft.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.bft.savedSelfProc];
    delete bft from `.;
    }]
  .qtx.testCase[`bfLifecycle;"register, push, reject, commit (replace/append/newOnly), and error guards"][
    .qtx.shouldTrue[`0;"bf loaded cleanly, created empty schema table in memory, and reports summary/status";{[loadResult]
      s:.bf.summary[];
      (null loadResult`error) and (`bft_trade in tables[]) and (0=count get `bft_trade) and
      (`dev=s`env) and (`bft_trade in s`tables) and (0=s`openJobs) and 0=count .bf.status[]
      }]
    .qtx.shouldTrue[`1;"register enforces validation and per-table lock, push accepts table/dict/list and rejects bad schema, reject clears memory without writing";{
      badTbl:@[{.bf.register[`nope;2025.01.10;`replace]};::;{`$x}];
      badDt:@[{.bf.register[`bft_trade;0nd;`replace]};::;{`$x}];
      badMode:@[{.bf.register[`bft_trade;2025.01.10;`bogus]};::;{`$x}];
      j1:.bf.register[`bft_trade;2025.01.10;`replace];
      locked:@[{.bf.register[`bft_trade;2025.01.11;`replace]};::;{`$x}];
      / push table, dict, and column-list
      p1:.bf.push[j1`jobId;([]time:enlist 2025.01.10D09:30:00.0;sym:enlist `AAPL;price:enlist 100.0;size:enlist 10)];
      p2:.bf.push[j1`jobId;`time`sym`price`size!(2025.01.10D09:31:00.0;`GOOG;200.0;20)];
      p3:.bf.push[j1`jobId;(enlist 2025.01.10D09:32:00.0;enlist `MSFT;enlist 300.0;enlist 30)];
      badPush:@[{.bf.push[x;([]wrong:1 2)]};j1`jobId;{`$x}];
      badType:@[{.bf.push[x;([]time:enlist "not_a_ts";sym:enlist `X;price:enlist 1.0;size:enlist 1)]};j1`jobId;{`$x}];
      / reject clears memory and writes nothing to disk
      rej:.bf.reject[j1`jobId;"bad_feed"];
      pdir:.bf.partPath[2025.01.10;`bft_trade];
      (`.bf.unknown_table=badTbl) and (`.bf.invalid_partition=badDt) and (`.bf.invalid_mode=badMode) and
      (`.bf.table_locked=locked) and (1=p1`rows) and (2=p2`rows) and (3=p3`rows) and
      (`.bf.schema_mismatch=badPush) and (`.bf.schema_mismatch=badType) and
      (`rejected=rej`status) and ("bad_feed"~rej`reason) and (0=count get `bft_trade) and
      (()~key pdir) and 0=count .bft.tweets
      }]
    .qtx.shouldTrue[`2;"commit writes sorted compressed HDB partition, clears memory, emits .hdb.reload, and enforces empty/newOnly guards";{
      j2:.bf.register[`bft_trade;2025.01.10;`replace];
      emptyErr:@[{.bf.commit x};j2`jobId;{`$x}];
      .bf.push[j2`jobId;([]time:2025.01.10D10:00:00.0 2025.01.10D09:30:00.0;sym:`GOOG`AAPL;price:200.0 100.0;size:20 10)];
      c2:.bf.commit j2`jobId;
      / verify disk partition exists, memory cleared, reload tweeted
      pdir:.bf.partPath[2025.01.10;`bft_trade];
      symPath:.Q.dd[hsym `$.bf.hdb;.bf.symFile];
      diskSyms:(get symPath) `long$get .Q.dd[pdir;`sym];
      diskPx:get .Q.dd[pdir;`price];
      / newOnly must reject existing partition
      newOnlyErr:@[{.bf.register[`bft_trade;2025.01.10;`newOnly]};::;{`$x}];
      tw:last .bft.tweets;
      (`.bf.empty_commit=emptyErr) and (`committed=c2`status) and (2=c2`rows) and (0=count get `bft_trade) and
      (`AAPL`GOOG~diskSyms) and (100.0 200.0~diskPx) and (`p=attr get .Q.dd[pdir;`sym]) and
      (`.bf.partition_exists=newOnlyErr) and (`.hdb.reload=tw`topic) and (`backfill=tw[`payload]`source) and (`dev=tw[`payload]`env)
      }]
    .qtx.shouldTrue[`3;"append mode merges with existing partition and re-sorts, and replace mode cleanly overwrites";{
      / append 1 row (`IBM) to 2025.01.10 -> 3 rows sorted (`AAPL `GOOG `IBM)
      j3:.bf.register[`bft_trade;2025.01.10;`append];
      .bf.push[j3`jobId;([]time:enlist 2025.01.10D11:00:00.0;sym:enlist `IBM;price:enlist 150.0;size:enlist 15)];
      c3:.bf.commit j3`jobId;
      pdir:.bf.partPath[2025.01.10;`bft_trade];
      symPath:.Q.dd[hsym `$.bf.hdb;.bf.symFile];
      symsAfterAppend:(get symPath) `long$get .Q.dd[pdir;`sym];
      / replace mode overwrites with 1 row (`NVDA)
      j4:.bf.register[`bft_trade;2025.01.10;`replace];
      .bf.push[j4`jobId;([]time:enlist 2025.01.10D12:00:00.0;sym:enlist `NVDA;price:enlist 900.0;size:enlist 5)];
      c4:.bf.commit j4`jobId;
      symsAfterReplace:(get symPath) `long$get .Q.dd[pdir;`sym];
      (3=c3`rows) and (`AAPL`GOOG`IBM~symsAfterAppend) and (1=c4`rows) and (enlist[`NVDA]~symsAfterReplace) and
      (3=count .bft.tweets) and (`rejected`committed`committed`committed~exec status from .bf.status[]) and
      (0 2 3 1~exec rows from .bf.status[])
      }]
    .qtx.shouldTrue[`4;"hardening: keyed table & vector-dict push, int jobId, disconnect auto-reject, abort, maxJobs pruning, and failed write unlock";{
      / keyed table + vector-dict + int jobId push
      j5:.bf.register["bft_trade";2025.01.11;"replace"];
      pKeyed:.bf.push["i"$j5`jobId;1!([]time:enlist 2025.01.11D09:00:00.0;sym:enlist `TSLA;price:enlist 250.0;size:enlist 5)];
      pVdict:.bf.push[j5`jobId;`time`sym`price`size!(2#2025.01.11D09:01:00.0;`AMD`INTC;120.0 30.0;10 20)];
      badJid:@[{.bf.push[`abc;()]};::;{`$x}];
      / simulate client disconnect on hdl=77i -> auto-rejects job and clears memory
      update hdl:77i from `.bf.jobs where jobId=j5`jobId;
      .bt.action[`.hopen.pc] .bt.md[`zw] 77i;
      st5:first exec status from .bf.jobs where jobId=j5`jobId;
      rs5:first exec reason from .bf.jobs where jobId=j5`jobId;
      afterPcEmpty:0=count get `bft_trade;
      / operator .bf.abort unlocks open job and fails when none open
      j6:.bf.register[`bft_trade;2025.01.11;`replace];
      ab:.bf.abort[`bft_trade;"ops_reset"];
      abNone:@[{.bf.abort[`bft_trade;"again"]};::;{`$x}];
      / allowEmpty:1b permits 0-row commit cleanly
      j7:.bf.register[`bft_trade;2025.01.12;`mode`allowEmpty!(`replace;1b)];
      c7:.bf.commit j7`jobId;
      / maxJobs pruning bounds closed history while keeping open jobs
      savedMax:.bf.maxJobs;
      .bf.maxJobs:3j;
      .bf.pruneJobs[];
      prunedCnt:count .bf.jobs;
      .bf.maxJobs:savedMax;
      (1=pKeyed`rows) and (3=pVdict`rows) and (`.bf.invalid_job_id=badJid) and
      (`rejected=st5) and ("client_disconnected"~rs5) and afterPcEmpty and
      (`rejected=ab`status) and ("ops_reset"~ab`reason) and (`.bf.no_open_job=abNone) and
      (`committed=c7`status) and (0=c7`rows) and (3=prunedCnt)
      }]
    .qtx.shouldTrue[`5;"generic partitions: month and year backfill write native kdb+ dirs (`2025.06`, `2025`) with date coercion and append";{
      / switch env partition to `month
      .bf.partition:`month; .bf.jobs:.bf.emptyJobs[];
      jm1:.bf.register[`bft_trade;2025.06m;`replace];
      .bf.push[jm1`jobId;([]time:enlist 2025.06.01D09:30:00.0;sym:enlist `AAPL;price:enlist 150.0;size:enlist 10)];
      cm1:.bf.commit jm1`jobId;
      / date 2025.06.15 coerces to 2025.06m and appends cleanly
      jm2:.bf.register[`bft_trade;2025.06.15;`append];
      .bf.push[jm2`jobId;([]time:enlist 2025.06.15D10:00:00.0;sym:enlist `MSFT;price:enlist 400.0;size:enlist 20)];
      cm2:.bf.commit jm2`jobId;
      mDirOk:`2025.06 in key hsym `$.bf.hdb;
      / switch env partition to `year
      .bf.partition:`year; .bf.jobs:.bf.emptyJobs[];
      jy1:.bf.register[`bft_trade;2025i;`replace];
      .bf.push[jy1`jobId;([]time:enlist 2025.03.01D09:30:00.0;sym:enlist `GOOG;price:enlist 175.0;size:enlist 5)];
      cy1:.bf.commit jy1`jobId;
      yDirOk:`2025 in key hsym `$.bf.hdb;
      / restore to `date
      .bf.partition:`date; .bf.jobs:.bf.emptyJobs[];
      (`2025.06=cm1`partDir) and (1=cm1`rows) and (2025.06m=cm2`part) and (2=cm2`rows) and mDirOk and
      (`2025=cy1`partDir) and (2025j=cy1`part) and (1=cy1`rows) and yDirOk
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
