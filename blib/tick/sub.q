
d)lib %btick2%/blib/tick/sub.q
 RDB subscriber behaviour plugin: creates empty schema tables, replays TP log files, subscribes to tick processes, resets tables on EOD, and optionally maintains per-table rolling RAM windows (arg.tick.trim) with whole-timestamp boundary watermarks for tick.gw/tick.cdb stitching.
 q) .import.require `tick.sub

.import.require`tick`hopen;

.tick.appliedAlters:0#0Ng
.tick.replaying:0b
.tick.rdb.trimCfg:`interval`replayFilter`tables!(0D00:05:00;1b;()!())
.tick.rdb.trimmed:(`$())!0#0b
.tick.rdb.lastTrim:()!()

.tick.rdb.parseSpan:{[v;def]
 if[-16h=type v;:$[null v;def;v]];
 if[-19h=type v;:$[null v;def;"n"$v]];
 if[-18h=type v;:$[null v;def;"n"$v]];
 if[10h=type v;
  p:@[{"N"$x};v;0nn];
  if[not null p;:p];
  p2:@[{"n"$"V"$x};v;0nn];
  if[not null p2;:p2];
  :def
  ];
 def
 }

.tick.rdb.parseMaxRows:{[v]
 if[type[v] in -9 -8 -7 -6 -5h;
  r:"j"$v;
  :$[(not null r) and r>0;r;0nj]
  ];
 0nj
 }

.tick.rdb.parseTrimCfg:{[proc0]
 def:`interval`replayFilter`tables!(0D00:05:00;1b;()!());
 raw:@[{x[`arg;`tick;`trim]};proc0;()!()];
 if[(not 99h=type raw) or 0=count raw;:def];
 iv:$[`interval in key raw;.tick.rdb.parseSpan[raw`interval;0D00:05:00];0D00:05:00];
 rf:$[`replayFilter in key raw;1b~"b"$raw`replayFilter;1b];
 tblRaw:$[`tables in key raw;raw`tables;()!()];
 tbls:()!();
 if[(99h=type tblRaw) and 0<count tblRaw;
  ks:key tblRaw;
  vals:{[spec]
   if[not 99h=type spec;:`window`maxRows!(0nn;0nj)];
   w:$[`window in key spec;.tick.rdb.parseSpan[spec`window;0nn];0nn];
   m:$[`maxRows in key spec;.tick.rdb.parseMaxRows spec`maxRows;0nj];
   `window`maxRows!(w;m)
   } each value tblRaw;
  tbls:ks!vals;
  ];
 `interval`replayFilter`tables!(iv;rf;tbls)
 }

.tick.rdb.tableRule:{[tn]
 ts:.tick.rdb.trimCfg`tables;
 if[not 99h=type ts;:`window`maxRows!(0nn;0nj)];
 if[tn in key ts;:ts tn];
 if[(`$"*") in key ts;:ts `$"*"];
 `window`maxRows!(0nn;0nj)
 }

.tick.rdb.filterReplay:{[tn;data]
 rule:.tick.rdb.tableRule tn;
 if[(null rule`window) or (rule[`window]<=0D00:00:00) or not `time in cols data;:data];
 cutoff:.z.p - rule`window;
 if[(max data`time) < cutoff;
  .tick.rdb.trimmed[tn]:1b;
  :0#data
  ];
 if[(min data`time) < cutoff;
  .tick.rdb.trimmed[tn]:1b;
  :select from data where time >= cutoff
  ];
 data
 }

.tick.rdb.applyRattr:{[tn]
 if[not `a in key `.tick;:()];
 if[not tn in key .tick.a;:()];
 attrs:.tick.a tn;
 cs:cols get tn;
 i0:0;
 while[(i0<count cs) and i0<count attrs;
  a0:attrs i0;
  if[a0 in "spgu";
   c0:cs i0;
   .[{[t;c;a] ![t;();0b;(enlist c)!enlist (#;enlist `$a;c)]};(tn;c0;a0);{()}];
   ];
  i0+:1;
  ];
 }

