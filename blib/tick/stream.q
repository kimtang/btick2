
d)lib %btick2%/blib/tick/stream.q
 Tickerplant stream behaviour plugin: initializes schemas, manages rotating TP log files, handles .tick.sub and EOD rollover.
 q) .import.require `tick.stream

.import.require`tick;

.bt.add[`.action.init;`.tick.init.schemas]{[proc0;schema]
 .tick.eodTime:23:59:59.999;
 .tick.proc:proc0;
 .tick.appliedAlters:0#0Ng;
 s:select from schema where (.Q.dd . proc0`env`proc) in/:tick;
 .tick.schemas:s;
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname from .tick.schemas;
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 .tick.con:enlist `env`proc`tname`sel`hdl!(`;`;`;{};0ni);
 }

.bt.add[`;`.tick.add.schema]{[allData]
 rows:.tick.unwrapSchemas allData;
 if[0=count rows;:()];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 {[luid0;env0;r]
  if[not 99h=type r;:()];
  if[not all `env`tname`column`tipe in key r;:()];
  if[(not null env0) and not env0=r`env;:()];
  if[(not null luid0) and `tick in key r;
   if[not luid0 in (),r`tick;:()];
   ];
  .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
  }[luid0;env0;] each rows;
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname from .tick.schemas;
 if[`addTime in cols .tick.schemas;.tick.a:exec tname!addTime from .tick.schemas];
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 if[`ocolumn in cols .tick.schemas;.tick.oc:exec tname!ocolumn from .tick.schemas];
 }

.bt.add[`;`.tick.alter.schema]{[allData]
 evts:.tick.unwrapAlters allData;
 if[0=count evts;:()];
 if[not `appliedAlters in key `.tick;.tick.appliedAlters:0#0Ng];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 changed:0b;
 i0:0;
 while[i0<count evts;
  a:evts i0;
  ok:$[99h=type a;all `env`tname`schema`ops in key a;0b];
  if[ok;
   uid0:$[`alterUid in key a;a`alterUid;0Ng];
   r:a`schema;
   matchEnv:(null env0) or env0=a`env;
   matchTick:$[(null luid0) or not `tick in key r;1b;luid0 in (),r`tick];
   notDup:(null uid0) or not uid0 in .tick.appliedAlters;
   if[matchEnv and matchTick and notDup;
    / log ipd[`alter; a] into current TP log BEFORE rotating so replays see exact boundary
    if[`l in key `.tick;
     if[(not null .tick.l) and 0i<.tick.l;
      @[.tick.l;enlist enlist[`ipd;`alter;a];{()}];
      ];
     ];
    .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
    if[not null uid0;.tick.appliedAlters,:uid0];
    changed:1b;
    ];
   ];
  i0+:1;
  ];
 if[not changed;:()];
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname from .tick.schemas;
 if[`addTime in cols .tick.schemas;.tick.a:exec tname!addTime from .tick.schemas];
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 if[`ocolumn in cols .tick.schemas;.tick.oc:exec tname!ocolumn from .tick.schemas];
 / rotate TP log file so post-alter messages start a fresh log with updated ipd[`info]
 if[(`l in key `.tick) and (99h=type p0) and `dataDir in key p0;
  if[(not null .tick.l) and 0i<.tick.l;
   @[hclose;.tick.l;{()}];
   .tick.nLogFile:.tick.nLogFile + 1;
   .tick.logFiles:.tick.logFiles,.tick.L;
   .tick.L:`$.bt.print[":%dataDir%/%env%/%proc%/%d%.%nLogFile%"] .tick,p0;
   .[.tick.L;();:;()];
   .tick.l:hopen .tick.L;
   .tick.l enlist enlist[`ipd;`info;] .tick.stream.meta[];
   .tick.i:1;
   .tick.j:1;
   :`topic`payload!(`.tick.logFiles;`uid`logFiles`d#.tick,p0)
   ];
  ];
 }
.bt.addOnlyBehaviour[`.tick.alter.schema]`.bus.sendTweet;

.tick.stream.meta:{[]
 sc:$[`schemas in key `.tick;.tick.schemas;@[get;`.self.schema;()]];
 `proc`schema`process`tick!(@[get;`.self.proc;()!()];sc;@[get;`.self.process;()];`d`nLogFile`L`i`j#.tick)
 }

.bt.add[`.tick.init.schemas;`.tick.stream.iLogFile]{[proc0]
 if[`l in key `.tick;@[hclose;.tick.l;{()}]];
 delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) in `.tick.stream.cLogFile`.tick.stream.eod;
 .tick.clock:.tick.resolveClock proc0;
 eodO:@[{x[`arg;`tick;`eodTime]};proc0;0nt];
 if[10h=type eodO;eodO:"T"$eodO];
 if[(-19h=type eodO) or -16h=type eodO;eodO:"t"$eodO];
 if[(-19h=type eodO) or (-18h=type eodO) or (-17h=type eodO) or -16h=type eodO;if[not null eodO;.tick.eodTime:"t"$eodO]];
 .tick.d:.tick.today[];
 folder:`$.bt.print[":%dataDir%/%env%/%proc%"] proc0;
 f:key folder;
 f:$[11h=type f;f;0#`];
 t:([]folder:count[f]#folder;file:f);
 t:update date:"D"$first each "." vs/:string file from t;
 t:update nLogFile:"J"$last each "." vs/:string file from t;
 t:update path:.Q.dd'[folder;file] from t;
 t:select from t where date = .tick.d, not null nLogFile;
 .tick.nLogFile:$[0=count t;0;1+max t`nLogFile];
 .tick.logFiles:$[0=count t;`$();t`path];
 .tick.L:`$.bt.print[":%dataDir%/%env%/%proc%/%d%.%nLogFile%"] .tick,proc0;
 .[.tick.L;();:;()];
 .tick.l:hopen .tick.L;
 .tick.l enlist enlist[`ipd;`info;] .tick.stream.meta[];
 .tick.i:1;
 .tick.j:1;
 }

.bt.addDelay[`.tick.stream.cLogFile]{`tipe`time!(`in;00:05)}
.bt.add[`.tick.stream.iLogFile`.tick.stream.cLogFile;`.tick.stream.cLogFile]{[proc0]
 if[`l in key `.tick;@[hclose;.tick.l;{()}]];
 .tick.nLogFile:.tick.nLogFile + 1;
 .tick.logFiles:.tick.logFiles,.tick.L;
 .tick.L:`$.bt.print[":%dataDir%/%env%/%proc%/%d%.%nLogFile%"] .tick,proc0;
 .[.tick.L;();:;()];
 .tick.l:hopen .tick.L;
 .tick.l enlist enlist[`ipd;`info;] .tick.stream.meta[];
 .tick.i:1;
 .tick.j:1;
 `topic`payload!(`.tick.logFiles;`uid`logFiles`d#.tick,proc0)
 }

.bt.addOnlyBehaviour[`.tick.stream.cLogFile]`.bus.sendTweet;

.bt.addDelay[`.tick.stream.eod]{`tipe`time!(`at;.tick.eodScheduleAt[.tick.d;.tick.eodTime;.tick.clock])}
.bt.add[`.tick.stream.iLogFile`.tick.stream.eod;`.tick.stream.eod]{[proc0]
 tmp:.tick;
 if[`l in key `.tick;
  @[.tick.l;enlist enlist[`ipd;`eod;] .tick.stream.meta[];{()}];
  @[hclose;.tick.l;{()}];
  ];
 .tick.d:.tick.d + 1;
 .tick.nLogFile:0;
 .tick.logFiles:`$();
 .tick.L:`$.bt.print[":%dataDir%/%env%/%proc%/%d%.%nLogFile%"] .tick,proc0;
 .[.tick.L;();:;()];
 .tick.l:hopen .tick.L;
 .tick.l enlist enlist[`ipd;`eod;] .tick.stream.meta[];
 .tick.i:1;
 .tick.j:1;
 tmp[`logFiles]:distinct tmp[`logFiles],tmp`L;
 `topic`payload!(`.tick.eod;proc0,`d`logFiles#tmp)
 }

.bt.addOnlyBehaviour[`.tick.stream.eod]`.bus.sendTweet;

.bt.add[`;`.tick.sub]{[uid;con]
 if[not `sel in cols con;con:update sel:count[i]#enlist (::) from con];
 `.tick.con insert cols[.tick.con]#update hdl:.z.w from con;
 .tick.con:select from .tick.con where ({x=last x};i) fby ([]tname;hdl);
 `L`i`j#.tick
 }

.bt.add[`.hopen.pc;`.tick.pc]{[zw] delete from `.tick.con where zw = hdl;}

upd:{[tname;data] .bt.action[`.tick.upd] `tname`data!($[10h=type tname;`$;(::)] tname;data); }
ipd:{[tname;data] .bt.action[`.tick.ipd] `tname`data!($[10h=type tname;`$;(::)] tname;data); }

.bt.addIff[`.tick.askForLogs]{[payload]
 if[not `proc in key `.self;:0b];
 p:raze payload;
 if[98h=type p;if[not `uid in cols p;:0b];:.self.proc[`uid] in p`uid];
 if[not 99h=type p;:0b];
 if[not `uid in key p;:0b];
 .self.proc[`uid] in p`uid
 }
.bt.add[`;`.tick.askForLogs]{`topic`payload!(`.tick.logFiles;`uid`logFiles`d#.tick,.self.proc)}

.bt.addOnlyBehaviour[`.tick.askForLogs]`.bus.sendTweet;
