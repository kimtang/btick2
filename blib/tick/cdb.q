
d)lib %btick2%/blib/tick/cdb.q
 Current-Day DB (CDB) loader behaviour plugin: memory-maps int-partitioned intraday staging chunks written by tick.replay (data/<env>/<replay>/hdb/staging/<date>/), reloads on bus .cdb.reload notifications or fallback poll, and performs zero-gap EOD handoff on .hdb.reload.
 q) .import.require `tick.cdb

.import.require`tick`dbmaint;

.tick.cdb.env:`
.tick.cdb.partition:`date
.tick.cdb.clock:`local
.tick.cdb.stagingRoot:""
.tick.cdb.origCwd:""
.tick.cdb.date:0nd
.tick.cdb.dir:""
.tick.cdb.chunks:0#`
.tick.cdb.loadedTables:0#`
.tick.cdb.reloadCnt:0j
.tick.cdb.lastReload:0np
.tick.cdb.pollInterval:00:00:30
.tick.cdb.replay:0#`
.tick.cdb.pendingDate:0nd
.tick.cdb.minDate:0nd

.tick.cdb.today:{[] .tick.todayFor .tick.cdb.clock }

.tick.cdb.summary:{[]
 `env`partition`clock`stagingRoot`date`dir`chunks`reloadCnt`lastReload`tables!(
  .tick.cdb.env;
  .tick.cdb.partition;
  .tick.cdb.clock;
  .tick.cdb.stagingRoot;
  .tick.cdb.date;
  .tick.cdb.dir;
  .tick.cdb.chunks;
  .tick.cdb.reloadCnt;
  .tick.cdb.lastReload;
  .tick.cdb.loadedTables
  )
 }

d).tick.cdb.summary
 Return CDB loader status summary (env, partition, clock, stagingRoot, date, dir, chunks, reloadCnt, lastReload, loaded tables)
 q) .tick.cdb.summary[]

.tick.cdb.state:{[]
 `env`partition`clock`date`chunks`tables!(.tick.cdb.env;.tick.cdb.partition;.tick.cdb.clock;.tick.cdb.date;.tick.cdb.chunks;.tick.cdb.loadedTables)
 }

d).tick.cdb.state
 Return compact CDB metadata dict (env, partition, date, chunks, tables) used by tick.gw routing
 q) .tick.cdb.state[]

