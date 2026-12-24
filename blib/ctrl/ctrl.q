
d)lib %btick2%/blib/ctrl/ctrl.q
 Process Control & Watchdog behaviour plugin (admin.ctrl): supervises all KDB+ plant processes via pm2/pm3 plus external non-KDB+ registries (config/ctrl.json), enforces dependency order, persisted maintenance mode, exponential backoff, crash-loop quarantine, AUTO vs ALERT_ONLY safety boundaries, operator IPC API (.ctrl.*), and opt-in admin:tick & bus telemetry.
 q) .import.require `ctrl

.import.require`ctrl.engine`pm2`hopen;

.ctrl.procs:.ctrl.eng.emptyProcs[]
.ctrl.events:.ctrl.eng.emptyEvents[]
.ctrl.maxEvents:5000j
.ctrl.pollInterval:00:00:05
.ctrl.pollCnt:0j
.ctrl.lastPoll:0np
.ctrl.startOnBoot:1b
.ctrl.adoptRunning:1b
.ctrl.stateFile:""
.ctrl.externalFile:""
.ctrl.logDir:""
.ctrl.backoffSec:5 15 60j
.ctrl.crashWindowSec:600j
.ctrl.publishTick:0b
.ctrl.publishBus:1b
.ctrl.eventTable:`ctrl_event
.ctrl.con:`tick`rdb!2#0Ni
.ctrl.uids:`tick`rdb!``
.ctrl.procTbl:()
.ctrl.pendingEvents:.ctrl.eng.emptyEvents[]

.ctrl.summary:{[]
 p:.ctrl.procs;
 `total`up`down`degraded`maint`quarantined`pollCnt`lastPoll`stateFile!(
  count p;
  count select from p where status=`UP;
  count select from p where status in `DOWN`ALERT_DOWN`STARTING`BACKOFF`WAITING_DEP;
  count select from p where status=`DEGRADED;
  count select from p where status=`MAINT;
  count select from p where status=`CRASH_LOOP;
  .ctrl.pollCnt;
  .ctrl.lastPoll;
  .ctrl.stateFile
  )
 }

d).ctrl.summary
 Return compact summary counts and metadata for the ctrl process watchdog
 q) .ctrl.summary[]

.ctrl.status:{[]
 select id,kind,env,tier,desiredState,restartPolicy,status,alive,pid,stale,staleSec,healthClock,restarts,maintReason,lastChange from .ctrl.procs
 }

d).ctrl.status
 Return current supervised process status table across all KDB+ and external targets
 q) .ctrl.status[]

.ctrl.getEvents:{[n]
 e:.ctrl.events;
 if[(null n) or (n<=0) or n>=count e;:e];
 (neg "j"$n)#e
 }

d).ctrl.getEvents
 Return the latest n ctrl audit events (or all events if n is null or <= 0)
 q) .ctrl.getEvents 20

.ctrl.appendEvents:{[evs]
 if[(not 98h=type evs) or 0=count evs;:()];
 .ctrl.events,:evs;
 if[(count .ctrl.events) > .ctrl.maxEvents;
  .ctrl.events:(neg .ctrl.maxEvents)#.ctrl.events;
  ];
 .ctrl.pendingEvents,:evs;
 / Opt-in publish directly to admin:tick if connected
 if[.ctrl.publishTick and not null .ctrl.con`tick;
  @[.ctrl.con`tick;(`upd;.ctrl.eventTable;evs);{[e] .bt.stdOut0[`warn;`ctrl] .bt.print["admin tick publish failed: %0"] enlist e}];
  ];
 }