.tick.rdb.trimTable:{[tn]
 w0:.Q.w[];
 if[not tn in tables[];
  res:`tname`before`after`dropped`cutoff`usedMB`heapMB`ts!(tn;0j;0j;0j;0np;w0[`used]%1048576f;w0[`heap]%1048576f;.z.P);
  .tick.rdb.lastTrim[tn]:res;
  :res
  ];
 rule:.tick.rdb.tableRule tn;
 tbl:get tn;
 n0:count tbl;
 hasWin:(not null rule`window) and rule[`window] > 0D00:00:00;
 hasMax:(not null rule`maxRows) and rule[`maxRows] > 0j;
 if[(0=n0) or not (hasWin or hasMax);
  res:`tname`before`after`dropped`cutoff`usedMB`heapMB`ts!(tn;n0;n0;0j;0np;w0[`used]%1048576f;w0[`heap]%1048576f;.z.P);
  .tick.rdb.lastTrim[tn]:res;
  :res
  ];
 hasTime:`time in cols tbl;
 cutoff:0np;
 keepIdx:til n0;
 if[hasWin and hasTime;
  cutoff:(max tbl`time) - rule`window;
  keepIdx:where tbl[`time] >= cutoff;
  ];
 if[hasMax and (count keepIdx) > rule`maxRows;
  keepIdx:neg[rule`maxRows] # keepIdx;
  / Preserve whole-timestamp boundaries so CDB (time < minTime) and RDB (time >= minTime) are strictly disjoint
  if[hasTime and 0<count keepIdx;
   fk:first keepIdx;
   if[fk > 0;
    tCut:tbl[`time] fk;
    maxDrop:max fk # tbl`time;
    if[maxDrop >= tCut;
     keep2:keepIdx where tbl[`time][keepIdx] > maxDrop;
     keepIdx:$[0<count keep2;keep2;where tbl[`time] >= tCut];
     ];
    ];
   ];
  ];
 n1:count keepIdx;
 if[n1 >= n0;
  res:`tname`before`after`dropped`cutoff`usedMB`heapMB`ts!(tn;n0;n0;0j;cutoff;w0[`used]%1048576f;w0[`heap]%1048576f;.z.P);
  .tick.rdb.lastTrim[tn]:res;
  :res
  ];
 tn set tbl keepIdx;
 keepIdx:(); tbl:();
 .tick.rdb.trimmed[tn]:1b;
 if[0<n1;.tick.rdb.applyRattr tn];
 .Q.gc[];
 w1:.Q.w[];
 minT:$[hasTime and 0<n1;min (get tn)`time;cutoff];
 res:`tname`before`after`dropped`cutoff`usedMB`heapMB`ts!(tn;n0;n1;n0-n1;minT;w1[`used]%1048576f;w1[`heap]%1048576f;.z.P);
 .tick.rdb.lastTrim[tn]:res;
 .bt.stdOut0[`info;`tick] .bt.print["rdb trim %tname%: %before% -> %after% rows (dropped=%dropped%, minTime=%cutoff%, used=%u%MB)"] res,enlist[`u]!enlist floor res`usedMB;
 res
 }

d).tick.rdb.trimTable
 Trim a single RDB table according to .tick.rdb.trimCfg while preserving whole-timestamp boundaries, re-applying rattr, and running .Q.gc[]
 q) .tick.rdb.trimTable `md_bbo

.tick.rdb.trim:{[]
 ts:.tick.rdb.trimCfg`tables;
 if[(not 99h=type ts) or 0=count ts;:()];
 tns:$[(`$"*") in key ts;key .tick.t;(key .tick.t) inter key ts];
 if[0=count tns;:()];
 .tick.rdb.trimTable each tns
 }

d).tick.rdb.trim
 Run configured rolling-window / maxRows trimming across all matching RDB tables
 q) .tick.rdb.trim[]

