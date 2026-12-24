
d)lib %btick2%/blib/tick/replay.q
 Tickerplant log replay and EOD staging-to-HDB persistence plugin: writes immutable int-partitioned per-log staging chunks (compatible with tick.cdb), emits .cdb.reload notifications, streams chunks to HDB at EOD, and supports generic HDB partition domains (`date/`month/`year/`int).
 q) .import.require `tick.replay

.import.require`tick`dbmaint;

if[()~key `.tick.zd;.tick.zd:.dbmaint.defaultZd[]];
if[()~key `.tick.cleanStagingDays;.tick.cleanStagingDays:0nj];

upd0:{[i;tname;data]
 if[not tname in key .tick.t;:()];
 tname:.tick.t tname;
 data:.tick.addCols[tname;data];
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 tname insert data;
 }

.tick.appliedAlters:0#0Ng
.tick.pendingAlters:()
.tick.curLogDate:0nd

.tick.emitCdbReload:{[act;dt;logNum;stDir;tnames]
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 msg:`topic`payload!(`.cdb.reload;p0,`action`date`logNum`stagingDir`tables!(act;dt;logNum;stDir;tnames));
 if[`sendTweet in key `.bus;.bt.action[`.bus.sendTweet] msg];
 msg
 }

.tick.applyAlterReplay:{[a]
 if[not 99h=type a;:0b];
 if[not all `env`tname`schema`ops in key a;:0b];
 if[not `appliedAlters in key `.tick;.tick.appliedAlters:0#0Ng];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 luid0:$[99h=type p0;$[all `env`proc in key p0;.Q.dd . p0`env`proc;`];`];
 env0:$[99h=type p0;$[`env in key p0;p0`env;`];`];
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
 alteredDisk:0b;
 if[0<count oldRows;
  oldRow:first oldRows;
  / 1. migrate in-memory staging table
  if[tn in tables[];
   tn set .tick.applyAlterTbl[get tn;oldRow;a`ops;0b];
   ];
  / 2. migrate any already-flushed on-disk staging under <hdbPath>/staging/<dt>/
  if[(0<count memOps) and (`hdbPath in key `.tick) and not null .tick.curLogDate;
   stDir:.Q.dd[.tick.hdbPath;`staging,.tick.curLogDate];
   chunks:.dbmaint.part.listChunks[stDir;tn];
   if[0<count chunks;
    stArg:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`defaults`symFile`gz!(
     `partition;1_string stDir;`int;tn;oldRow`column;oldRow`tipe;oldRow`hattr;$[`defaults in key oldRow;oldRow`defaults;()!()];.tick.symFile;.tick.zd);
    .[{.dbmaint.table.alter[x;y;()!()]};(stArg;memOps);{[tn;e] .bt.stdOut0[`warn;`tick] .bt.print["staging chunk alter failed for %0: %1"] (tn;e)}[tn]];
    alteredDisk:1b;
    ];
   / legacy single-splay staging fallback
   stTblPath:.Q.dd[stDir;tn];
   if[(not alteredDisk) and (11h=type key stTblPath) and `.d in key stTblPath;
    stCols:get .Q.dd[stTblPath;`.d];
    hasLegacyInt:`int=first stCols;
    stCols0:$[hasLegacyInt;`int,oldRow`column;oldRow`column];
    stTipe0:$[hasLegacyInt;"i",oldRow`tipe;oldRow`tipe];
    stHattr0:$[hasLegacyInt;"*",count[oldRow`column]#"*";oldRow`hattr];
    stArg:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`defaults`symFile`gz!(
     `splay;1_string stDir;`date;tn;stCols0;stTipe0;stHattr0;$[`defaults in key oldRow;oldRow`defaults;()!()];.tick.symFile;.tick.zd);
    stOps:$[hasLegacyInt;{[op] k:op`op; if[10h=type k;k:`$k]; if[k=`reorderCols;op[`cols]:`int,op`cols]; op} each memOps;memOps];
    .[{.dbmaint.table.alter[x;y;()!()]};(stArg;stOps);{[tn;e] .bt.stdOut0[`warn;`tick] .bt.print["staging alter failed for %0: %1"] (tn;e)}[tn]];
    alteredDisk:1b;
    ];
   ];
  ];
 if[not tn in tables[];
  tn set flip r[`column]!{$[x in "*S";();x$()]} each r`tipe;
  ];
 .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
 .tick.rebuildReplayMeta[];
 if[not null uid0;.tick.appliedAlters,:uid0];
 if[alteredDisk;
  .tick.emitCdbReload[`alter;.tick.curLogDate;0nj;1_string .Q.dd[.tick.hdbPath;`staging,.tick.curLogDate];enlist tn];
  ];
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
    tn set flip sr[`column]!{$[x in "*S";();x$()]} each sr`tipe;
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
 .tick.cleanStagingDays:@[{"j"$x[`arg;`tick;`cleanStagingDays]};proc0;0nj];
 zdArg:@[{x[`arg;`tick;`zd]};proc0;()];
 if[0<count zdArg;.tick.zd:.dbmaint.parseZd[zdArg;.tick.zd]];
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
 .bt.execute[{[tname;column;tipe] tname set flip column!{$[x in "*S";();x$()]} each tipe}]@'.tick.schemas;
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
 luid0:$[99h=type p0;$[all `env`proc in key p0;.Q.dd . p0`env`proc;`];`];
 env0:$[99h=type p0;$[`env in key p0;p0`env;`];`];
 newTns:0#`;
 added:any {[p0;luid0;env0;r]
  if[not 99h=type r;:0b];
  if[not all `env`tname`column`tipe in key r;:0b];
  if[(not null env0) and not env0=r`env;:0b];
  if[(not null luid0) and `replay in key r;
   if[not luid0 in (),r`replay;:0b];
   ];
  .tick.schemas:.tick.upsertSchema[.tick.schemas;r];
  if[not (r`tname) in tables[];
   (r`tname) set flip r[`column]!{$[x in "*S";();x$()]} each r`tipe;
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
 / Backfill empty table stubs into existing staging chunks for curLogDate so tick.cdb sees new tables cleanly
 if[(`hdbPath in key `.tick) and not null .tick.curLogDate;
  stDir:.Q.dd[.tick.hdbPath;`staging,.tick.curLogDate];
  chunks:.dbmaint.part.listChunks[stDir;`];
  if[0<count chunks;
   cNums:"J"$string chunks;
   {[stDir;cNums;r]
    if[not 99h=type r;:()];
    if[not all `tname`column`tipe in key r;:()];
    tn:r`tname;
    if[not tn in key .tick.t;:()];
    emp:flip r[`column]!{$[x in "*S";();x$()]} each r`tipe;
    {[stDir;tn;emp;cn]
     p:.Q.dd[stDir;(`$string cn;tn)];
     if[()~key p;
      wArg:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(
       1_string stDir;`int;cn;tn;.tick.c tn;.tick.tipe;.tick.hattr;.tick.symFile;.tick.zd;`replace;0b);
      .dbmaint.part.write[wArg;emp];
      ];
     }[stDir;tn;emp;] each cNums;
    }[stDir;cNums;] each rows;
   newTns:(exec tname from .tick.schemas) inter {if[not 99h=type x;:`]; if[not `tname in key x;:`]; x`tname} each rows;
   if[0<count newTns;.tick.emitCdbReload[`addSchema;.tick.curLogDate;0nj;1_string stDir;newTns]];
   ];
  ];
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
 if[()~key symFileSt;.dbmaint.io.retry[{[p;v] p set v}[symFileSt;];get symFileOr]];
 cnt:min (cntSt:count symSt:get symFileSt; cntOr:count symOr:get symFileOr);
 if[not (cnt#symOr)~cnt#symSt;'`.replay.sym_out_of_sync];
 if[cntOr>cntSt;.dbmaint.io.retry[{[p;v] p set v}[symFileSt;];get symFileOr]];
 if[cntSt>cntOr;.dbmaint.io.retry[{[p;v] p set v}[symFileOr;];symSt]];
 update replay:1b from `.tick.files where file = a`file, date = a`date;
 a
 }

.bt.add[`.tick.replay.loop;`.tick.replay.logFile]{[allData]
 .tick.curLogDate:allData`date;
 `upd set upd0 allData`num;
 @[-11!;allData`file;{()}];
 tns:exec tname from .tick.schemas;
 hasAny:any {0<count get x} each tns;
 if[not hasAny;:.bt.md[`cdbReload] ()];
 stDir:.Q.dd[.tick.hdbPath;`staging,allData`date];
 symFileSt:.Q.dd[stDir;.tick.symFile];
 symFileOr:.Q.dd[.tick.hdbPath]`root,.tick.symFile;
 if[()~key symFileSt;.dbmaint.io.retry[{[p;v] p set v}[symFileSt;];$[symFileOr~key symFileOr;get symFileOr;`$()]]];
 {[stDir;num;tn]
  tbl:get tn;
  wArg:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(
   1_string stDir;`int;num;tn;.tick.c tn;.tick.tipe;.tick.hattr;.tick.symFile;.tick.zd;`replace;0b);
  .dbmaint.part.write[wArg;tbl];
  ![tn;();0b;0#`];
  }[stDir;allData`num;] each tns;
 / Keep root/<env>sym synchronized with staging/<date>/<env>sym
 if[symFileSt~key symFileSt;
  symSt:get symFileSt;
  symOr:$[symFileOr~key symFileOr;get symFileOr;`$()];
  if[count[symSt]>count[symOr];.dbmaint.io.retry[{[p;v] p set v}[symFileOr;];symSt]];
  ];
 .Q.gc[];
 p0:$[`proc in key `.tick;.tick.proc;$[`proc in key `.self;.self.proc;()!()]];
 .bt.md[`cdbReload] `topic`payload!(`.cdb.reload;p0,`action`date`logNum`stagingDir`tables!(`flush;allData`date;allData`num;1_string stDir;tns))
 }