.ctrl.readPidFile:{[pf]
 if[0=count pf;:0Ni];
 p:hsym `$.self.normPath pf;
 if[not p~key p;:0Ni];
 txt:@[{"c"$read1 x};p;{""}];
 if[0=count txt;:0Ni];
 "I"$trim first "\n" vs ssr[txt;"\r";""]
 }

.ctrl.execDetached:{[cmd;logFile]
 if[0=count cmd;:0b];
 lf:.self.normPath logFile;
 if[0<count lf;
  @[{if[not x~key x; x 0: ()]};hsym `$lf;{}];
  ];
 if["w"~.self.os;
  inner:$[0<count lf;.bt.print["cmd /c \"%0\" >> \"%1\" 2>&1"] (cmd;lf);.bt.print["cmd /c \"%0\""] enlist cmd];
  esc:ssr[inner;"'";"''"];
  psCmd:.bt.print["powershell -NoProfile -Command \"Start-Process -FilePath 'cmd.exe' -ArgumentList '/c %0' -WindowStyle Hidden\""] enlist ssr[cmd;"'";"''"];
  if[0<count lf;
   psCmd:.bt.print["powershell -NoProfile -Command \"Start-Process -FilePath 'cmd.exe' -ArgumentList '/c %0' -RedirectStandardOutput '%1' -RedirectStandardError '%2' -WindowStyle Hidden\""] (ssr[cmd;"'";"''"];lf;lf,".err");
   ];
  ok:@[{system x; 1b};psCmd;{[e] .bt.stdOut0[`error;`ctrl] .bt.print["detached start failed: %0"] enlist e; 0b}];
  :ok
  ];
 shCmd:$[0<count lf;
  .bt.print["nohup sh -c '%0' >> '%1' 2>&1 </dev/null &"] (ssr[cmd;"'";"'\\''"];lf);
  .bt.print["nohup sh -c '%0' >/dev/null 2>&1 </dev/null &"] enlist ssr[cmd;"'";"'\\''"]];
 @[{system x; 1b};shCmd;{[e] .bt.stdOut0[`error;`ctrl] .bt.print["detached start failed: %0"] enlist e; 0b}]
 }

.ctrl.execSync:{[cmd]
 if[0=count cmd;:0b];
 @[{system x; 1b};cmd;{[cmd;e] .bt.stdOut0[`warn;`ctrl] .bt.print["command failed (%0): %1"] (cmd;e); 0b}[cmd]]
 }

.ctrl.startTarget:{[id]
 id:.ctrl.eng.toSym[id;`];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 r:.ctrl.procs idx;
 if[r[`kind]=`kdb;
  pMatch:$[98h=type .ctrl.procTbl;select from .ctrl.procTbl where luid=id;()];
  if[0=count pMatch;:`ok`error!(0b;"missing_plant_row")];
  prow:first pMatch;
  if[`arg in key `.self;
   if[99h=type .self.arg;
    if[`json in key .self.arg;if[not null .self.arg`json;prow[`jsonArg]:.self.arg`json]];
    if[`root in key .self.arg;if[not null .self.arg`root;prow[`root]:.self.arg`root]];
    ];
   ];
  @[.pm2.spawnProc;prow;{[id;e] .bt.stdOut0[`error;`ctrl] .bt.print["pm2.spawnProc failed for %0: %1"] (id;e)}[id]];
  .bt.stdOut0[`info;`ctrl] .bt.print["spawned KDB+ target %0"] enlist id;
  :`ok`id!(1b;id)
  ];
 if[0=count r`startCmd;:`ok`error!(0b;"missing_startCmd")];
 lf:$[0<count .ctrl.logDir;.ctrl.logDir,"/",string[id],".log";""];
 ok:.ctrl.execDetached[r`startCmd;lf];
 .bt.stdOut0[`info;`ctrl] .bt.print["started external target %0 (ok=%1)"] (id;ok);
 `ok`id!(ok;id)
 }

.ctrl.stopTarget:{[id]
 id:.ctrl.eng.toSym[id;`];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 r:.ctrl.procs idx;
 if[(r[`kind]=`kdb) or 0=count r`stopCmd;
  if[not null r`pid;
   @[.pm3.kill1;r`pid;{[id;e] .bt.stdOut0[`warn;`ctrl] .bt.print["kill pid failed for %0: %1"] (id;e)}[id]];
   ];
  .bt.stdOut0[`info;`ctrl] .bt.print["stopped target %0 (pid=%1)"] (id;r`pid);
  :`ok`id!(1b;id)
  ];
 ok:.ctrl.execSync r`stopCmd;
 .bt.stdOut0[`info;`ctrl] .bt.print["executed stopCmd for %0 (ok=%1)"] (id;ok);
 `ok`id!(ok;id)
 }

.ctrl.probeStaleness:{[procs;now]
 needH:select id,healthTable,healthSym,healthMaxAgeSec,healthClock from procs where alive, not null healthTable;
 if[(0=count needH) or null .ctrl.con`rdb;
  :update stale:0b, staleSec:0j from procs
  ];
 h: .ctrl.con`rdb;
 sRes:raze {[h;now;r]
  ts:@[h;({[t;s] if[not t in tables[];:0np]; tb:get t; $[null s;exec max time from tb;exec max time from tb where sym=s]};r`healthTable;r`healthSym);{0np}];
  nowRef:$[r[`healthClock]=`utc;.z.p;now];
  age:$[null ts;999999j;"j"$(nowRef - ts) div 1000000000j];
  enlist `id`stale`staleSec!(r`id;age > r`healthMaxAgeSec;0j|age)
  }[h;now;] each needH;
 if[0=count sRes;:update stale:0b, staleSec:0j from procs];
 cols[procs] xcols update stale:0b^stale, staleSec:0j^staleSec from (delete stale,staleSec from procs) lj 1!sRes
 }