.tick.rdb.watermark:{[]
 tns:$[`t in key `.tick;key .tick.t;0#`];
 if[0=count tns;:flip`tname`trimmed`minTime`maxTime`rows`window`maxRows!"sbppjnj"$\:()];
 {[tn]
  hasT:tn in tables[];
  tbl:$[hasT;get tn;()];
  n:$[hasT;count tbl;0j];
  hasTime:hasT and `time in cols tbl;
  minT:$[(0<n) and hasTime;min tbl`time;0np];
  maxT:$[(0<n) and hasTime;max tbl`time;0np];
  tr:$[tn in key .tick.rdb.trimmed;1b~.tick.rdb.trimmed tn;0b];
  rl:.tick.rdb.tableRule tn;
  `tname`trimmed`minTime`maxTime`rows`window`maxRows!(tn;tr;minT;maxT;n;rl`window;rl`maxRows)
  } each tns
 }

d).tick.rdb.watermark
 Return per-table RDB watermark table (tname, trimmed, minTime, maxTime, rows, window, maxRows) for tick.gw CDB+RDB stitching
 q) .tick.rdb.watermark[]

.tick.rdb.trimSummary:{[]
 w:.Q.w[];
 `interval`replayFilter`tables`trimmed`usedMB`heapMB`lastTrim!(
  .tick.rdb.trimCfg`interval;
  .tick.rdb.trimCfg`replayFilter;
  .tick.rdb.trimCfg`tables;
  .tick.rdb.trimmed;
  w[`used]%1048576f;
  w[`heap]%1048576f;
  .tick.rdb.lastTrim
  )
 }

d).tick.rdb.trimSummary
 Return RDB rolling-window trim configuration, memory stats, and per-table last trim results
 q) .tick.rdb.trimSummary[]

upd:{[tname;data]
 if[not tname in key .tick.t;:()];
 tname:.tick.t tname;
 data:.tick.addCols[tname;data];
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 if[.tick.replaying and (.tick.rdb.trimCfg`replayFilter) and (98h=type data) and 0<count data;
  data:.tick.rdb.filterReplay[tname;data];
  if[0=count data;:()];
  ];
 tname insert data;
 }

.tick.applyAlterRdb:{[a]
 if[not 99h=type a;:0b];
 if[not all `env`tname`schema`ops in key a;:0b];
 if[not `appliedAlters in key `.tick;.tick.appliedAlters:0#0Ng];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 if[(not null env0) and not env0=a`env;:0b];
 r:a`schema;
 if[(not null luid0) and `rdb in key r;
  if[not luid0 in (),r`rdb;:0b];
  ];
 uid0:$[`alterUid in key a;a`alterUid;0Ng];
 if[(not null uid0) and uid0 in .tick.appliedAlters;:0b];
 tn:a`tname;
 oldRows:select from .tick.schemas where tname=tn;
 if[0<count oldRows;
  oldRow:first oldRows;
  if[tn in tables[];
   tn set .tick.applyAlterTbl[get tn;oldRow;a`ops;0b];
   ];
  ];
 if[not tn in tables[];
  tn set flip r[`column]!{$[x in "*S";();x$()]} each r`tipe;
  ];
 .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname!tname from .tick.schemas;
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 .tick.a:exec tname!rattr from .tick.schemas;
 if[not null uid0;.tick.appliedAlters,:uid0];
 1b
 }

.tick.alignReplayInfo:{[m]
 if[not 99h=type m;:()];
 if[not `schema in key m;:()];
 sc:m`schema;
 if[(not 98h=type sc) or 0=count sc;:()];
 tns:(exec tname from .tick.schemas) inter exec tname from sc;
 {[sc;tn]
  sr:first select from sc where tname=tn;
  curRow:first select from .tick.schemas where tname=tn;
  if[(not (curRow`column)~sr`column) or not (curRow`tipe)~sr`tipe;
   / align empty RDB table to pre-alter log schema (both columns and types) so pre-alter upd tuples replay cleanly before ipd[`alter]
   if[0=count get tn;
    tn set flip sr[`column]!{$[x in "*S";();x$()]} each sr`tipe;
    .tick.schemas:.tick.upsertSchema[.tick.schemas;sr];
    .tick.c[tn]:sr`column;
    ];
   ];
  }[sc;] each tns;
 }

ipd:{[tname;data]
 if[`alter=tname;.tick.applyAlterRdb data];
 if[(`info=tname) and .tick.replaying;.tick.alignReplayInfo data];
 }

.bt.add[`.action.init;`.tick.init.schemas]{[proc0;schema;process]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.rdb.trimLoop~/:{[a] @[{x 0};a;`]} each arg;
 .tick.proc:proc0;
 .tick.appliedAlters:0#0Ng;
 .tick.replaying:0b;
 .tick.rdb.trimCfg:.tick.rdb.parseTrimCfg proc0;
 .tick.rdb.trimmed:(`$())!0#0b;
 .tick.rdb.lastTrim:()!();
 s0:select from schema where (.Q.dd . proc0`env`proc) in/:rdb;
 s1:select env,tname,tick from s0;
 s2:update tick:{[env0;x] first (x where .Q.dd[env0;`tick] = x),x}[proc0`env]@'tick from s1;
 .tick.con:select uid,luid,env,proc,host:host,user:proc0`uid,port,passwd:count[i]#enlist"",hdl:0ni,mode:`init,sub:0b from process where luid in distinct raze exec tick from s2;
 .tick.schemas:select from s0;
 .tick.process:process;
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname!tname from .tick.schemas;
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 .tick.a:exec tname!rattr from .tick.schemas;
 .bt.execute[{[tname;column;tipe] tname set flip column!{$[x in "*S";();x$()]} each tipe}]@'.tick.schemas;
 }

.bt.addDelay[`.tick.rdb.trimLoop]{`tipe`time!(`in;.tick.rdb.trimCfg`interval)}
.bt.addIff[`.tick.rdb.trimLoop]{
 (not .tick.replaying) and (0<count .tick.rdb.trimCfg`tables) and (not null .tick.rdb.trimCfg`interval) and .tick.rdb.trimCfg[`interval] > 0D00:00:00
 }
.bt.addCatch[`.tick.rdb.trimLoop]{[error] .bt.stdOut0[`error;`tick] .bt.print["rdb trimLoop error: %0"] enlist error; }
.bt.add[`.tick.init.schemas`.tick.rdb.trimLoop;`.tick.rdb.trimLoop]{
 .tick.rdb.trim[];
 }

.bt.add[`.tick.init.schemas;`.tick.init.con]{
 if[0<count .tick.con;.bt.action[`.hopen.add]@'`uid`host`port`user`passwd#.tick.con];
 }

.bt.add[`;`.tick.add.schema]{[allData]
 rows:.tick.unwrapSchemas allData;
 if[0=count rows;:()];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 {[p0;luid0;env0;r]
  if[not 99h=type r;:()];
  if[not all `env`tname`column`tipe in key r;:()];
  if[(not null env0) and not env0=r`env;:()];
  if[(not null luid0) and `rdb in key r;
   if[not luid0 in (),r`rdb;:()];
   ];
  .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
  .tick.c:exec tname!column from .tick.schemas;
  .tick.t:exec tname!tname from .tick.schemas;
  .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
  .tick.a:exec tname!rattr from .tick.schemas;
  if[not (r`tname) in tables[];
   (r`tname) set flip r[`column]!{$[x in "*S";();x$()]} each r`tipe;
   ];
  tk:(),r`tick;
  if[0=count tk;:()];
  tick0:first (tk where .Q.dd[r`env;`tick] = tk),tk;
  tm:select uid,luid,env,proc,host:host,user:p0`uid,port,passwd:count[i]#enlist"",hdl:0ni,mode:`add,sub:0b from .tick.process where luid = tick0;
  if[0=count tm;:()];
  t:first tm;
  if[t[`luid] in .tick.con`luid;
   o:first select from .tick.con where uid = t`uid;
   con:select env,proc:p0`proc,tname from .tick.schemas where tname=r`tname;
   if[not null o`hdl;@[neg o`hdl;(`.bt.action;`.tick.sub;`uid`con!(p0`uid;con));{()}]];
   :()
   ];
  `.tick.con insert enlist t;
  .bt.action[`.hopen.add]@'enlist`uid`host`port`user`passwd#t;
  }[p0;luid0;env0;] each rows;
 }

