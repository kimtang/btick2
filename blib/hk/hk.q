
d)lib %btick2%/blib/hk/hk.q
 Housekeeping behaviour plugin (admin.hk): post-EOD (.hdb.reload) and scheduled disk/log retention across plant envs (tick/, replay/, staging/, plus custom dirs), gated by HDB partition verification, with cross-platform auto compression (zstd/gzip/zip/none), dryRun mode, per-env disk usage & low-disk warnings, operator IPC API (.hk.*), and opt-in admin:tick & bus telemetry.
 q) .import.require `hk

.import.require`hk.engine`hopen;

.hk.envSpecs:flip`env`clock`dataDir`hdbDir`tickDir`replayDir`stagingDir!(`$();`$();();();();();())
.hk.customDirs:()
.hk.history:.hk.eng.emptyEvents[]
.hk.maxHistory:5000j
.hk.diskTbl:.hk.eng.emptyDisk[]
.hk.pollInterval:01:00:00
.hk.runOnHdbReload:1b
.hk.ignoreReloadSources:enlist `backfill
.hk.reloadCooldownSec:300j
.hk.lastReloadByEnv:(`$())!0#0np
.hk.rawDays:2j
.hk.archiveDays:14j
.hk.stagingDays:2j
.hk.compressPref:`auto
.hk.compressor:`none
.hk.requireHdbParity:1b
.hk.dryRun:0b
.hk.clock:`auto
.hk.diskWarnPct:15f
.hk.runCnt:0j
.hk.lastRun:0np
.hk.totalFreedBytes:0j
.hk.publishTick:0b
.hk.publishBus:1b
.hk.eventTable:`hk_event
.hk.diskTable:`disk_usage
.hk.con:enlist[`tick]!enlist 0Ni
.hk.uids:enlist[`tick]!enlist `
.hk.pendingEvents:.hk.eng.emptyEvents[]

.hk.summary:{[]
 lowCnt:count select from .hk.diskTbl where (not null freeVolPct), freeVolPct < .hk.diskWarnPct;
 `envs`compressor`clock`dryRun`rawDays`archiveDays`stagingDays`runCnt`lastRun`totalFreedMB`lowDiskCount!(
  exec env from .hk.envSpecs;
  .hk.compressor;
  .hk.clock;
  .hk.dryRun;
  .hk.rawDays;
  .hk.archiveDays;
  .hk.stagingDays;
  .hk.runCnt;
  .hk.lastRun;
  .hk.totalFreedBytes % 1048576f;
  lowCnt
  )
 }

d).hk.summary
 Return compact summary of housekeeping configuration, run count, freed MB, and low-disk alerts
 q) .hk.summary[]

.hk.status:{[] .hk.summary[] }

d).hk.status
 Alias for .hk.summary[] returning current housekeeping status dict
 q) .hk.status[]

.hk.disk:{[] .hk.diskTbl }

d).hk.disk
 Return the latest per-env, per-subdir disk usage and volume free-space table
 q) .hk.disk[]

.hk.getHistory:{[n]
 h:.hk.history;
 if[(null n) or (n<=0) or n>=count h;:h];
 (neg "j"$n)#h
 }

d).hk.getHistory
 Return the latest n housekeeping event records (or all if n is null or <= 0)
 q) .hk.getHistory 50

.hk.discoverEnvs:{[process;excludeEnvs]
 if[0=count process;:flip`env`clock`dataDir`hdbDir`tickDir`replayDir`stagingDir!(`$();`$();();();();();())];
 ex:(),excludeEnvs;
 envs:asc (distinct exec env from process) except ex;
 rows:raze {[process;ev]
  er:select from process where env=ev;
  dd:.hk.eng.stripColon first exec dataDir from er;
  if[0=count dd;:()];
  eClk:$[`clock in cols er;.hk.eng.toSym[first exec clock from er;`local];`local];
  if[not eClk in `local`utc;eClk:`local];
  tRows:select from er where `tick.stream in/:lib;
  rRows:select from er where `tick.replay in/:lib;
  tProc:$[0<count tRows;first tRows`proc;`tick];
  rProc:$[0<count rRows;first rRows`proc;`replay];
  base:dd;
  enlist `env`clock`dataDir`hdbDir`tickDir`replayDir`stagingDir!(
   ev;
   eClk;
   base;
   .bt.print["%0/%1/hdb"] (base;ev);
   .bt.print["%0/%1/%2"] (base;ev;tProc);
   .bt.print["%0/%1/%2"] (base;ev;rProc);
   .bt.print["%0/%1/%2/hdb/staging"] (base;ev;rProc))
  }[process;] each envs;
 if[0=count rows;:flip`env`clock`dataDir`hdbDir`tickDir`replayDir`stagingDir!(`$();`$();();();();();())];
 rows
 }