.ctrl.probeAlive:{[procs]
 if[0=count procs;:procs];
 / Probe KDB+ procs via pm2.addAlive
 kdbIds:exec id from procs where kind=`kdb;
 kdbRows:$[98h=type .ctrl.procTbl;select from .ctrl.procTbl where luid in kdbIds;()];
 kAlive:$[(98h=type kdbRows) and 0<count kdbRows;
  select id:luid, pAlive:alive, pPid:zi from .pm2.addAlive kdbRows;
  flip`id`pAlive`pPid!"sbi"$\:()];
 / Probe external procs via single OS process snapshot
 extRows:select id,pidFile,procMatch from procs where not kind=`kdb;
 eAlive:$[0<count extRows;
  [allOs:@[.pm3.summary;`all;{flip`pid`name`cmd!"js*"$\:()}];
   livePids:exec "i"$pid from allOs;
   {[allOs;livePids;r]
    pid:.ctrl.readPidFile r`pidFile;
    if[(not null pid) and pid in livePids;:`id`pAlive`pPid!(r`id;1b;pid)];
    if[0<count r`procMatch;
     pat:"*",r[`procMatch],"*";
     m:select from allOs where (cmd like pat) or name like pat;
     if[0<count m;:`id`pAlive`pPid!(r`id;1b;"i"$first m`pid)];
     ];
    `id`pAlive`pPid!(r`id;0b;0Ni)
    }[allOs;livePids;] each extRows];
  flip`id`pAlive`pPid!"sbi"$\:()];
 am:1!kAlive,eAlive;
 cols[procs] xcols delete pAlive,pPid from update alive:0b^pAlive, pid:?[0b^pAlive;pPid;0Ni] from (delete alive,pid from procs) lj am
 }