.bt.add[`;`.tick.alter.schema]{[allData]
 evts:.tick.unwrapAlters allData;
 if[0=count evts;:()];
 .tick.applyAlterRdb each evts;
 }

.bt.addIff[`.tick.success]{[result] if[not `con in key `.tick;:0b]; 0<count select from result where uid in .tick.con`uid }
.bt.add[`.hopen.success;`.tick.success]{[result]
 result:select from result where uid in .tick.con`uid;
 .tick.con:.tick.con lj 1!result:select uid,hdl from result;
 addRows:select from .tick.con where uid in result`uid, mode=`add, not sub, not null hdl;
 if[0<count addRows;
  p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
  {[p0;o]
   con:select env,proc:p0`proc,tname from .tick.schemas where o[`luid] in/:tick;
   if[0<count con;@[neg o`hdl;(`.bt.action;`.tick.sub;`uid`con!(p0`uid;con));{()}]];
   }[p0;] each addRows;
  update sub:1b from `.tick.con where uid in addRows`uid;
  ];
 .bt.md[`result] result lj 1!select uid,mode from .tick.con
 }

.tick.getLogFiles:{
 ([]file:1#`dontcare;hdl:0ni;replayed:1b),raze{[h] f:@[{x ".tick.logFiles"};h;{0#`}]; ([]file:f;hdl:count[f]#h;replayed:count[f]#0b)}@'exec hdl from .tick.con where mode=`init,not null hdl
 }

.bt.addIff[`.tick.init.logFiles]{[result] 0 = count select from .tick.con where mode=`init,null hdl }
.bt.add[`.tick.success;`.tick.init.logFiles]{[result]
 logFiles:.tick.getLogFiles[];
 logFiles:delete from logFiles where ({min x};replayed) fby hdl;
 (1#`logFiles)!enlist logFiles
 }

.bt.addIff[`.tick.replay.logFiles]{[logFiles] 1 <= count select from logFiles where not replayed }
.bt.add[`.tick.init.logFiles`.tick.replay.logFiles;`.tick.replay.logFiles]{[logFiles]
 .tick.replaying:1b;
 {@[-11!;x;{()}]}@'exec file from logFiles where not replayed;
 .tick.replaying:0b;
 logFiles:update replayed:1b from logFiles;
 nlogFiles:.tick.getLogFiles[];
 logFiles:logFiles,select from nlogFiles where not file in logFiles`file;
 logFiles:delete from logFiles where ({min x};replayed) fby hdl;
 (1#`logFiles)!enlist logFiles
 }

.bt.addIff[`.tick.sub]{[logFiles] (0=count logFiles) or not 1 <= count select from logFiles where not replayed }
.bt.add[`.tick.replay.logFiles`.tick.init.logFiles;`.tick.sub]{[proc0;logFiles]
 .tick.replaying:1b;
 {[r] if[99h=type r;if[(not null r`L) and 0<r`j;@[-11!;r`j`L;{()}]]]}@'{[proc0;x]
  luid0:first exec luid from .tick.con where hdl = x;
  con:select env,proc:proc0`proc,tname from .tick.schemas where luid0 in\:tick;
  x (`.bt.action;`.tick.sub;`uid`con!(proc0`uid;con))
  }[proc0]@'hdls:exec hdl from .tick.con where mode=`init,not sub,not null hdl;
 .tick.replaying:0b;
 update sub:1b from `.tick.con where hdl in hdls;
 if[0<count .tick.rdb.trimCfg`tables;.tick.rdb.trim[]];
 }

.bt.add[`.hopen.pc;`.tick.pc]{[zw] update hdl:0ni,sub:0b from `.tick.con where zw = hdl; }

.bt.addIff[`.tick.eod]{[payload]
 if[not `con in key `.tick;:0b];
 p:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type p;p:first p];
 if[not 99h=type p;:0b];
 if[not `uid in key p;:0b];
 p[`uid] in .tick.con`uid
 }
.bt.add[`;`.tick.eod]{[payload]
 payload:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type payload;payload:first payload];
 tnames:exec tname from .tick.schemas where payload[`luid] in/:tick;
 {delete from x}@'tnames;
 if[0<count .tick.rdb.trimmed;.tick.rdb.trimmed:tnames _ .tick.rdb.trimmed];
 }
