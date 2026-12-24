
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
    {if[x in key `.;![`.;();0b;enlist x]]} each `bft_trade`bft_dyn_part`bft_dyn_splay`bft_dyn_flat`bft_scratch`bft_single`bft_collision_var`bft_zero_p`bft_zero_s`bft_zero_1c`bft_ev_p`bft_ev_s`bft_ev_push;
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
    .qtx.shouldTrue[`6;"dynamic tables: define (dict + sample table + re-define pending), backfill splay/flat/partition, drop (in-mem vs deleteHdb), accept (JSON + .plant.validate + bus), and allowDynamic guard";{
      .bf.partition:`date; .bf.jobs:.bf.emptyJobs[]; .bft.tweets:();
      / 1. define from schema dict (partition) + re-define while pending
      d1:.bf.define[`bft_dyn_part;`column`tipe`storage!("time,sym,val";"psf";`partition);()!()];
      d1b:.bf.define[`bft_dyn_part;`column`tipe`hattr`storage!("time,sym,val,note";"psf*";"Sp**";`partition);()!()];
      / cannot re-define or drop static table
      dupStatic:@[{.bf.define[`bft_trade;`column`tipe!("a";"j");()!()]};::;{`$x}];
      dropStatic:@[{.bf.drop[`bft_trade;()!()]};::;{`$x}];
      / 2. define from typed sample kdb+ table (splay with string '*' and nested sym 'S' cols)
      sampleSplay:([]runId:`r1`r2;ts:2#.z.P;score:1.5 2.5;note:("hello";"world");tags:(`a`b;enlist `c));
      d2:.bf.define[`bft_dyn_splay;sampleSplay;`storage`hattr`tick`rdb`replay!(`splay;"p****";0#`;0#`;0#`)];
      / 3. define flat table from empty typed sample
      sampleFlat:([]k:`$();v:0#0f;label:());
      d3:.bf.define[`bft_dyn_flat;sampleFlat;`storage`hattr!(`flat;"p**")];
      / 4. backfill splay (part:`, replace + append + newOnly guard + reject non-null part)
      badPartSplay:@[{.bf.register[`bft_dyn_splay;2025.01.10;`replace]};::;{`$x}];
      js1:.bf.register[`bft_dyn_splay;`;`replace];
      .bf.push[js1`jobId;sampleSplay];
      cs1:.bf.commit js1`jobId;
      newOnlySplay:@[{.bf.register[`bft_dyn_splay;`;`newOnly]};::;{`$x}];
      js2:.bf.register[`bft_dyn_splay;`;`append];
      .bf.push[js2`jobId;([]runId:enlist `r3;ts:enlist .z.P;score:enlist 3.5;note:enlist "third";tags:enlist `d`e)];
      cs2:.bf.commit js2`jobId;
      / 5. backfill flat (part:`, replace + append)
      jf1:.bf.register[`bft_dyn_flat;`;`replace];
      .bf.push[jf1`jobId;([]k:`k2`k1;v:20.0 10.0;label:("two";"one"))];
      cf1:.bf.commit jf1`jobId;
      jf2:.bf.register[`bft_dyn_flat;`;`append];
      .bf.push[jf2`jobId;([]k:enlist `k3;v:enlist 30.0;label:enlist "three")];
      cf2:.bf.commit jf2`jobId;
      / 6. drop pending table (deleteHdb:0b keeps disk; deleteHdb:1b removes disk + reloads)
      .bf.define[`bft_scratch;([]sym:`$();px:0#0f);enlist[`storage]!enlist `splay];
      jsc:.bf.register[`bft_scratch;`;`replace];
      .bf.push[jsc`jobId;([]sym:enlist `TMP;px:enlist 1.0)];
      .bf.commit jsc`jobId;
      scPath:.Q.dd[hsym `$.bf.hdb;`bft_scratch];
      scBefore:not ()~key scPath;
      dr:.bf.drop[`bft_scratch;enlist[`deleteHdb]!enlist 1b];
      scAfter:()~key scPath;
      / 7. accept writes pretty JSON & broadcasts .tick.add.schema; cannot re-define or drop after accept
      / write base plant json under .bft.tmp so .plant.load + .plant.validate can round-trip external schemas
      pFile:hsym `$.bft.tmp,"/plant/bftplant.json";
      .dbmaint.mkdir .bft.tmp,"/plant";
      pFile 1: "x"$.j.j .bft.jobj;
      ac1:.bf.accept `bft_dyn_part;
      ac2:.bf.accept `bft_dyn_splay;
      ac3:.bf.accept `bft_dyn_flat;
      redefAcc:@[{.bf.define[`bft_dyn_splay;x;()!()]};sampleSplay;{`$x}];
      dropAcc:@[{.bf.drop[`bft_dyn_splay;()!()]};::;{`$x}];
      reAcc:@[{.bf.accept `bft_dyn_splay};::;{`$x}];
      / verify .plant.load + .plant.validate round-trips all 3 written external schema JSONs
      val:.plant.validate `repo`plant`root!(`btick2;`bftplant;`$.bft.tmp);
      vSplay:first select from val[`schema] where tname=`bft_dyn_splay;
      vFlat:first select from val[`schema] where tname=`bft_dyn_flat;
      / verify bus .tick.add.schema tweets emitted
      addTweets:select from ([]topic:{x`topic} each .bft.tweets;payload:{x`payload} each .bft.tweets) where topic=`.tick.add.schema;
      / verify .bf.tables[] and allowDynamic:0b guard
      tbls:.bf.tables[];
      .bf.allowDynamic:0b;
      disErr:@[{.bf.define[`bft_single;([]a:0#0j);()!()]};::;{`$x}];
      .bf.allowDynamic:1b;
      (`pending=d1`status) and (4=count d1b`column) and (`.bf.table_exists=dupStatic) and (`.bf.cannot_drop_accepted=dropStatic) and
      ("spf*S"~d2`tipe) and (`splay=d2`storage) and ("sf*"~d3`tipe) and (`flat=d3`storage) and
      (`.bf.invalid_partition=badPartSplay) and (2=cs1`rows) and (`.bf.partition_exists=newOnlySplay) and (3=cs2`rows) and
      (2=cf1`rows) and (3=cf2`rows) and
      scBefore and scAfter and (`dropped=dr`status) and (1=count dr`removed) and
      (`accepted=ac1`status) and (`accepted=ac2`status) and (`accepted=ac3`status) and
      (not ()~key hsym `$ac2`schemaFile) and
      (`.bf.table_exists=redefAcc) and (`.bf.cannot_drop_accepted=dropAcc) and (`.bf.not_pending=reAcc) and
      val[`ok] and (`splay=vSplay[`storage]`type) and (0=count vSplay`tick) and (`flat=vFlat[`storage]`type) and
      (3=count addTweets) and (4=count tbls) and (`.bf.dynamic_disabled=disErr)
      }]
    .qtx.shouldTrue[`7;"hardening: reserved/collision/column/lock guards, atomic failed redefine, 1-col & zero-static-schema startup with mixed jobs, and writeJson:0b";{
      / 1. Reserved & invalid table name guards + root variable collision guard
      resErr1:@[{.bf.define[`select;([]a:0#0j);()!()]};::;{`$x}];
      resErr2:@[{.bf.define[`date;([]a:0#0j);()!()]};::;{`$x}];
      resErr3:@[{.bf.define[`devsym;([]a:0#0j);()!()]};::;{`$x}];
      invNm:@[{.bf.define[`$"123bad";([]a:0#0j);()!()]};::;{`$x}];
      `bft_collision_var set 42j;
      colVarErr:@[{.bf.define[`bft_collision_var;([]a:0#0j);()!()]};::;{`$x}];
      delete bft_collision_var from `.;
      / 2. Column name validation (reserved col / partition col collision on partitioned table)
      partColErr:@[{.bf.define[`bft_single;`column`tipe`storage!("date,val";"df";`partition);()!()]};::;{`$x}];
      resColErr:@[{.bf.define[`bft_single;`column`tipe`storage!("select,val";"jf";`splay);()!()]};::;{`$x}];
      / 3. Failed redefine leaves existing pending table intact; open job locks redefine/drop/accept
      .bf.define[`bft_single;([]id:0#0j);enlist[`storage]!enlist `splay];
      badRedef:@[{.bf.define[`bft_single;`column`tipe!("id";"jj");()!()]};::;{`$x}];
      stillIntact:(enlist[`id]~.bf.c`bft_single) and `pending=.bf.tstatus`bft_single;
      jl:.bf.register[`bft_single;`;`replace];
      lockRedef:@[{.bf.define[`bft_single;([]id:0#0j);()!()]};::;{`$x}];
      lockDrop:@[{.bf.drop[`bft_single;()!()]};::;{`$x}];
      lockAcc:@[{.bf.accept `bft_single};::;{`$x}];
      .bf.reject[jl`jobId;"unlock"];
      / 4. Single-column table push, commit, and accept with writeJson:0b
      j1c:.bf.register[`bft_single;`;`replace];
      .bf.push[j1c`jobId;([]id:10 20 30j)];
      c1c:.bf.commit j1c`jobId;
      a1c:.bf.accept `tname`writeJson!(`bft_single;0b);
      / 5. Zero-static-schema startup (like research env) + mixed partition & splay jobs in same .bf.jobs
      .bt.action[`.bf.init] `proc0`schema!(.bft.proc0;0#.bft.schema);
      zSum0:.bf.summary[];
      zTbls0:.bf.tables[];
      .bf.define[`bft_zero_p;([]time:0#0Np;sym:`$();px:0#0f);enlist[`storage]!enlist `partition];
      .bf.define[`bft_zero_s;([]id:`$();val:0#0f);enlist[`storage]!enlist `splay];
      jzp:.bf.register[`bft_zero_p;2025.03.01;`replace];
      .bf.push[jzp`jobId;([]time:enlist 2025.03.01D09:00:00.0;sym:enlist `A;px:enlist 1.0)];
      .bf.commit jzp`jobId;
      jzs:.bf.register[`bft_zero_s;`;`replace];
      .bf.push[jzs`jobId;([]id:enlist `x1;val:enlist 2.0)];
      .bf.commit jzs`jobId;
      mixedJobsCnt:count .bf.status[];
      (`.bf.reserved_name=resErr1) and (`.bf.reserved_name=resErr2) and (`.bf.reserved_name=resErr3) and
      (`.bf.invalid_table_name=invNm) and (`.bf.name_collision=colVarErr) and
      (`.bf.invalid_schema=partColErr) and (`.bf.invalid_schema=resColErr) and
      (`.bf.invalid_schema=badRedef) and stillIntact and
      (`.bf.table_locked=lockRedef) and (`.bf.table_locked=lockDrop) and (`.bf.table_locked=lockAcc) and
      (3=c1c`rows) and (`accepted=a1c`status) and (""~a1c`schemaFile) and
      (0=count zSum0`tables) and (0=count zTbls0) and (2=mixedJobsCnt)
      }]
    .qtx.shouldTrue[`8;"schema evolution: addCol/renameCol/castCol/dropCol/setDefault/setAttr/reorderCols/fnCol/copyCol/convertStorage across pending/accepted/static with JSON round-trip, bus broadcasts, dryRun, allowAlter, inspect & migrations";{
      / re-init fresh bf with clean HDB and static bft_trade
      .bt.action[`.bf.init] `proc0`schema!(.bft.proc0;.bft.schema);
      .dbmaint.rm .bf.hdb;
      .bft.tweets:();
      pFile:hsym `$.bft.tmp,"/plant/bftplant.json";
      .dbmaint.mkdir .bft.tmp,"/plant";
      pFile 1: "x"$.j.j .bft.jobj;
      / backfill 2 partitions on static bft_trade
      j1:.bf.register[`bft_trade;2025.05.01;`replace];
      .bf.push[j1`jobId;([]time:2025.05.01D09:00:00.0 2025.05.01D09:01:00.0;sym:`AAPL`GOOG;price:100.0 200.0;size:10 0Nj)];
      .bf.commit j1`jobId;
      j2:.bf.register[`bft_trade;2025.05.02;`replace];
      .bf.push[j2`jobId;([]time:enlist 2025.05.02D09:00:00.0;sym:enlist `MSFT;price:enlist 300.0;size:enlist 30j)];
      .bf.commit j2`jobId;
      .bft.tweets:();
      / 1. dryRun preview leaves static table untouched
      dr:.bf.addCol[`bft_trade;`fee;"f";`default`dryRun!(0.001;1b)];
      still4:4=count .bf.c`bft_trade;
      / 2. live 1-liners on static table -> persists external JSON + broadcasts .tick.alter.schema & .hdb.reload
      rAdd:.bf.addCol[`bft_trade;`fee;"f";`default`after!(0.001;`price)];
      rRen:.bf.renameCol[`bft_trade;`price;`px;()!()];
      rCast:.bf.castCol[`bft_trade;`size;"f";()!()];
      rDef:.bf.setDefault[`bft_trade;`size;1.0;enlist[`fillNulls]!enlist 1b];
      rCopy:.bf.copyCol[`bft_trade;`px;`px_orig;()!()];
      rFn:.bf.fnCol[`bft_trade;`fee;{x*10.0};enlist[`parts]!enlist enlist 2025.05.02];
      rAttr:.bf.setAttr[`bft_trade;`sym;`rattr`hattr!("g";"p")];
      rReo:.bf.reorderCols[`bft_trade;`time`sym`px`px_orig`fee`size;()!()];
      rDrop:.bf.dropCol[`bft_trade;`px_orig;()!()];
      / verify JSON persisted & round-trips cleanly via .plant.load + .plant.validate (including defaults!)
      val:.plant.validate `repo`plant`root!(`btick2;`bftplant;`$.bft.tmp);
      vRow:first select from val[`schema] where tname=`bft_trade;
      vDefs:vRow`defaults;
      / verify HDB on disk matches via .bf.inspect + direct read
      ins:.bf.inspect `bft_trade;
      symV:get .Q.dd[hsym `$.bf.hdb;.bf.symFile];
      p1:.dbmaint.part.read[.bf.hdb;`date;2025.05.01;`bft_trade;`time`sym`px`fee`size;symV];
      p2:.dbmaint.part.read[.bf.hdb;`date;2025.05.02;`bft_trade;`time`sym`px`fee`size;symV];
      / verify bus tweets (.tick.alter.schema & .hdb.reload emitted)
      altTweets:select from ([]topic:{x`topic} each .bft.tweets) where topic=`.tick.alter.schema;
      relTweets:select from ([]topic:{x`topic} each .bft.tweets) where topic=`.hdb.reload;
      / 3. pending table alter stays in-memory (no JSON written until accept), plus convertStorage
      .bf.define[`bft_ev_s;([]id:`a`b;dt:2025.06.01 2025.06.02;val:1.0 2.0);enlist[`storage]!enlist `splay];
      js:.bf.register[`bft_ev_s;`;`replace];
      .bf.push[js`jobId;([]id:`a`b;dt:2025.06.01 2025.06.02;val:1.0 2.0)];
      .bf.commit js`jobId;
      rPend:.bf.addCol[`bft_ev_s;`tag;"s";enlist[`default]!enlist `poly];
      pendNoJson:""~rPend`schemaFile;
      rConv1:.bf.convertStorage[`bft_ev_s;`flat;()!()];
      rConv2:.bf.convertStorage[`bft_ev_s;`partition;enlist[`partCol]!enlist `dt];
      insConv:.bf.inspect `bft_ev_s;
      / 4. allowAlter:0b blocks all alters
      .bf.allowAlter:0b;
      disAlt:@[{.bf.addCol[`bft_trade;`blocked;"j";()!()]};::;{`$x}];
      .bf.allowAlter:1b;
      migs:.bf.migrations[];
      (dr`dryRun) and still4 and
      (`applied=rAdd`status) and (`applied=rRen`status) and (`applied=rCast`status) and (`applied=rDef`status) and
      (`applied=rCopy`status) and (`applied=rFn`status) and (`applied=rAttr`status) and (`applied=rReo`status) and (`applied=rDrop`status) and
      (val`ok) and (`time`sym`px`fee`size~vRow`column) and ("psfff"~vRow`tipe) and (0.001~vDefs`fee) and (1.0~vDefs`size) and
      (ins`inSync) and (ins`diskConsistent) and (3=ins`totalRows) and
      (10.0 1.0~p1`size) and (0.001 0.001~p1`fee) and (0.01~first p2`fee) and
      (9=count altTweets) and (9=count relTweets) and
      pendNoJson and (`flat=rConv1`storageAfter) and (`partition=rConv2`storageAfter) and
      (insConv`inSync) and (insConv`diskConsistent) and (2=insConv`totalRows) and (all `2025.06.01`2025.06.02 in insConv`diskParts) and
      (`.bf.alter_disabled=disAlt) and (12<=count migs)
      }]
    .qtx.shouldTrue[`9;"declarative .bf.diffSchema/.bf.redefine (renames + allowDrop guard) and opt-in push evolution (missingCols/extraCols/typeCoerce/evolve:1b)";{
      / 1. define & backfill a pending splayed table
      .bf.define[`bft_ev_push;([]sym:`A`B;qty:10 20j;px:1.5 2.5);`storage`defaults!(`splay;`qty`px!(0j;-1.0))];
      jp1:.bf.register[`bft_ev_push;`;`replace];
      .bf.push[jp1`jobId;([]sym:`A`B;qty:10 20j;px:1.5 2.5)];
      .bf.commit jp1`jobId;
      / 2. diffSchema & redefine with rename + new col + type cast + drop guard
      newSamp:([]sym:enlist `C;price:enlist 3.5;venue:enlist `poly);
      df:.bf.diffSchema[`bft_ev_push;newSamp;enlist[`renames]!enlist enlist[`px]!enlist `price];
      dropBlk:@[{.bf.redefine[`bft_ev_push;x;enlist[`renames]!enlist enlist[`px]!enlist `price]};newSamp;{`$x}];
      rdOk:.bf.redefine[`bft_ev_push;newSamp;`renames`allowDrop`defaults!(enlist[`px]!enlist `price;1b;enlist[`venue]!enlist `unk)];
      / 3. strict push still rejects missing/extra/widened cols by default
      jsStrict:.bf.register[`bft_ev_push;`;`append];
      errMiss:@[{.bf.push[x;([]sym:enlist `D;price:enlist 4.0)]};jsStrict`jobId;{`$x}];
      errExtra:@[{.bf.push[x;([]sym:enlist `D;price:enlist 4.0;venue:enlist `x;extra_c:enlist 99j)]};jsStrict`jobId;{`$x}];
      .bf.reject[jsStrict`jobId;"strict_check"];
      / 4. opt-in extraCols:`drop + missingCols:`default + typeCoerce:`safeCast
      jsGran:.bf.register[`bft_ev_push;`;`mode`missingCols`extraCols`typeCoerce!(`append;`default;`drop;`safeCast)];
      / omit `venue (filled with `unk), include `junk (dropped), pass int 5i for float `price (safeCast!)
      .bf.push[jsGran`jobId;([]sym:enlist `D;price:enlist 5i;junk:enlist 123j)];
      .bf.commit jsGran`jobId;
      / 5. opt-in evolve:1b auto-adds extra column `edge (float) to schema + existing HDB + fills missing `venue!
      jsEv:.bf.register[`bft_ev_push;`;`mode`evolve!(`append;1b)];
      .bf.push[jsEv`jobId;([]sym:enlist `E;price:enlist 6i;edge:enlist 0.25)];
      .bf.commit jsEv`jobId;
      insEv:.bf.inspect `bft_ev_push;
      symV:get .Q.dd[hsym `$.bf.hdb;.bf.symFile];
      sDir:.Q.dd[hsym `$.bf.hdb;`bft_ev_push];
      diskT:flip `sym`price`venue`edge!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symV;sDir;] each `sym`price`venue`edge;
      (df`requiresAllowDrop) and (`.bf.drop_not_allowed=dropBlk) and (`applied=rdOk`status) and
      (`.bf.schema_mismatch=errMiss) and (`.bf.schema_mismatch=errExtra) and
      (insEv`inSync) and (`sym`price`venue`edge~insEv`registeredCols) and (4=insEv`totalRows) and
      (`A`B`D`E~diskT`sym) and (1.5 2.5 5.0 6.0~diskT`price) and (`unk`unk`unk`unk~diskT`venue) and (0n 0n 0n 0.25~diskT`edge)
      }]
    .qtx.shouldTrue[`10;"hardening: atomic evolve push rejects bad existing-col type without adding extra col, redefine handles swap renames & clearing defaults, and pre-flight schemaDir guard protects disk";{
      / 1. Atomic evolve:1b push with BOTH extra col `bad_extra AND narrowing/bad type on `price (string into float) must NOT add `bad_extra!
      colsBefore:.bf.c`bft_ev_push;
      jb:.bf.register[`bft_ev_push;`;`mode`evolve!(`append;1b)];
      badPushEv:@[{.bf.push[x;([]sym:enlist `Z;price:enlist "not_a_float";bad_extra:enlist 1j)]};jb`jobId;{`$x}];
      .bf.reject[jb`jobId;"atomic_check"];
      noPartialAdd:colsBefore~.bf.c`bft_ev_push;
      / 2. redefine swap renames (price <-> edge) + explicit clearing of defaults (defaults: ()!()) + unknown rename guard
      badRen:@[{.bf.diffSchema[`bft_ev_push;([]sym:enlist `A;price:enlist 1.0;venue:enlist `x;edge:enlist 0.1);enlist[`renames]!enlist enlist[`nope]!enlist `y]};::;{`$x}];
      swapSamp:([]sym:enlist `A;edge:enlist 1.0;venue:enlist `x;price:enlist 0.1);
      rSwap:.bf.redefine[`bft_ev_push;swapSamp;`renames`defaults!(`price`edge!`edge`price;()!())];
      defsCleared:0=count .bf.defaults`bft_ev_push;
      / verify values actually swapped on disk!
      symV:get .Q.dd[hsym `$.bf.hdb;.bf.symFile];
      sDir:.Q.dd[hsym `$.bf.hdb;`bft_ev_push];
      edgeAfterSwap:.dbmaint.part.readCol[symV;.Q.dd[sDir;`edge]];
      priceAfterSwap:.dbmaint.part.readCol[symV;.Q.dd[sDir;`price]];
      / 3. Pre-flight schemaDir guard on static table alter fails BEFORE mutating HDB on disk!
      savedDir:.bf.schemaDir;
      .bf.schemaDir:"";
      colsTradeBefore:.bf.c`bft_trade;
      noDirErr:@[{.bf.addCol[`bft_trade;`never_added;"j";()!()]};::;{`$x}];
      .bf.schemaDir:savedDir;
      tradeUntouched:(colsTradeBefore~.bf.c`bft_trade) and (.bf.inspect[`bft_trade]`inSync);
      (`.bf.schema_mismatch=badPushEv) and noPartialAdd and
      (`.bf.unknown_column=badRen) and (`applied=rSwap`status) and defsCleared and
      (1.5 2.5 5.0 6.0~edgeAfterSwap) and (0n 0n 0n 0.25~priceAfterSwap) and
      (`.bf.no_schema_dir=noDirErr) and tradeUntouched
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