.ctrl.applyActions:{[acts]
 if[0=count acts;:()];
 {[a]
  if[a[`action]=`start;.ctrl.startTarget a`id];
  if[a[`action]=`restart;
   .ctrl.stopTarget a`id;
   .ctrl.startTarget a`id;
   ];
  } each acts;
 }

.ctrl.loadExternalConfig:{[cfgPath;inlineExt]
 rawExt:$[0<count cfgPath;
  [p:hsym `$.self.normPath cfgPath;
   $[p~key p;
    @[{.json.k .j.k "c"$read1 x};p;{[p;e] .bt.stdOut0[`error;`ctrl] .bt.print["failed to parse externalFile %0: %1"] (p;e); ()!()}[cfgPath]];
    [.bt.stdOut0[`warn;`ctrl] .bt.print["externalFile not found: %0"] enlist cfgPath; ()!()]]];
  ()!()];
 t1:.ctrl.eng.normExternal rawExt;
 t2:.ctrl.eng.normExternal inlineExt;
 $[0=count t1;t2;0=count t2;t1;(select from t1 where not id in t2`id),t2]
 }

.ctrl.reloadExternal:{[]
 extTbl:.ctrl.loadExternalConfig[.ctrl.externalFile;()];
 keepKdb:select from .ctrl.procs where kind=`kdb;
 oldExt:1!select id,desiredState,status,maintReason,crashTimes,restarts,lastStart,lastChange from .ctrl.procs where not kind=`kdb;
 oldIds:exec id from key oldExt;
 mergedExt:{[oldExt;oldIds;r]
  if[r[`id] in oldIds;
   o:oldExt r`id;
   r[`desiredState]:o`desiredState;
   r[`status]:o`status;
   r[`maintReason]:o`maintReason;
   r[`crashTimes]:o`crashTimes;
   r[`restarts]:o`restarts;
   r[`lastStart]:o`lastStart;
   r[`lastChange]:o`lastChange;
   ];
  r
  }[oldExt;oldIds;] each extTbl;
 cOrd:cols .ctrl.eng.emptyProcs[];
 mergedExt:$[0=count extTbl;.ctrl.eng.emptyProcs[];cOrd xcols mergedExt];
 .ctrl.procs:.ctrl.eng.buildDeps (cOrd xcols keepKdb),mergedExt;
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 .ctrl.status[]
 }

d).ctrl.reloadExternal
 Reload external process definitions from externalFile without restarting ctrl (preserving current desiredState and quarantine history)
 q) .ctrl.reloadExternal[]

.ctrl.start:{[id]
 id:.ctrl.eng.toSym[id;`];
 if[id=`all;
  ord:.ctrl.eng.topoOrder select from .ctrl.procs where not desiredState=`MAINT;
  :{.ctrl.start x} each ord
  ];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 now:.z.P;
 oldSt:.ctrl.procs[idx;`status];
 .ctrl.procs[idx;`desiredState]:`UP;
 .ctrl.procs[idx;`maintReason]:"";
 .ctrl.procs[idx;`nextRetryAt]:0np;
 if[oldSt=`CRASH_LOOP;
  .ctrl.procs[idx;`status]:`DOWN;
  .ctrl.procs[idx;`crashTimes]:0#0np;
  ];
 .ctrl.procs[idx;`lastChange]:now;
 .ctrl.procs:.ctrl.probeAlive .ctrl.procs;
 r:.ctrl.procs idx;
 res:$[r`alive;`ok`id`note!(1b;id;"already_alive");.ctrl.startTarget id];
 .ctrl.appendEvents enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;id;r`kind;`op_start;oldSt;$[r`alive;`UP;`STARTING];r`pid;"operator .ctrl.start");
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 res
 }

d).ctrl.start
 Mark target id (or `all) desiredState=UP and start it immediately if not already running
 q) .ctrl.start `dev.rdb

.ctrl.stop:{[id]
 id:.ctrl.eng.toSym[id;`];
 if[id=`all;
  ord:reverse .ctrl.eng.topoOrder .ctrl.procs;
  :{.ctrl.stop x} each ord
  ];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 now:.z.P;
 .ctrl.procs:.ctrl.probeAlive .ctrl.procs;
 r:.ctrl.procs idx;
 oldSt:r`status;
 .ctrl.procs[idx;`desiredState]:`DOWN;
 .ctrl.procs[idx;`status]:`DOWN;
 .ctrl.procs[idx;`nextRetryAt]:0np;
 .ctrl.procs[idx;`lastChange]:now;
 res:$[r`alive;.ctrl.stopTarget id;`ok`id`note!(1b;id;"already_stopped")];
 .ctrl.appendEvents enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;id;r`kind;`op_stop;oldSt;`DOWN;r`pid;"operator .ctrl.stop");
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 res
 }

d).ctrl.stop
 Mark target id (or `all) desiredState=DOWN and terminate it if running
 q) .ctrl.stop `dev.rdb

.ctrl.restart:{[id]
 id:.ctrl.eng.toSym[id;`];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 now:.z.P;
 .ctrl.procs:.ctrl.probeAlive .ctrl.procs;
 r:.ctrl.procs idx;
 oldSt:r`status;
 if[r`alive;.ctrl.stopTarget id];
 .ctrl.procs[idx;`desiredState]:`UP;
 .ctrl.procs[idx;`maintReason]:"";
 .ctrl.procs[idx;`status]:`STARTING;
 .ctrl.procs[idx;`nextRetryAt]:0np;
 .ctrl.procs[idx;`crashTimes]:0#0np;
 .ctrl.procs[idx;`lastStart]:now;
 .ctrl.procs[idx;`lastChange]:now;
 res:.ctrl.startTarget id;
 .ctrl.appendEvents enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;id;r`kind;`op_restart;oldSt;`STARTING;r`pid;"operator .ctrl.restart");
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 res
 }

d).ctrl.restart
 Stop (if running) and restart target id cleanly, clearing maintenance and backoff timers
 q) .ctrl.restart `dev.rdb

.ctrl.maint:{[id;flag]
 id:.ctrl.eng.toSym[id;`];
 flg:.ctrl.eng.toBool[flag;1b];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 now:.z.P;
 r:.ctrl.procs idx;
 oldSt:r`status;
 newDs:$[flg;`MAINT;`UP];
 newSt:$[flg;`MAINT;$[r`alive;`UP;`DOWN]];
 .ctrl.procs[idx;`desiredState]:newDs;
 .ctrl.procs[idx;`status]:newSt;
 .ctrl.procs[idx;`maintReason]:$[flg;"operator maintenance";""];
 .ctrl.procs[idx;`nextRetryAt]:0np;
 .ctrl.procs[idx;`lastChange]:now;
 .ctrl.appendEvents enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;id;r`kind;$[flg;`maint_on;`maint_off];oldSt;newSt;r`pid;$[flg;"entered MAINT";"exited MAINT"]);
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 `ok`id`desiredState`status!(1b;id;newDs;newSt)
 }

d).ctrl.maint
 Toggle maintenance mode on target id (1b = suppress auto-restarts; 0b = resume desiredState=UP), persisted to disk
 q) .ctrl.maint[`dev.rdb;1b]

.ctrl.unquarantine:{[id]
 id:.ctrl.eng.toSym[id;`];
 idx:first where .ctrl.procs[`id]=id;
 if[null idx;:`ok`error!(0b;"unknown_target")];
 now:.z.P;
 r:.ctrl.procs idx;
 oldSt:r`status;
 .ctrl.procs[idx;`crashTimes]:0#0np;
 .ctrl.procs[idx;`nextRetryAt]:0np;
 .ctrl.procs[idx;`status]:$[r`alive;`UP;`DOWN];
 .ctrl.procs[idx;`lastChange]:now;
 .ctrl.appendEvents enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;id;r`kind;`unquarantined;oldSt;.ctrl.procs[idx;`status];r`pid;"operator .ctrl.unquarantine");
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 `ok`id`status!(1b;id;.ctrl.procs[idx;`status])
 }