.hk.effCfg:{[opts]
 o:$[99h=type opts;opts;()!()];
 getO:{[d;k;def] $[k in key d;d k;def]};
 compP:.hk.eng.toSym[getO[o;`compress;.hk.compressPref];.hk.compressPref];
 tool:$[compP=.hk.compressPref;.hk.compressor;.hk.eng.detectCompressor compP];
 clk:.hk.eng.toSym[getO[o;`clock;.hk.clock];.hk.clock];
 if[not clk in `local`utc;clk:`local];
 `rawDays`archiveDays`stagingDays`requireHdbParity`compressor`clock`dryRun`today`env!(
  .hk.eng.toLong[getO[o;`rawDays;.hk.rawDays];.hk.rawDays];
  .hk.eng.toLong[getO[o;`archiveDays;.hk.archiveDays];.hk.archiveDays];
  .hk.eng.toLong[getO[o;`stagingDays;.hk.stagingDays];.hk.stagingDays];
  .hk.eng.toBool[getO[o;`requireHdbParity;.hk.requireHdbParity];.hk.requireHdbParity];
  tool;
  clk;
  .hk.eng.toBool[getO[o;`dryRun;.hk.dryRun];.hk.dryRun];
  $[`today in key o;"d"$o`today;clk=`utc;.z.d;.z.D];
  .hk.eng.toSym[getO[o;`env;`all];`all]
  )
 }

.hk.plan:{[opts]
 cfg:.hk.effCfg opts;
 o:$[99h=type opts;opts;()!()];
 hasOvToday:`today in key o;
 hasOvClk:(`clock in key o) or not .hk.clock=`auto;
 specs:$[cfg[`env]=`all;.hk.envSpecs;select from .hk.envSpecs where env=cfg`env];
 p1:raze {[cfg;hasOvToday;hasOvClk;r]
  dt:$[hasOvToday;cfg`today;hasOvClk;cfg`today;r[`clock]=`utc;.z.d;.z.D];
  .hk.eng.planEnv[r;dt;cfg]
  }[cfg;hasOvToday;hasOvClk;] each specs;
 if[0=count p1;p1:.hk.eng.emptyPlan[]];
 p2:$[(cfg[`env] in `all`custom) and 0<count .hk.customDirs;
  raze {[cfg;r] .hk.eng.planCustomDir[r;cfg`today;cfg]}[cfg;] each .hk.customDirs;
  .hk.eng.emptyPlan[]];
 if[0=count p2;p2:.hk.eng.emptyPlan[]];
 p1,p2
 }

d).hk.plan
 Compute a non-destructive housekeeping retention plan across plant envs and custom dirs (optional opts dict: env, today, rawDays, archiveDays, stagingDays, compress, requireHdbParity)
 q) .hk.plan ()!()

.hk.appendEvents:{[evs]
 if[(not 98h=type evs) or 0=count evs;:()];
 .hk.history,:evs;
 if[(count .hk.history) > .hk.maxHistory;
  .hk.history:(neg .hk.maxHistory)#.hk.history;
  ];
 .hk.pendingEvents,:evs;
 if[.hk.publishTick and not null .hk.con`tick;
  @[.hk.con`tick;(`upd;.hk.eventTable;evs);{[e] .bt.stdOut0[`warn;`hk] .bt.print["admin tick hk_event publish failed: %0"] enlist e}];
  ];
 }

.hk.refreshDisk:{[]
 now:.z.P;
 .hk.diskTbl:.hk.eng.diskReport[.hk.envSpecs;now];
 if[.hk.publishTick and (not null .hk.con`tick) and 0<count .hk.diskTbl;
  @[.hk.con`tick;(`upd;.hk.diskTable;.hk.diskTbl);{[e] .bt.stdOut0[`warn;`hk] .bt.print["admin tick disk_usage publish failed: %0"] enlist e}];
  ];
 low:select from .hk.diskTbl where (not null freeVolPct), freeVolPct < .hk.diskWarnPct;
 if[0<count low;
  lowEnvs:distinct low`env;
  lowEvs:raze {[now;low;ev]
   r:first select from low where env=ev;
   enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;ev;`disk;`disk_low;"";0Nd;0j;0j;0b;.bt.print["low disk space: free=%0MB (%1%% < %2%%)"] (floor r`freeVolMB;floor r`freeVolPct;.hk.diskWarnPct))
   }[now;low;] each lowEnvs;
  .hk.appendEvents lowEvs;
  .bt.stdOut0[`warn;`hk] .bt.print["low disk space warning on env(s): %0"] enlist ", " sv string lowEnvs;
  ];
 .hk.diskTbl
 }

.hk.run:{[opts]
 cfg:.hk.effCfg opts;
 pl:.hk.plan opts;
 evs:.hk.eng.executePlan[pl;cfg`compressor;cfg`dryRun];
 freed:0j^sum exec (bytesBefore - bytesAfter) from evs where ok, action in `compress`prune`prune_dir;
 .hk.runCnt+:1j;
 .hk.lastRun:.z.P;
 .hk.totalFreedBytes+:0j|freed;
 if[0<count evs;.hk.appendEvents evs];
 .hk.refreshDisk[];
 if[0<count evs;
  .bt.stdOut0[`info;`hk] .bt.print["hk run #%0: %1 action(s), freed=%2MB (dryRun=%3)"] (.hk.runCnt;count evs;freed%1048576f;cfg`dryRun);
  ];
 `runCnt`actions`freedMB`dryRun`events!(.hk.runCnt;count evs;freed%1048576f;cfg`dryRun;evs)
 }

d).hk.run
 Execute housekeeping retention plan across plant envs and refresh disk usage (pass enlist[`dryRun]!enlist 1b for dry-run)
 q) .hk.run enlist[`dryRun]!enlist 1b

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.hopen.init;`.hk.init]{[process;proc0;schema]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hk.loop~/:{[a] @[{x 0};a;`]} each arg;
 hArg:@[{x[`arg;`hk]};proc0;()!()];
 if[not 99h=type hArg;hArg:()!()];
 getH:{[d;k;def] $[k in key d;d k;def]};
 pi:getH[hArg;`pollInterval;01:00:00];
 pi:$[10h=type pi;"V"$pi;-19h=type pi;pi;-16h=type pi;"v"$pi;01:00:00];
 .hk.pollInterval:$[null pi;00:00:00;pi];
 .hk.runOnHdbReload:.hk.eng.toBool[getH[hArg;`runOnHdbReload;1b];1b];
 ignRaw:getH[hArg;`ignoreReloadSources;enlist `backfill];
 .hk.ignoreReloadSources:$[10h=type ignRaw;(`$trim each "," vs ignRaw) except `;11h=abs type ignRaw;((),ignRaw) except `;0h=type ignRaw;(`$trim each .hk.eng.toStr each ignRaw) except `;0#`];
 .hk.reloadCooldownSec:0j|.hk.eng.toLong[getH[hArg;`reloadCooldownSec;300j];300j];
 .hk.lastReloadByEnv:(`$())!0#0np;
 .hk.rawDays:0j|.hk.eng.toLong[getH[hArg;`rawDays;2j];2j];
 .hk.archiveDays:.hk.rawDays|.hk.eng.toLong[getH[hArg;`archiveDays;14j];14j];
 .hk.stagingDays:0j|.hk.eng.toLong[getH[hArg;`stagingDays;.hk.rawDays];.hk.rawDays];
 .hk.compressPref:.hk.eng.toSym[getH[hArg;`compress;`auto];`auto];
 .hk.compressor:.hk.eng.detectCompressor .hk.compressPref;
 .hk.requireHdbParity:.hk.eng.toBool[getH[hArg;`requireHdbParity;1b];1b];
 .hk.dryRun:.hk.eng.toBool[getH[hArg;`dryRun;0b];0b];
 clk:.hk.eng.toSym[getH[hArg;`clock;`auto];`auto];
 .hk.clock:$[clk in `auto`local`utc;clk;`auto];
 .hk.diskWarnPct:0f|.hk.eng.toFloat[getH[hArg;`diskWarnPct;15f];15f];
 .hk.eventTable:.hk.eng.toSym[getH[hArg;`eventTable;`hk_event];`hk_event];
 .hk.diskTable:.hk.eng.toSym[getH[hArg;`diskTable;`disk_usage];`disk_usage];
 .hk.publishBus:.hk.eng.toBool[getH[hArg;`publishBus;1b];1b];
 hasSch:(98h=type schema) and any (.hk.eventTable,.hk.diskTable) in schema`tname;
 .hk.publishTick:.hk.eng.toBool[getH[hArg;`publishTick;hasSch];hasSch];
 exRaw:getH[hArg;`excludeEnvs;0#`];
 exEnvs:$[10h=type exRaw;(`$trim each "," vs exRaw) except `;11h=abs type exRaw;(),exRaw;0#`];
 .hk.envSpecs:.hk.discoverEnvs[process;exEnvs];
 dirsRaw:getH[hArg;`dirs;()];
 tmplDict:proc0;
 if[`arg in key `.self;if[99h=type .self.arg;tmplDict:.self.arg,tmplDict]];
 if[`dataDir in key tmplDict;tmplDict[`dataDir]:.hk.eng.stripColon tmplDict`dataDir];
 if[`root in key tmplDict;tmplDict[`root]:.hk.eng.stripColon tmplDict`root];
 rawDirs:$[99h=type dirsRaw;enlist dirsRaw;98h=type dirsRaw;{x} each dirsRaw;0h=type dirsRaw;dirsRaw;()];
 .hk.customDirs:{[td;r]
  if[(99h=type r) and `path in key r;
   pRaw:.hk.eng.toStr r`path;
   if[0<count pRaw;r[`path]:.self.normPath .bt.print[pRaw] td];
   ];
  r
  }[tmplDict;] each rawDirs;
 .hk.history:.hk.eng.emptyEvents[];
 .hk.pendingEvents:.hk.eng.emptyEvents[];
 .hk.diskTbl:.hk.eng.emptyDisk[];
 .hk.runCnt:0j;
 .hk.lastRun:0np;
 .hk.totalFreedBytes:0j;
 .hk.con:enlist[`tick]!enlist 0Ni;
 .hk.uids:enlist[`tick]!enlist `;
 admTick:select from process where env=proc0`env, proc=`tick;
 if[0=count admTick;admTick:select from process where env=`admin, proc=`tick];
 if[0<count admTick;
  r:first admTick;
  .hk.uids[`tick]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 .hk.refreshDisk[];
 .bt.stdOut0[`info;`hk] .bt.print["hk initialized: envs=%0 compressor=%1 rawDays=%2 archiveDays=%3 dryRun=%4"] ("," sv string .hk.envSpecs`env;.hk.compressor;.hk.rawDays;.hk.archiveDays;.hk.dryRun);
 .hk.summary[]
 }

.bt.addIff[`.hk.onTickUp]{[result] (not null .hk.uids`tick) and (.hk.uids`tick) in result`uid }
.bt.add[`.hopen.success;`.hk.onTickUp]{[result]
 .hk.con[`tick]:(first select from result where uid=.hk.uids`tick)`hdl;
 }

.bt.addIff[`.hk.onPc]{[zw] zw in value .hk.con }
.bt.add[`.hopen.pc;`.hk.onPc]{[zw]
 roles:where .hk.con=zw;
 .hk.con[roles]:0Ni;
 }

.bt.addDelay[`.hk.loop]{`tipe`time!(`in;.hk.pollInterval)}
.bt.addIff[`.hk.loop]{ (not null .hk.pollInterval) and .hk.pollInterval > 00:00:00 }
.bt.add[`.hk.init`.hk.loop;`.hk.loop]{
 .hk.run ()!();
 }
.bt.addCatch[`.hk.loop]{[error]
 .bt.stdOut0[`error;`hk] .bt.print["hk.loop error: %0"] enlist error;
 }

if[not `.hdb.reload in exec sym from 0!.bt.repository where mode=`behaviour;
 .bt.add[`;`.hdb.reload]{[payload] .bt.md[`payload] payload};
 ];
.bt.addIff[`.hk.onHdbReload]{[payload] .hk.runOnHdbReload }
.bt.add[`.hdb.reload;`.hk.onHdbReload]{[payload]
 / Extract env & source from .hdb.reload payload, filtering ignored sources (e.g. backfill) and enforcing per-env cooldown
 rows:$[98h=type payload;{x} each payload;99h=type payload;enlist payload;0h=type payload;raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each payload;()];
 if[0<count .hk.ignoreReloadSources;
  rows:rows where {[ign;r] if[not 99h=type r;:1b]; if[not `source in key r;:1b]; not (.hk.eng.toSym[r`source;`]) in ign}[.hk.ignoreReloadSources;] each rows;
  if[0=count rows;:()];
  ];
 envs:distinct raze {[r] $[99h=type r;$[`env in key r;enlist r`env;0#`];0#`]} each rows;
 envs:envs where not null envs;
 now:.z.P;
 coolNs:.hk.reloadCooldownSec * 1000000000j;
 allowEv:{[now;coolNs;ev]
  if[coolNs<=0j;:1b];
  if[not ev in key .hk.lastReloadByEnv;:1b];
  (now - .hk.lastReloadByEnv ev) >= coolNs
  }[now;coolNs;];
 $[0<count envs;
  [dueEnvs:envs where allowEv each envs;
   if[0=count dueEnvs;:()];
   {[now;ev] .hk.lastReloadByEnv[ev]:now; .hk.run enlist[`env]!enlist ev}[now;] each dueEnvs];
  if[allowEv `all;
   .hk.lastReloadByEnv[`all]:now;
   .hk.run ()!()]];
 }
.bt.addCatch[`.hk.onHdbReload]{[error]
 .bt.stdOut0[`error;`hk] .bt.print["hk.onHdbReload error: %0"] enlist error;
 }

.bt.addIff[`.hk.emit]{ .hk.publishBus and 0<count .hk.pendingEvents }
.bt.add[`.hk.loop`.hk.onHdbReload;`.hk.emit]{
 evs:.hk.pendingEvents;
 .hk.pendingEvents:.hk.eng.emptyEvents[];
 `topic`payload!(`.hk.event;evs)
 }
.bt.addOnlyBehaviour[`.hk.emit]`.bus.sendTweet;
