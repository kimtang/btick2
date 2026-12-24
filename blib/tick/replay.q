
d)lib %btick2%/blib/tick/replay.q
 Tickerplant log replay and EOD staging-to-HDB persistence plugin supporting generic HDB partition domains (`date/`month/`year/`int).
 q) .import.require `tick.replay

.import.require`tick`dbmaint;

if[()~key `.tick.zd;.tick.zd:17 1 0];

upd0:{[i;tname;data]
 if[not tname in key .tick.t;:()];
 tname:.tick.t tname;
 data:.tick.addCols[tname;data];
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 tname insert `int xcols update int:"i"$i from data;
 }

.tick.appliedAlters:0#0Ng
.tick.pendingAlters:()
.tick.curLogDate:0nd

.tick.applyAlterReplay:{[a]
 if[not 99h=type a;:0b];
 if[not all `env`tname`schema`ops in key a;:0b];
 if[not `appliedAlters in key `.tick;.tick.appliedAlters:0#0Ng];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 if[(not null env0) and not env0=a`env;:0b];
 r:a`schema;
 if[(not null luid0) and `replay in key r;
  if[not luid0 in (),r`replay;:0b];
  ];
 uid0:$[`alterUid in key a;a`alterUid;0Ng];
 if[(not null uid0) and uid0 in .tick.appliedAlters;:0b];
 tn:a`tname;
 oldRows:select from .tick.schemas where tname=tn;
 opsList:.dbmaint.mem.normOps a`ops;
 memOps:opsList where not {k:x`op; if[10h=type k;k:`$k]; k=`convertStorage} each opsList;
 if[0<count oldRows;
  oldRow:first oldRows;
  / 1. migrate in-memory int-prefixed staging table
  if[tn in tables[];
   tn set .tick.applyAlterTbl[get tn;oldRow;a`ops;1b];
   ];
  / 2. migrate any already-flushed on-disk staging splay under <hdbPath>/staging/<dt>/<tn>/
  if[(0<count memOps) and (`hdbPath in key `.tick) and not null .tick.curLogDate;
   stDir:.Q.dd[.tick.hdbPath;`staging,.tick.curLogDate];
   stTblPath:.Q.dd[stDir;tn];
   if[(11h=type key stTblPath) and `.d in key stTblPath;
    stCols:`int,oldRow`column;
    stTipe:"i",oldRow`tipe;
    stHattr:"*",count[oldRow`column]#"*";
    stArg:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`defaults`symFile`gz!(
     `splay;1_string stDir;`date;tn;stCols;stTipe;stHattr;$[`defaults in key oldRow;oldRow`defaults;()!()];.tick.symFile;.tick.zd);
    / if reorderCols is present, keep `int prepended in staging splay
    stOps:{[op] k:op`op; if[10h=type k;k:`$k]; if[k=`reorderCols;op[`cols]:`int,op`cols]; op} each memOps;
    @[{.dbmaint.table.alter[x;y;()!()]};(stArg;stOps);{[e] .bt.stdOut0[`warn;`tick] .bt.print["staging alter failed for %0: %1"] (tn;e)}];
    ];
   ];
  ];
 if[not tn in tables[];
  tn set flip `int xcols update int:`int$() from r[`column]!{$[x in "*S";();x$()]} each r`tipe;
  ];
 .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
 .tick.rebuildReplayMeta[];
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
   if[0=count get tn;
    tn set flip `int xcols update int:`int$() from sr[`column]!{$[x in "*S";();x$()]} each sr`tipe;
    .tick.schemas:.tick.upsertSchema[.tick.schemas;sr];
    .tick.rebuildReplayMeta[];
    ];
   ];
  }[sc;] each tns;
 }

ipd:{[tname;data]
 if[`alter=tname;.tick.applyAlterReplay data];
 if[`info=tname;.tick.alignReplayInfo data];
 }

.tick.rebuildReplayMeta:{[]
 if[0=count .tick.schemas;
  .tick.c:()!();
  .tick.t:()!();
  .tick.tipe:2!flip`tname`column`tipe!"ssc"$\:();
  .tick.hattr:2!flip`tname`column`hattr!"ssc"$\:();
  .tick.storage:()!();
  .tick.u:enlist[`]!enlist {[x] x};
  .tick.a:()!();
  :()
  ];
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname!tname from .tick.schemas;
 .tick.tipe:2!ungroup select tname,column,tipe from .tick.schemas;
 .tick.hattr:2!ungroup select tname,column,hattr from .tick.schemas;
 .tick.storage:exec tname!({$[99h=type x;$[`type in key x;x`type;`partition];10h=type x;`$x;(-11h=type x) and x in `partition`splay`flat;x;`partition]} each storage) from .tick.schemas;
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 .tick.a:exec tname!rattr from .tick.schemas;
 }

.bt.add[`.action.init;`.tick.init.schemas]{[proc0;schema;process]
 .tick.proc:proc0;
 .tick.appliedAlters:0#0Ng;
 .tick.pendingAlters:();
 .tick.curLogDate:0nd;
 s0:select from schema where (.Q.dd . proc0`env`proc) in/:replay;
 s1:select env,tname,tick from s0;
 s2:update tick:{[env0;x] first (x where .Q.dd[env0;`tick] = x),x}[proc0`env]@'tick from s1;
 .tick.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .tick.partition;.tick.partition:`date];
 .tick.hdbPath:`$.bt.print[":%dataDir%/%env%/%proc%/hdb"] proc0;
 .tick.con:select uid,luid,env,proc,host:host,user:proc0`uid,port,passwd:count[i]#enlist"",hdl:0ni,mode:`init from process where luid in distinct raze exec tick from s2;
 .tick.schemas:select from s0;
 .tick.process:process;
 .tick.rebuildReplayMeta[];
 .bt.execute[{[tname;column;tipe] tname set flip `int xcols update int:`int$() from column!{$[x in "*S";();x$()]} each tipe}]@'.tick.schemas;
 .tick.files:flip`date`file`num`replay!"dsjb"$\:();
 .tick.eod:flip`date`staging`tname`saved!"dssb"$\:();
 .tick.symFile:`$.bt.print["%env%sym"] proc0;
 .tick.osymFile:`$.bt.print["o%env%sym"] proc0;
 .tick
 }

.bt.add[`;`.tick.add.schema]{[allData]
 rows:.tick.unwrapSchemas allData;
 if[0=count rows;:()];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[(99h=type p0) and all `env`proc in key p0;.Q.dd . p0`env`proc;`];
 env0:$[(99h=type p0) and `env in key p0;p0`env;`];
 added:any {[p0;luid0;env0;r]
  if[not 99h=type r;:0b];
  if[not all `env`tname`column`tipe in key r;:0b];
  if[(not null env0) and not env0=r`env;:0b];
  if[(not null luid0) and `replay in key r;
   if[not luid0 in (),r`replay;:0b];
   ];
  .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
  if[not (r`tname) in tables[];
   (r`tname) set flip `int xcols update int:`int$() from r[`column]!{$[x in "*S";();x$()]} each r`tipe;
   ];
  tk:(),r`tick;
  if[0=count tk;:0b];
  tick0:first (tk where .Q.dd[r`env;`tick] = tk),tk;
  if[tick0 in .tick.con`luid;:0b];
  tm:select uid,luid,env,proc,host:host,user:p0`uid,port,passwd:count[i]#enlist"",hdl:0ni,mode:`add from .tick.process where luid = tick0;
  if[0=count tm;:0b];
  `.tick.con insert tm;
  1b
  }[p0;luid0;env0;] each rows;
 .tick.rebuildReplayMeta[];
 if[added;.bt.action[`.tick.waitForTick] ()!()];
 }

.bt.add[`;`.tick.alter.schema]{[allData]
 evts:.tick.unwrapAlters allData;
 if[0=count evts;:()];
 if[not `pendingAlters in key `.tick;.tick.pendingAlters:()];
 hasStream:$[`con in key `.tick;0<count .tick.con;0b];
 hasPendingLogs:$[`files in key `.tick;0<count select from .tick.files where not replay;0b];
 / If connected to live stream, defer until ipd[`alter] replays in log order (flushed at EOD if no log arrived);
 / if standalone (no stream con and no pending logs), apply immediately
 $[hasStream or hasPendingLogs;
  .tick.pendingAlters:.tick.pendingAlters,evts;
  .tick.applyAlterReplay each evts];
 }

.bt.add[`.tick.init.schemas;`.tick.init.hdb]{[allData]
 symFilePath:`$.bt.print["%hdbPath%/root/%symFile%"] allData;
 parFilePath:`$.bt.print["%hdbPath%/root/par.txt"] allData;
 if[()~key symFilePath;symFilePath set `$()];
 if[()~key parFilePath;parFilePath 0: 0#enlist""];
 }

.bt.add[`.bus.client.con.success;`.tick.waitForTick]{ `topic`payload!(`.tick.askForLogs;.tick.con) }
.bt.addOnlyBehaviour[`.tick.waitForTick]`.bus.sendTweet;

.bt.addIff[`.tick.logFiles]{[payload]
 if[not `con in key `.tick;:0b];
 p:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type p;p:first p];
 if[not 99h=type p;:0b];
 if[not `uid in key p;:0b];
 p[`uid] in .tick.con`uid
 }
.bt.add[`;`.tick.logFiles]{[payload]
 payload:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type payload;payload:first payload];
 f:(),payload`logFiles;
 if[0=count f;:()];
 t:([]date:count[f]#payload`d;file:f);
 t:update num:{"J"$last "." vs x}@'string file,replay:0b from t;
 .tick.files:`date`num xasc 0!(2!t) uj 2!.tick.files;
 }

.bt.addDelay[`.tick.replay.loop]{`tipe`time!(`in;00:00:01)}
.bt.addIff[`.tick.replay.loop]{ if[not `files in key `.tick;:0b]; 0<count select from .tick.files where not replay }
.bt.add[`.tick.logFiles`.tick.replay.loop;`.tick.replay.loop]{
 a:first select from .tick.files where not replay;
 symFileSt:.Q.dd[.tick.hdbPath](`staging;a`date;.tick.symFile);
 symFileOr:.Q.dd[.tick.hdbPath]`root,.tick.symFile;
 if[()~key symFileSt;symFileSt set get symFileOr];
 cnt:min (cntSt:count symSt:get symFileSt; cntOr:count symOr:get symFileOr);
 if[not (cnt#symOr)~cnt#symSt;'`.replay.sym_out_of_sync];
 if[cntOr>cntSt;symFileSt set get symFileOr];
 update replay:1b from `.tick.files where file = a`file, date = a`date;
 a
 }

.bt.add[`.tick.replay.loop;`.tick.replay.logFile]{[allData]
 .tick.curLogDate:allData`date;
 `upd set upd0 allData`num;
 @[-11!;allData`file;{()}];
 {[allData;t]
  tbl:get t`tname;
  if[0=count tbl;:()];
  arg:`dir`tblName`symFile`gz`storage!(.Q.dd[.tick.hdbPath;`staging,allData`date];t`tname;.tick.symFile;.tick.zd;`type`mode!`splay`auto);
  .dbmaint.save[arg] tbl;
  ![t`tname;();0b;0#`];
  }[allData]@'.tick.schemas;
 }

.bt.addIff[`.tick.eod]{[payload]
 if[not `con in key `.tick;:0b];
 p:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type p;p:first p];
 if[not 99h=type p;:0b];
 if[not `uid in key p;:0b];
 any .tick.con[`uid] = p`uid
 }

.bt.add[`;`.tick.eod]{[payload]
 payload:$[99h=type payload;payload;98h=type payload;first payload;raze payload];
 if[98h=type payload;payload:first payload];
 .tick.eod:0#.tick.eod;
 t:update date:payload`d from ([]file:(),payload`logFiles);
 t:update num:{"J"$last "." vs x}@'string file,replay:0b from t;
 t:`date`num xasc 0!(2!t) uj 2!select from .tick.files where file in t`file;
 delete from `.tick.files where file in t`file;
 .bt.action[`.tick.replay.logFile]@'select from t where not replay;
 / Apply any pending .tick.alter.schema events that did not arrive via ipd[`alter] (deduped by alterUid)
 .tick.curLogDate:payload`d;
 if[`pendingAlters in key `.tick;
  if[0<count .tick.pendingAlters;
   .tick.applyAlterReplay each .tick.pendingAlters;
   .tick.pendingAlters:();
   ];
  ];
 stRoot:.Q.dd[.tick.hdbPath;`staging,payload`d];
 k:key stRoot;
 tnames:$[11h=type k;k where k in key .tick.t;0#`];
 if[0=count tnames;:.tick.eod:0#.tick.eod];
 .tick.eod:([]date:count[tnames]#payload`d;staging:.Q.dd[stRoot;] each tnames;tname:tnames;saved:count[tnames]#0b);
 }

.bt.addDelay[`.tick.saveTbl]{`tipe`time!(`in;00:00:01)}
.bt.addIff[`.tick.saveTbl]{ if[not `eod in key `.tick;:0b]; 0<count select from .tick.eod where not saved }

.bt.add[`.tick.eod`.tick.saveTbl;`.tick.saveTbl]{
 row:first select from .tick.eod where not saved;
 t:row`tname;
 dt:row`date;
 update saved:1b from `.tick.eod where tname = t, date = dt;
 stSymFile:.Q.dd[.tick.hdbPath;(`staging;dt;.tick.symFile)];
 stSym:$[stSymFile~key stSymFile;get stSymFile;`$()];
 cs:.tick.c t;
 hdbDir:.bt.print["%dataDir%/%env%/hdb"] .self.proc;
 arcDir:.bt.print["%dataDir%/%env%/archive"] .self.proc;
 st:$[`storage in key `.tick;$[t in key .tick.storage;.tick.storage t;`partition];`partition];
 wMode:$[(st=`partition) and `date=.tick.partition;`replace;`append];
 wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(st;hdbDir;.tick.partition;dt;t;cs;.tick.tipe;.tick.hattr;.tick.symFile;.tick.zd;wMode;arcDir;0b);
 $[(st=`partition) and wMode=`replace;
  .dbmaint.part.writeFromSplay[wArg;row`staging;stSym];
  [tbl:flip cs!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[stSym;row`staging] each cs;
   .dbmaint.table.write[wArg;tbl];
   tbl:(); .Q.gc[]]
  ];
 }

.bt.addIff[`.tick.send.replay.eod]{ if[not `eod in key `.tick;:0b]; 0=count select from .tick.eod where not saved }
.bt.add[`.tick.saveTbl;`.tick.send.replay.eod]{
 @[{.Q.chk hsym `$.bt.print["%dataDir%/%env%/hdb"] .self.proc};::;{()}];
 `topic`payload!(`.hdb.reload;.self.proc,(`source`partition`eod!(`replay;.tick.partition;.tick.eod)))
 }

.bt.addOnlyBehaviour[`.tick.send.replay.eod]`.bus.sendTweet;