d).ctrl.unquarantine
 Clear CRASH_LOOP quarantine and reset crash window for target id
 q) .ctrl.unquarantine `dev.rdb

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.hopen.init;`.ctrl.init]{[process;proc0;schema]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.ctrl.loop~/:{[a] @[{x 0};a;`]} each arg;
 cArg:@[{x[`arg;`ctrl]};proc0;()!()];
 if[not 99h=type cArg;cArg:()!()];
 getC:{[d;k;def] $[k in key d;d k;def]};
 pi:getC[cArg;`pollInterval;00:00:05];
 pi:$[10h=type pi;"V"$pi;-19h=type pi;pi;-16h=type pi;"v"$pi;00:00:05];
 .ctrl.pollInterval:$[null pi;00:00:00;pi];
 .ctrl.startOnBoot:.ctrl.eng.toBool[getC[cArg;`startOnBoot;1b];1b];
 .ctrl.adoptRunning:.ctrl.eng.toBool[getC[cArg;`adoptRunning;1b];1b];
 .ctrl.crashWindowSec:10j|.ctrl.eng.toLong[getC[cArg;`crashWindowSec;600j];600j];
 bs:getC[cArg;`backoffSec;5 15 60j];
 .ctrl.backoffSec:$[(type bs) in 6 7 9h;"j"$(),bs;5 15 60j];
 .ctrl.eventTable:.ctrl.eng.toSym[getC[cArg;`eventTable;`ctrl_event];`ctrl_event];
 .ctrl.publishBus:.ctrl.eng.toBool[getC[cArg;`publishBus;1b];1b];
 hasSchema:(98h=type schema) and .ctrl.eventTable in schema`tname;
 .ctrl.publishTick:.ctrl.eng.toBool[getC[cArg;`publishTick;hasSchema];hasSchema];
 sfRaw:.ctrl.eng.toStr getC[cArg;`stateFile;""];
 .ctrl.stateFile:.self.normPath $[0<count sfRaw;.bt.print[sfRaw] proc0,.self.arg;.bt.print["%dataDir%/%env%/ctrl/state.dat"] proc0];
 .ctrl.logDir:.self.normPath .bt.print["%dataDir%/%env%/ctrl/logs"] proc0;
 efRaw:.ctrl.eng.toStr getC[cArg;`externalFile;""];
 .ctrl.externalFile:$[0<count efRaw;.self.normPath .bt.print[efRaw] proc0,.self.arg;""];
 / Filter plant processes (exclude self, excludeEnvs, excludeProcs)
 exEnvs:.ctrl.eng.toSymList getC[cArg;`excludeEnvs;0#`];
 exProcs:.ctrl.eng.toSymList getC[cArg;`excludeProcs;0#`];
 pFilt:select from process where (not uid=proc0`uid), (not env in exEnvs), (not proc in exProcs), not luid in exProcs;
 .ctrl.procTbl:pFilt;
 ov:getC[cArg;`overrides;()!()];
 kdbTbl:.ctrl.eng.fromPlant[pFilt;proc0`uid;ov;.ctrl.startOnBoot];
 extTbl:.ctrl.loadExternalConfig[.ctrl.externalFile;getC[cArg;`external;()]];
 allProcs:.ctrl.eng.buildDeps kdbTbl,extTbl;
 allProcs:.ctrl.probeAlive allProcs;
 saved:.ctrl.eng.loadState .ctrl.stateFile;
 .ctrl.procs:.ctrl.eng.applyBootState[allProcs;saved;.ctrl.adoptRunning];
 .ctrl.events:.ctrl.eng.emptyEvents[];
 .ctrl.pendingEvents:.ctrl.eng.emptyEvents[];
 .ctrl.pollCnt:0j;
 .ctrl.lastPoll:0np;
 .ctrl.con:`tick`rdb!2#0Ni;
 .ctrl.uids:`tick`rdb!``;
 / Connect to admin:tick and admin:rdb via managed .hopen
 admTick:select from process where env=proc0`env, proc=`tick;
 if[0=count admTick;admTick:select from process where env=`admin, proc=`tick];
 if[0<count admTick;
  r:first admTick;
  .ctrl.uids[`tick]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 admRdb:select from process where env=proc0`env, proc=`rdb;
 if[0=count admRdb;admRdb:select from process where env=`admin, proc=`rdb];
 if[0<count admRdb;
  r:first admRdb;
  .ctrl.uids[`rdb]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
 .bt.stdOut0[`info;`ctrl] .bt.print["ctrl initialized: %0 targets (%1 KDB+, %2 external), state=%3"] (count .ctrl.procs;count kdbTbl;count extTbl;.ctrl.stateFile);
 .ctrl.summary[]
 }