.bt.addIff[`.tick.send.cdb.reload]{[cdbReload] if[not 99h=type cdbReload;:0b]; all `topic`payload in key cdbReload }
.bt.add[`.tick.replay.logFile;`.tick.send.cdb.reload]{[cdbReload] cdbReload }
.bt.addOnlyBehaviour[`.tick.send.cdb.reload]`.bus.sendTweet;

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
 chunks:.dbmaint.part.listChunks[stRoot;`];
 tnames:$[0<count chunks;
  distinct raze {[sr;c] k:key .Q.dd[sr;c]; $[11h=type k;k where k in key .tick.t;0#`]}[stRoot;] each chunks;
  [k:key stRoot; $[11h=type k;k where k in key .tick.t;0#`]]];
 if[0=count tnames;:.tick.eod:0#.tick.eod];
 .tick.eod:([]date:count[tnames]#payload`d;staging:count[tnames]#stRoot;tname:tnames;saved:count[tnames]#0b);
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
 chunks:.dbmaint.part.listChunks[row`staging;t];
 if[0<count chunks;
  srcDirs:{[sr;tn;c] .Q.dd[sr;(c;tn)]}[row`staging;t;] each chunks;
  $[(st=`partition) and wMode=`replace;
   .dbmaint.part.writeFromChunks[wArg;srcDirs;stSym];
   [tbl:.dbmaint.part.readChunks[srcDirs;cs;stSym];
    .dbmaint.table.write[wArg;tbl];
    tbl:(); .Q.gc[]]
   ];
  :()
  ];
 / Legacy single-splay staging fallback
 legDir:.Q.dd[row`staging;t];
 if[(11h=type key legDir) and `.d in key legDir;
  $[(st=`partition) and wMode=`replace;
   .dbmaint.part.writeFromSplay[wArg;legDir;stSym];
   [tbl:flip cs!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[stSym;legDir] each cs;
    .dbmaint.table.write[wArg;tbl];
    tbl:(); .Q.gc[]]
   ];
  ];
 }

.tick.cleanStaging:{[eodDate]
 if[null .tick.cleanStagingDays;:0#`];
 if[0>.tick.cleanStagingDays;:0#`];
 if[not `hdbPath in key `.tick;:0#`];
 stBase:.Q.dd[.tick.hdbPath;`staging];
 ks:key stBase;
 if[not 11h=type ks;:0#`];
 ds:"D"$string ks;
 cutoff:eodDate - "j"$.tick.cleanStagingDays;
 rmKs:ks where (not null ds) and (ds < cutoff) and ds < eodDate;
 {.dbmaint.io.rmRetry .Q.dd[x;y]}[stBase;] each rmKs;
 rmKs
 }

.bt.addIff[`.tick.send.replay.eod]{ if[not `eod in key `.tick;:0b]; 0=count select from .tick.eod where not saved }
.bt.add[`.tick.saveTbl;`.tick.send.replay.eod]{
 @[{.Q.chk hsym `$.bt.print["%dataDir%/%env%/hdb"] .self.proc};::;{()}];
 if[0<count .tick.eod;.tick.cleanStaging max .tick.eod`date];
 `topic`payload!(`.hdb.reload;.self.proc,(`source`partition`eod!(`replay;.tick.partition;.tick.eod)))
 }

.bt.addOnlyBehaviour[`.tick.send.replay.eod]`.bus.sendTweet;