.tick.cdb.listDates:{[]
 if[0=count .tick.cdb.stagingRoot;:0#0nd];
 sr:.dbmaint.carg .tick.cdb.stagingRoot;
 ks:key sr;
 if[not 11h=type ks;:0#0nd];
 ds:"D"$string ks;
 ds:asc ds where not null ds;
 ds where {[sr;d] 0<count .dbmaint.part.listChunks[.Q.dd[sr;`$string d];`]}[sr;] each ds
 }

.tick.cdb.pickLatestDate:{[]
 ds:.tick.cdb.listDates[];
 if[not null .tick.cdb.minDate;ds:ds where ds>=.tick.cdb.minDate];
 if[0=count ds;:0nd];
 le:ds where ds<=.tick.cdb.today[];
 $[0<count le;last le;last ds]
 }

.tick.cdb.unload:{[]
 tns:.tick.cdb.loadedTables,enlist `int;
 {[tn] if[tn in key `.;![`.;();0b;enlist tn]]} each distinct tns;
 if[0<count .tick.cdb.origCwd;
  @[system;"cd ",.tick.cdb.origCwd;{()}];
  ];
 .tick.cdb.date:0nd;
 .tick.cdb.dir:"";
 .tick.cdb.chunks:0#`;
 .tick.cdb.loadedTables:0#`;
 .Q.gc[];
 1b
 }

d).tick.cdb.unload
 Unload all CDB staging tables from memory and return working directory to original cwd (releasing OS directory handles)
 q) .tick.cdb.unload[]

.tick.cdb.loadDate:{[dt;force;dropTns]
 if[(null dt) or 0=count .tick.cdb.stagingRoot;:0b];
 dirPath:.tick.cdb.stagingRoot,"/",string dt;
 sd:.dbmaint.carg dirPath;
 chunks:.dbmaint.part.listChunks[sd;`];
 if[0=count chunks;:0b];
 sameDir:dirPath~.tick.cdb.dir;
 sameCwd:sameDir and dirPath~.tick.cdb.getCwd[];
 if[sameCwd and (not force) and (0=count dropTns) and chunks~.tick.cdb.chunks;:1b];
 if[not sameDir;
  .tick.cdb.unload[];
  ];
 if[sameDir and 0<count dropTns;
  {[tn] if[(-11h=type tn) and tn in key `.;![`.;();0b;enlist tn]]} each (),dropTns;
  ];
 loadTarget:$[sameCwd;".";dirPath];
 ok:@[{.dbmaint.io.retry[{system "l ",x};x]; 1b};loadTarget;{[p;e] .bt.stdOut0[`error;`tick] .bt.print["cdb reload failed for '%0': %1"] (p;e); 0b}[loadTarget]];
 if[not ok;:0b];
 / Track tables belonging to this int-partitioned staging DB (actual splayed table dirs with .d)
 chunkTns:distinct raze {[sd;c]
  cDir:.Q.dd[sd;c];
  k:key cDir;
  if[not 11h=type k;:0#`];
  k where {[cd;tn] p:.Q.dd[cd;tn]; (11h=type key p) and `.d in key p}[cDir;] each k
  }[sd;] each chunks;
 loadedT:(tables[] inter chunkTns);
 .tick.cdb.date:dt;
 .tick.cdb.dir:dirPath;
 .tick.cdb.chunks:chunks;
 .tick.cdb.loadedTables:asc loadedT;
 .tick.cdb.reloadCnt+:1j;
 .tick.cdb.lastReload:.z.P;
 1b
 }

d).tick.cdb.loadDate
 Load or reload the int-partitioned staging directory for date dt (force:1b forces \l even when chunk list is unchanged; dropTns unloads specified tables before reload)
 q) .tick.cdb.loadDate[.z.D;0b;0#`]

.tick.cdb.reload:{[]
 dt:$[not null .tick.cdb.date;.tick.cdb.date;.tick.cdb.pickLatestDate[]];
 if[not null dt;.tick.cdb.loadDate[dt;1b;0#`]];
 .tick.cdb.summary[]
 }

d).tick.cdb.reload
 Force-reload the currently active (or latest available) staging date directory and return .tick.cdb.summary[]
 q) .tick.cdb.reload[]

.tick.cdb.getCwd:{[]
 c:.self.getCwd[];
 .self.normPath $[0h=type c;first c;c]
 }

.bt.add[`.action.init;`.tick.cdb.init]{[process;proc0;schema]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.tick.cdb.poll~/:{[a] @[{x 0};a;`]} each arg;
 .tick.cdb.env:proc0`env;
 .tick.cdb.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .tick.cdb.partition;.tick.cdb.partition:`date];
 .tick.cdb.clock:.tick.resolveClock proc0;
 .tick.cdb.origCwd:.tick.cdb.getCwd[];
 repRows:select from process where `tick.replay in/:lib, env=proc0`env;
 .tick.cdb.replay:exec luid from repRows;
 customRoot:@[{x[`arg;`tick;`stagingRoot]};proc0;""];
 if[-11h=type customRoot;customRoot:$[null customRoot;"";string customRoot]];
 if[not 10h=type customRoot;customRoot:""];
 repProc:$[0<count repRows;first repRows`proc;`replay];
 .tick.cdb.stagingRoot:.self.normPath $[0<count customRoot;customRoot;.bt.print["%dataDir%/%env%/%repProc%/hdb/staging"] proc0,.bt.md[`repProc] repProc];
 .tick.cdb.date:0nd;
 .tick.cdb.dir:"";
 .tick.cdb.chunks:0#`;
 .tick.cdb.loadedTables:0#`;
 .tick.cdb.reloadCnt:0j;
 .tick.cdb.lastReload:0np;
 .tick.cdb.pendingDate:0nd;
 .tick.cdb.minDate:0nd;
 pi:@[{v:x[`arg;`tick;`pollInterval]; $[10h=type v;"V"$v;-19h=type v;v;-16h=type v;"v"$v;00:00:30]};proc0;00:00:30];
 .tick.cdb.pollInterval:$[null pi;00:00:00;pi];
 dt:.tick.cdb.pickLatestDate[];
 if[not null dt;.tick.cdb.loadDate[dt;1b;0#`]];
 .tick.cdb.summary[]
 }

.bt.addDelay[`.tick.cdb.poll]{`tipe`time!(`in;.tick.cdb.pollInterval)}
.bt.addIff[`.tick.cdb.poll]{ (not null .tick.cdb.pollInterval) and .tick.cdb.pollInterval > 00:00:00 }
.bt.add[`.tick.cdb.init`.tick.cdb.poll;`.tick.cdb.poll]{
 dt:$[not null .tick.cdb.date;.tick.cdb.date;.tick.cdb.pickLatestDate[]];
 if[not null dt;.tick.cdb.loadDate[dt;0b;0#`]];
 }

.tick.cdb.unwrap:{[payload]
 if[98h=type payload;:{x} each payload];
 if[99h=type payload;:enlist payload];
 if[0h=type payload;:raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each payload];
 ()
 }

.bt.addIff[`.cdb.reload]{[payload]
 if[null .tick.cdb.env;:0b];
 rows:.tick.cdb.unwrap payload;
 if[0=count rows;:0b];
 any {[r]
  if[not 99h=type r;:0b];
  if[not `env in key r;:0b];
  .tick.cdb.env=r`env
  } each rows
 }

.bt.add[`;`.cdb.reload]{[payload]
 rows:.tick.cdb.unwrap payload;
 {[r]
  if[not 99h=type r;:()];
  if[not `env in key r;:()];
  if[not .tick.cdb.env=r`env;:()];
  dt:$[`date in key r;"d"$r`date;0nd];
  if[null dt;:()];
  / Never regress backwards to an already-EOD'd or older date
  if[(not null .tick.cdb.minDate) and dt < .tick.cdb.minDate;:()];
  if[(not null .tick.cdb.date) and dt < .tick.cdb.date;:()];
  act:$[`action in key r;r`action;`flush];
  tns:$[`tables in key r;(),r`tables;0#`];
  dropTns:$[act in `alter`drop;tns;0#`];
  / If currently holding an older date (e.g., midnight EOD before .hdb.reload), defer switch until .hdb.reload
  if[(not null .tick.cdb.date) and dt > .tick.cdb.date;
   .tick.cdb.pendingDate:dt;
   :()
   ];
  / Same date (or no date loaded yet): load/reload immediately
  force:act in `alter`drop`addSchema;
  .tick.cdb.loadDate[dt;force;dropTns];
  } each rows;
 }

.bt.addIff[`.hdb.reload]{[payload]
 if[null .tick.cdb.env;:0b];
 rows:.tick.cdb.unwrap payload;
 if[0=count rows;:0b];
 any {[r]
  if[not 99h=type r;:0b];
  if[not `env in key r;:0b];
  if[not .tick.cdb.env=r`env;:0b];
  $[`source in key r;`replay=r`source;0b]
  } each rows
 }

.bt.add[`;`.hdb.reload]{[payload]
 rows:.tick.cdb.unwrap payload;
 matched:rows where {[r]
  if[not 99h=type r;:0b];
  if[not `env in key r;:0b];
  if[not .tick.cdb.env=r`env;:0b];
  $[`source in key r;`replay=r`source;0b]
  } each rows;
 if[0=count matched;:()];
 eodDates:raze {[r]
  if[not 99h=type r;:0#0nd];
  if[not `eod in key r;:0#0nd];
  e:r`eod;
  if[(98h=type e) and `date in cols e;:e`date];
  0#0nd
  } each matched;
 maxEod:$[0<count eodDates;max eodDates;0nd];
 / HDB now has yesterday's EOD data: transition CDB off maxEod to pendingDate or today
 td:.tick.cdb.today[];
 if[(null maxEod) or (null .tick.cdb.date) or .tick.cdb.date <= maxEod;
  nextDt:$[not null .tick.cdb.pendingDate;.tick.cdb.pendingDate;
           not null maxEod;$[td>maxEod;td;maxEod+1];
           td];
  if[not null maxEod;.tick.cdb.minDate:maxEod+1];
  if[(null maxEod) and (not null .tick.cdb.date) and .tick.cdb.date < td;.tick.cdb.minDate:td];
  .tick.cdb.pendingDate:0nd;
  .tick.cdb.unload[];
  .tick.cdb.loadDate[nextDt;1b;0#`];
  ];
 }