.bt.addIff[`.ctrl.onTickUp]{[result] (not null .ctrl.uids`tick) and (.ctrl.uids`tick) in result`uid }
.bt.add[`.hopen.success;`.ctrl.onTickUp]{[result]
 .ctrl.con[`tick]:(first select from result where uid=.ctrl.uids`tick)`hdl;
 }

.bt.addIff[`.ctrl.onRdbUp]{[result] (not null .ctrl.uids`rdb) and (.ctrl.uids`rdb) in result`uid }
.bt.add[`.hopen.success;`.ctrl.onRdbUp]{[result]
 .ctrl.con[`rdb]:(first select from result where uid=.ctrl.uids`rdb)`hdl;
 }

.bt.addIff[`.ctrl.onPc]{[zw] zw in value .ctrl.con }
.bt.add[`.hopen.pc;`.ctrl.onPc]{[zw]
 roles:where .ctrl.con=zw;
 .ctrl.con[roles]:0Ni;
 }

.bt.addDelay[`.ctrl.loop]{`tipe`time!(`in;.ctrl.pollInterval)}
.bt.addIff[`.ctrl.loop]{ (not null .ctrl.pollInterval) and .ctrl.pollInterval > 00:00:00 }
.bt.add[`.ctrl.init`.ctrl.loop;`.ctrl.loop]{
 now:.z.P;
 p:.ctrl.probeAlive .ctrl.procs;
 p:.ctrl.probeStaleness[p;now];
 rec:.ctrl.eng.reconcile[p;now;`backoffSec`crashWindowSec!(.ctrl.backoffSec;.ctrl.crashWindowSec)];
 .ctrl.procs:rec`procs;
 .ctrl.pollCnt+:1j;
 .ctrl.lastPoll:now;
 if[0<count rec`events;
  .ctrl.appendEvents rec`events;
  .ctrl.eng.saveState[.ctrl.stateFile;.ctrl.procs];
  ];
 if[0<count rec`actions;
  .ctrl.applyActions rec`actions;
  ];
 }
.bt.addCatch[`.ctrl.loop]{[error]
 .bt.stdOut0[`error;`ctrl] .bt.print["ctrl.loop error: %0"] enlist error;
 }

.bt.addIff[`.ctrl.emit]{ .ctrl.publishBus and 0<count .ctrl.pendingEvents }
.bt.add[`.ctrl.loop;`.ctrl.emit]{
 evs:.ctrl.pendingEvents;
 .ctrl.pendingEvents:.ctrl.eng.emptyEvents[];
 `topic`payload!(`.ctrl.event;evs)
 }
.bt.addOnlyBehaviour[`.ctrl.emit]`.bus.sendTweet;
