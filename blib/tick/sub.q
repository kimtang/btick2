
d)lib %btick2%/blib/tick/sub.q
 RDB subscriber behaviour plugin: creates empty schema tables, replays TP log files, subscribes to tick processes, and resets tables on EOD.
 q) .import.require `tick.sub

.import.require`tick`hopen;

upd:{[tname;data]
 if[not tname in key .tick.t;:()];
 tname:.tick.t tname;
 data:.tick.addCols[tname;data];
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 tname insert data;
 }

ipd:{[tname;data]}

.bt.add[`.action.init;`.tick.init.schemas]{[proc0;schema;process]
 .tick.proc:proc0;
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
 {@[-11!;x;{()}]}@'exec file from logFiles where not replayed;
 logFiles:update replayed:1b from logFiles;
 nlogFiles:.tick.getLogFiles[];
 logFiles:logFiles,select from nlogFiles where not file in logFiles`file;
 logFiles:delete from logFiles where ({min x};replayed) fby hdl;
 (1#`logFiles)!enlist logFiles
 }

.bt.addIff[`.tick.sub]{[logFiles] (0=count logFiles) or not 1 <= count select from logFiles where not replayed }
.bt.add[`.tick.replay.logFiles`.tick.init.logFiles;`.tick.sub]{[proc0;logFiles]
 {[r] if[99h=type r;if[(not null r`L) and 0<r`j;@[-11!;r`j`L;{()}]]]}@'{[proc0;x]
  luid0:first exec luid from .tick.con where hdl = x;
  con:select env,proc:proc0`proc,tname from .tick.schemas where luid0 in\:tick;
  x (`.bt.action;`.tick.sub;`uid`con!(proc0`uid;con))
  }[proc0]@'hdls:exec hdl from .tick.con where mode=`init,not sub,not null hdl;
 update sub:1b from `.tick.con where hdl in hdls;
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
 }
