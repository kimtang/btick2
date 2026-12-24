
d)lib %btick2%/blib/sched/sched.q
 Declarative Job Scheduler behaviour plugin (admin.sched): composable across btick2 plants; schedules cmd (non-blocking monitored OS runner with tree-kill timeouts), bus, ipc, and qfn jobs via 5-field cron, intervals, afterJob chains, and bus-native triggers (.watch.alert / .sched.trigger), with persisted state.dat, misfire catchUp, retries, operator IPC API (.sched.*), and admin:tick + bus telemetry.
 q) .import.require `sched

.import.require`sched.engine`pm3`hopen;

.sched.jobsTbl:.sched.eng.emptyJobs[]
.sched.statesTbl:.sched.eng.emptyStates[]
.sched.runsTbl:.sched.eng.emptyRuns[]
.sched.pendingRuns:.sched.eng.emptyRuns[]
.sched.maxRuns:5000j
.sched.pollInterval:00:00:05
.sched.pollCnt:0j
.sched.lastPoll:0np
.sched.bootTime:.z.P
.sched.jobsFile:""
.sched.stateFile:""
.sched.logDir:""
.sched.runDir:""
.sched.defaultWorkdir:""
.sched.publishTick:0b
.sched.publishBus:1b
.sched.runTable:`sched_run
.sched.con:enlist[`tick]!enlist 0Ni
.sched.uids:enlist[`tick]!enlist `
.sched.peerCon:(`$())!0#0Ni
.sched.peerUids:(`$())!0#`
.sched.qfnReg:(`$())!()
.sched.runSeq:0j
.sched.procTbl:()
.sched.busTopics:0#`

.sched.summary:{[]
 st:.sched.statesTbl;
 `jobs`enabled`paused`running`queued`totalRuns`failedJobs`pollCnt`lastPoll`stateFile!(
  count .sched.jobsTbl;
  count select from .sched.jobsTbl where enabled;
  count select from st where paused;
  count select from st where running;
  count select from st where queued;
  count .sched.runsTbl;
  count select from st where failCount>0;
  .sched.pollCnt;
  .sched.lastPoll;
  .sched.stateFile
  )
 }

d).sched.summary
 Return compact summary counts and metadata for the job scheduler
 q) .sched.summary[]

.sched.status:{[]
 j:select id,kind,enabled,cronStr,everySec,clock,afterJob,onBus,overlap,timeoutSec,maxRetries,misfire from .sched.jobsTbl;
 s:1!select id,paused,running,queued,lastRun,lastFinish,lastStatus,lastExitCode,lastDurationSec,runCount,failCount,nextRetryAt,nextDue,detail from .sched.statesTbl;
 j lj s
 }

d).sched.status
 Return all configured jobs joined with live scheduler state, last run status, and next due time
 q) .sched.status[]

.sched.jobs:{[] .sched.jobsTbl }

d).sched.jobs
 Return the raw normalized job definitions table
 q) .sched.jobs[]

.sched.running:{[]
 select id,activeRunId,activePid,activeStart,activeTrigger,activeLog from .sched.statesTbl where running
 }

d).sched.running
 Return currently executing jobs with active runId, PID, start time, and log path
 q) .sched.running[]

.sched.getRuns:{[n]
 r:.sched.runsTbl;
 if[(null n) or (n<=0) or n>=count r;:r];
 (neg "j"$n)#r
 }

d).sched.getRuns
 Return the latest n job execution history records (or all if n is null or <= 0)
 q) .sched.getRuns 20

.sched.registerJob:{[name;fn]
 nm:.sched.eng.toSym[name;`];
 if[null nm;:`ok`error!(0b;"invalid_name")];
 .sched.qfnReg[nm]:fn;
 `ok`name!(1b;nm)
 }

d).sched.registerJob
 Register an in-process Q callback function (fn[job;ctx] -> dict or bool) for jobs with kind=`qfn
 q) .sched.registerJob[`myTask;{[job;ctx] `ok`detail!(1b;"done")}]

.sched.saveState:{[]
 if[0=count .sched.stateFile;:0b];
 sf:hsym `$.self.normPath .sched.stateFile;
 @[{x set .sched.eng.exportSavedState .sched.statesTbl; 1b};sf;{[e] .bt.stdOut0[`warn;`sched] .bt.print["saveState failed: %0"] enlist e; 0b}]
 }

.sched.loadSavedState:{[]
 if[0=count .sched.stateFile;:()];
 sf:hsym `$.self.normPath .sched.stateFile;
 if[not sf~key sf;:()];
 @[get;sf;{[e] .bt.stdOut0[`warn;`sched] .bt.print["loadSavedState failed: %0"] enlist e; ()}]
 }

.sched.appendRuns:{[rows]
 if[(not 98h=type rows) or 0=count rows;:()];
 .sched.runsTbl,:rows;
 if[(count .sched.runsTbl) > .sched.maxRuns;
  .sched.runsTbl:(neg .sched.maxRuns)#.sched.runsTbl;
  ];
 .sched.pendingRuns,:rows;
 if[.sched.publishTick and not null .sched.con`tick;
  @[.sched.con`tick;(`upd;.sched.runTable;rows);{[e] .bt.stdOut0[`warn;`sched] .bt.print["admin tick sched_run publish failed: %0"] enlist e}];
  ];
 }

.sched.makeRunId:{[id]
 .sched.runSeq+:1j;
 `$.bt.print["%0_%1_%2"] (id;ssr[string .z.D;".";""];.sched.runSeq)
 }

.sched.makeLogPath:{[id;runId]
 if[0=count .sched.logDir;:""];
 ts:ssr[string `second$.z.T;":";""];
 .self.normPath .bt.print["%0/%1_%2_%3_%4.log"] (.sched.logDir;id;string .z.D;ts;runId)
 }

.sched.ensureDir:{[dirPath]
 if[0=count dirPath;:()];
 d:.self.normPath dirPath;
 if[(0<count d) and ":"=first d;d:1_d];
 cmd:$["w"~.self.os;
  .bt.print["powershell -NoProfile -Command \"New-Item -ItemType Directory -Force -Path '%0' | Out-Null\""] enlist ssr[d;"'";"''"];
  .bt.print["mkdir -p '%0'"] enlist ssr[d;"'";"'\\''"]];
 @[system;cmd;{}]
 }

.sched.readIntFile:{[fp]
 if[0=count fp;:0Ni];
 p:hsym `$.self.normPath fp;
 if[not p~key p;:0Ni];
 txt:@[{"c"$read1 x};p;{""}];
 if[0=count txt;:0Ni];
 "I"$trim first "\n" vs ssr[txt;"\r";""]
 }

.sched.killTree:{[pid]
 if[(null pid) or pid<=0i;:0b];
 cmd:$["w"~.self.os;
  .bt.print["taskkill /PID %0 /T /F >nul 2>nul"] enlist pid;
  .bt.print["kill -TERM -%0 2>/dev/null || kill -9 %0 2>/dev/null"] enlist pid];
 @[{system x; 1b};cmd;{0b}]
 }

.sched.pidAlive:{[pid]
 if[(null pid) or pid<=0i;:0b];
 if["w"~.self.os;
  out:@[system;.bt.print["tasklist /FI \"PID eq %0\" /FO CSV /NH"] enlist pid;{()}];
  if[0=count out;:0b];
  :any out like .bt.print["*\"%0\"*"] enlist pid
  ];
 @[{system x; 1b};.bt.print["kill -0 %0 2>/dev/null"] enlist pid;{0b}]
 }

.sched.expandCmd:{[tmpl;job;runId;trigger;ctx;logFile]
 d:`id`runId`trigger`context`logFile!(job`id;runId;trigger;ctx;logFile);
 if[`proc in key `.self;if[99h=type .self.proc;d:.self.proc,d]];
 if[`arg in key `.self;if[99h=type .self.arg;d:.self.arg,d]];
 .bt.print[tmpl] d
 }

.sched.spawnCmd:{[job;runId;trigger;ctx;logFile]
 .sched.ensureDir .sched.logDir;
 .sched.ensureDir .sched.runDir;
 rDir:.self.normPath .sched.runDir;
 cmdStr:.sched.expandCmd[job`cmd;job;runId;trigger;ctx;logFile];
 wd:$[0<count job`workdir;.sched.expandCmd[job`workdir;job;runId;trigger;ctx;logFile];.sched.defaultWorkdir];
 wd:.self.normPath wd;
 if[(0<count wd) and ":"=first wd;wd:1_wd];
 pidF:rDir,"/",string[runId],".pid";
 rcF:rDir,"/",string[runId],".rc";
 if["w"~.self.os;
  batF:rDir,"/",string[runId],".cmd";
  psF:rDir,"/",string[runId],".ps1";
  (hsym `$batF) 0: ("@echo off";cmdStr);
  esc:{ssr[x;"'";"''"]};
  psLines:(
   "$ErrorActionPreference = 'Continue'";
   .bt.print["$PID | Set-Content -Path '%0' -Encoding ASCII"] enlist esc pidF;
   .bt.print["$env:SCHED_JOB_ID = '%0'"] enlist esc string job`id;
   .bt.print["$env:SCHED_RUN_ID = '%0'"] enlist esc string runId;
   .bt.print["$env:SCHED_TRIGGER = '%0'"] enlist esc string trigger;
   .bt.print["$env:SCHED_CONTEXT = '%0'"] enlist esc ctx;
   $[0<count wd;.bt.print["if (Test-Path -LiteralPath '%0') { Set-Location -LiteralPath '%0' }"] enlist esc wd;""];
   "$rc = 1";
   "try {";
   .bt.print["  & cmd.exe /d /c \"\"%0\"\" *> '%1'"] (esc batF;esc logFile);
   "  if ($null -ne $LASTEXITCODE) { $rc = [int]$LASTEXITCODE } else { $rc = 0 }";
   "} catch {";
   .bt.print["  ($_ | Out-String) | Add-Content -Path '%0' -Encoding UTF8"] enlist esc logFile;
   "  $rc = 1";
   "}";
   .bt.print["$rc | Set-Content -Path '%0.tmp' -Encoding ASCII"] enlist esc rcF;
   .bt.print["Move-Item -Force -Path '%0.tmp' -Destination '%0'"] enlist esc rcF
   );
  (hsym `$psF) 0: {(),x} each psLines;
  launch:.bt.print["powershell -NoProfile -Command \"Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File','%0') -WindowStyle Hidden\""] enlist esc psF;
  ok:@[{system x; 1b};launch;{[e] .bt.stdOut0[`error;`sched] .bt.print["spawnCmd failed: %0"] enlist e; 0b}];
  :`ok`runDir`pidFile`rcFile!(ok;rDir;pidF;rcF)
  ];
 / POSIX runner
 shF:rDir,"/",string[runId],".sh";
 escS:{ssr[x;"'";"'\\''"]};
 shLines:(
  "#!/bin/sh";
  .bt.print["echo $$ > '%0'"] enlist escS pidF;
  .bt.print["export SCHED_JOB_ID='%0'"] enlist escS string job`id;
  .bt.print["export SCHED_RUN_ID='%0'"] enlist escS string runId;
  .bt.print["export SCHED_TRIGGER='%0'"] enlist escS string trigger;
  .bt.print["export SCHED_CONTEXT='%0'"] enlist escS ctx;
  $[0<count wd;.bt.print["cd '%0' 2>/dev/null || true"] enlist escS wd;""];
  .bt.print["(%0) >'%1' 2>&1"] (cmdStr;escS logFile);
  "rc=$?";
  .bt.print["echo $rc > '%0.tmp' && mv -f '%0.tmp' '%0'"] enlist escS rcF
  );
 (hsym `$shF) 0: {(),x} each shLines;
 launch:.bt.print["nohup sh '%0' >/dev/null 2>&1 </dev/null &"] enlist escS shF;
 ok:@[{system x; 1b};launch;{[e] .bt.stdOut0[`error;`sched] .bt.print["spawnCmd failed: %0"] enlist e; 0b}];
 `ok`runDir`pidFile`rcFile!(ok;rDir;pidF;rcF)
 }

.sched.cleanupRunFiles:{[rDir;runId]
 if[(0=count rDir) or null runId;:()];
 base:.self.normPath[rDir],"/",string runId;
 exts:(".pid";".rc";".rc.tmp";".ps1";".cmd";".sh");
 {[b;e] p:hsym `$b,e; if[p~key p;@[hdel;p;{}]]}[base;] each exts;
 }

.sched.onComplete:{[ev]
 now:.z.P;
 id:ev`id; runId:ev`runId; kind:ev`kind; trigger:ev`trigger;
 status:ev`status; exitCode:ev`exitCode; durSec:ev`durSec;
 attempt:ev`attempt; logPath:ev`logPath; detail:ev`detail;
 jIdx:first where .sched.jobsTbl[`id]=id;
 sIdx:first where .sched.statesTbl[`id]=id;
 if[null sIdx;:()];
 st:.sched.statesTbl sIdx;
 st[`running]:0b;
 st[`activeRunId]:`;
 st[`activePid]:0Ni;
 st[`activeStart]:0np;
 st[`activeTrigger]:`;
 st[`activeLog]:"";
 st[`activeRunDir]:"";
 st[`lastFinish]:now;
 st[`lastStatus]:status;
 st[`lastExitCode]:"i"$exitCode;
 st[`lastDurationSec]:"f"$durSec;
 st[`detail]:detail;
 if[not null jIdx;
  job:.sched.jobsTbl jIdx;
  st:.sched.eng.planRetry[job;st;status;now];
  ];
 .sched.statesTbl[sIdx]:st;
 .sched.saveState[];
 .sched.appendRuns enlist `time`sym`runId`kind`trigger`status`exitCode`durationSec`attempt`logPath`detail!(
  now;id;runId;kind;trigger;status;"i"$exitCode;"f"$durSec;"j"$attempt;logPath;detail);
 .bt.stdOut0[$[status=`OK;`info;`warn];`sched] .bt.print["job %0 (%1) %2 rc=%3 dur=%4s: %5"] (id;runId;status;exitCode;durSec;detail);
 / Trigger downstream afterJob chain on OK
 chained:.sched.eng.findChained[.sched.jobsTbl;.sched.statesTbl;id;status];
 if[0<count chained;
  cCtx:.bt.print["afterJob:%0(%1)"] (id;runId);
  {.sched.startJob[x;`afterJob;0np;y]}[;cCtx] each chained;
  ];
 }

.sched.startJob:{[id;trigger;fireSlot;ctx]
 jIdx:first where .sched.jobsTbl[`id]=id;
 sIdx:first where .sched.statesTbl[`id]=id;
 if[(null jIdx) or null sIdx;:`ok`error!(0b;"unknown_job")];
 job:.sched.jobsTbl jIdx;
 st:.sched.statesTbl sIdx;
 now:.z.P;
 nowClk:$[job[`clock]=`utc;.z.p;now];
 slot:$[null fireSlot;nowClk;fireSlot];
 / Overlap guard
 if[st`running;
  if[job[`overlap]=`queue;
   .sched.statesTbl[sIdx;`queued]:1b;
   .sched.statesTbl[sIdx;`queuedTrigger]:trigger;
   .sched.statesTbl[sIdx;`queuedCtx]:ctx;
   if[trigger in `cron`interval`misfire;.sched.statesTbl[sIdx;`lastFireSlot]:slot];
   :`ok`status`detail!(1b;`QUEUED;"already running; queued")
   ];
  if[trigger in `cron`interval`misfire;.sched.statesTbl[sIdx;`lastFireSlot]:slot];
  rid:.sched.makeRunId id;
  .sched.appendRuns enlist `time`sym`runId`kind`trigger`status`exitCode`durationSec`attempt`logPath`detail!(
   now;id;rid;job`kind;trigger;`SKIPPED;0Ni;0f;0j;"";"overlap skip: previous run still active");
  :`ok`status`detail!(0b;`SKIPPED;"overlap skip")
  ];
 rid:.sched.makeRunId id;
 att:$[trigger=`retry;st`retryCount;0j];
 st[`lastRun]:now;
 if[trigger in `cron`interval`misfire;st[`lastFireSlot]:slot];
 if[trigger=`bus;st[`lastBusTrigger]:now];
 if[not trigger=`retry;st[`retryCount]:0j;st[`nextRetryAt]:0np];
 st[`runCount]+:1j;
 k:job`kind;
 / Synchronous in-process kinds: bus, qfn, ipc
 if[k=`bus;
  .sched.statesTbl[sIdx]:st;
  t0:.z.P;
  ok:$[null job`topic;0b;
   @[{.bt.action[`.bus.sendTweet] `topic`payload!(x;y); 1b}[job`topic;];`jobId`runId`trigger`ctx`payload!(id;rid;trigger;ctx;job`payload);{0b}]];
  dur:("j"$.z.P - t0) % 1e9;
  .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;k;trigger;$[ok;`OK;`FAILED];$[ok;0i;1i];dur;att;"";$[ok;.bt.print["published bus topic %0"] enlist job`topic;"bus publish failed"]);
  :`ok`runId`status!(ok;rid;$[ok;`OK;`FAILED])
  ];
 if[k=`qfn;
  .sched.statesTbl[sIdx]:st;
  t0:.z.P;
  fnSym:job`fn;
  res:$[not fnSym in key .sched.qfnReg;
   `ok`detail!(0b;.bt.print["unregistered qfn: %0"] enlist fnSym);
   @[.sched.qfnReg[fnSym][job;];`runId`trigger`ctx`payload!(rid;trigger;ctx;job`payload);{[e] `ok`detail!(0b;.bt.print["qfn error: %0"] enlist e)}]];
  ok:$[99h=type res;.sched.eng.toBool[res`ok;1b];-1h=type res;res;1b];
  det:$[99h=type res;$[`detail in key res;.sched.eng.toStr res`detail;"ok"];"ok"];
  dur:("j"$.z.P - t0) % 1e9;
  .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;k;trigger;$[ok;`OK;`FAILED];$[ok;0i;1i];dur;att;"";det);
  :`ok`runId`status!(ok;rid;$[ok;`OK;`FAILED])
  ];
 if[k=`ipc;
  .sched.statesTbl[sIdx]:st;
  t0:.z.P;
  tgt:job`target;
  hdl:$[tgt in key .sched.peerCon;.sched.peerCon tgt;0Ni];
  res:$[null hdl;
   `ok`detail!(0b;.bt.print["ipc target %0 not connected"] enlist tgt);
   null job`fn;
   `ok`detail!(0b;"missing fn for ipc job");
   @[{x (y;z); `ok`detail!(1b;"ipc ok")}[hdl;job`fn;];`jobId`runId`trigger`ctx`payload!(id;rid;trigger;ctx;job`payload);{[e] `ok`detail!(0b;.bt.print["ipc error: %0"] enlist e)}]];
  ok:res`ok;
  dur:("j"$.z.P - t0) % 1e9;
  .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;k;trigger;$[ok;`OK;`FAILED];$[ok;0i;1i];dur;att;"";res`detail);
  :`ok`runId`status!(ok;rid;$[ok;`OK;`FAILED])
  ];
 / Asynchronous monitored external command: cmd
 logF:.sched.makeLogPath[id;rid];
 sp:.sched.spawnCmd[job;rid;trigger;ctx;logF];
 if[not sp`ok;
  .sched.statesTbl[sIdx]:st;
  .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;k;trigger;`FAILED;1i;0f;att;logF;"failed to spawn detached command");
  :`ok`runId`status!(0b;rid;`FAILED)
  ];
 st[`running]:1b;
 st[`activeRunId]:rid;
 st[`activePid]:0Ni;
 st[`activeStart]:now;
 st[`activeTrigger]:trigger;
 st[`activeLog]:logF;
 st[`activeRunDir]:sp`runDir;
 st[`lastStatus]:`STARTED;
 st[`detail]:ctx;
 .sched.statesTbl[sIdx]:st;
 .sched.saveState[];
 .sched.appendRuns enlist `time`sym`runId`kind`trigger`status`exitCode`durationSec`attempt`logPath`detail!(
  now;id;rid;k;trigger;`STARTED;0Ni;0f;att;logF;ctx);
 .bt.stdOut0[`info;`sched] .bt.print["started cmd job %0 (%1) trigger=%2"] (id;rid;trigger);
 `ok`runId`status`logPath!(1b;rid;`STARTED;logF)
 }

.sched.pollActive:{[]
 actIdx:where .sched.statesTbl`running;
 if[0=count actIdx;:()];
 now:.z.P;
 {[now;idx]
  st:.sched.statesTbl idx;
  id:st`id;
  jIdx:first where .sched.jobsTbl[`id]=id;
  if[null jIdx;:()];
  job:.sched.jobsTbl jIdx;
  rDir:st`activeRunDir;
  rid:st`activeRunId;
  logF:st`activeLog;
  trig:st`activeTrigger;
  att:$[trig=`retry;st`retryCount;0j];
  dur:("j"$now - st`activeStart) % 1e9;
  pidF:rDir,"/",string[rid],".pid";
  rcF:rDir,"/",string[rid],".rc";
  / Harvest PID once written
  pid:st`activePid;
  if[null pid;
   pid:.sched.readIntFile pidF;
   if[not null pid;.sched.statesTbl[idx;`activePid]:pid];
   ];
  / 1. Check completion sentinel
  rc:.sched.readIntFile rcF;
  if[not null rc;
   .sched.cleanupRunFiles[rDir;rid];
   status:$[rc=0i;`OK;`FAILED];
   det:.bt.print["exit=%0 dur=%1s"] (rc;dur);
   .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;job`kind;trig;status;rc;dur;att;logF;det);
   :()
   ];
  / 2. Check wall-clock timeout
  if[(job[`timeoutSec]>0j) and dur >= "f"$job`timeoutSec;
   if[not null pid;.sched.killTree pid];
   .sched.cleanupRunFiles[rDir;rid];
   det:.bt.print["killed after timeoutSec=%0 (pid=%1)"] (job`timeoutSec;pid);
   .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;job`kind;trig;`TIMEOUT;-1i;dur;att;logF;det);
   :()
   ];
  / 3. Orphan/crash check (after 5s grace period once PID known)
  if[(not null pid) and dur > 5f;
   if[not .sched.pidAlive pid;
    / Re-check rcF once in case it finished right as we checked
    rc2:.sched.readIntFile rcF;
    .sched.cleanupRunFiles[rDir;rid];
    $[not null rc2;
      .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;job`kind;trig;$[rc2=0i;`OK;`FAILED];rc2;dur;att;logF;.bt.print["exit=%0 dur=%1s"] (rc2;dur));
      .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(id;rid;job`kind;trig;`FAILED;-1i;dur;att;logF;.bt.print["runner pid %0 disappeared without exit sentinel"] enlist pid)];
    ];
   ];
  }[now;] each actIdx;
 }

.sched.tickNow:{[]
 .sched.pollActive[];
 nowL:.z.P;
 nowU:.z.p;
 ev:.sched.eng.evalDue[.sched.jobsTbl;.sched.statesTbl;nowL;nowU;.sched.bootTime];
 .sched.statesTbl:ev`states;
 .sched.pollCnt+:1j;
 .sched.lastPoll:nowL;
 if[0<count ev`due;
  {.sched.startJob[x`id;x`trigger;x`fireSlot;x`ctx]} each ev`due;
  ];
 ev`due
 }

d).sched.tickNow
 Poll active external jobs and evaluate all schedules immediately, returning newly triggered due rows
 q) .sched.tickNow[]

.sched.runNow:{[id;opts]
 jid:.sched.eng.toSym[id;`];
 ctx:$[10h=type opts;opts;99h=type opts;$[`ctx in key opts;.sched.eng.toStr opts`ctx;"manual"];"manual"];
 trig:$[99h=type opts;$[`trigger in key opts;.sched.eng.toSym[opts`trigger;`manual];`manual];`manual];
 .sched.startJob[jid;trig;0np;ctx]
 }

d).sched.runNow
 Trigger a job immediately by id with optional context string or opts dict (`ctx`trigger)
 q) .sched.runNow[`agy_health;"operator check"]

.sched.pause:{[id]
 jid:.sched.eng.toSym[id;`];
 idx:first where .sched.statesTbl[`id]=jid;
 if[null idx;:`ok`error!(0b;"unknown_job")];
 .sched.statesTbl[idx;`paused]:1b;
 .sched.saveState[];
 `ok`id`paused!(1b;jid;1b)
 }

d).sched.pause
 Pause scheduled/bus execution for job id (persisted to state.dat)
 q) .sched.pause `agy_health

.sched.resume:{[id]
 jid:.sched.eng.toSym[id;`];
 idx:first where .sched.statesTbl[`id]=jid;
 if[null idx;:`ok`error!(0b;"unknown_job")];
 .sched.statesTbl[idx;`paused]:0b;
 .sched.saveState[];
 `ok`id`paused!(1b;jid;0b)
 }

d).sched.resume
 Resume scheduled/bus execution for job id (persisted to state.dat)
 q) .sched.resume `agy_health

.sched.cancel:{[id]
 jid:.sched.eng.toSym[id;`];
 idx:first where .sched.statesTbl[`id]=jid;
 if[null idx;:`ok`error!(0b;"unknown_job")];
 st:.sched.statesTbl idx;
 if[not st`running;:`ok`error!(0b;"not_running")];
 if[not null st`activePid;.sched.killTree st`activePid];
 .sched.cleanupRunFiles[st`activeRunDir;st`activeRunId];
 dur:("j"$.z.P - st`activeStart) % 1e9;
 jIdx:first where .sched.jobsTbl[`id]=jid;
 k:$[null jIdx;`cmd;.sched.jobsTbl[jIdx;`kind]];
 .sched.onComplete `id`runId`kind`trigger`status`exitCode`durSec`attempt`logPath`detail!(jid;st`activeRunId;k;st`activeTrigger;`CANCELLED;-1i;dur;0j;st`activeLog;"cancelled by operator");
 `ok`id`status!(1b;jid;`CANCELLED)
 }

d).sched.cancel
 Terminate a currently running external cmd job tree and mark it CANCELLED
 q) .sched.cancel `agy_health

.sched.loadJobsConfig:{[cfgPath;inlineJobs]
 rawFile:$[0<count cfgPath;
  [p:hsym `$.self.normPath cfgPath;
   $[p~key p;
    @[{.json.k .j.k "c"$read1 x};p;{[p;e] .bt.stdOut0[`error;`sched] .bt.print["failed to parse jobsFile %0: %1"] (p;e); ()!()}[cfgPath]];
    [.bt.stdOut0[`warn;`sched] .bt.print["jobsFile not found: %0"] enlist cfgPath; ()!()]]];
  ()!()];
 t1:.sched.eng.normJobs rawFile;
 t2:.sched.eng.normJobs inlineJobs;
 $[0=count t1;t2;0=count t2;t1;(select from t1 where not id in t2`id),t2]
 }

.sched.handleBusTopic:{[topic;payload]
 now:.z.P;
 idxList:where .sched.jobsTbl[`onBus]=topic;
 if[0=count idxList;:()];
 {[now;payload;jIdx]
  job:.sched.jobsTbl jIdx;
  sIdx:first where .sched.statesTbl[`id]=job`id;
  if[null sIdx;:()];
  st:.sched.statesTbl sIdx;
  m:.sched.eng.matchBusAlert[job;st;payload;now];
  if[m`matched;
   .sched.startJob[job`id;`bus;0np;m`ctx];
   ];
  }[now;payload;] each idxList;
 }

.sched.wireBusTopics:{[topics]
 ts:(distinct topics) except `;
 newTs:ts except .sched.busTopics;
 if[0=count newTs;:()];
 {[tp]
  if[not tp in exec sym from 0!.bt.repository where mode=`behaviour;
   .bt.add[`;tp]{[payload] .bt.md[`payload] payload};
   ];
  hSym:`$.bt.print[".sched.onBus.%0"] enlist ssr[string tp;".";"_"];
  .bt.add[tp;hSym]{[tp;payload] .sched.handleBusTopic[tp;payload]}[tp;];
  .bt.addCatch[hSym]{[tp;error] .bt.stdOut0[`error;`sched] .bt.print["onBus %0 error: %1"] (tp;error)}[tp;];
  } each newTs;
 .sched.busTopics:distinct .sched.busTopics,newTs;
 / Refresh bus.client topic list & handshake if already connected
 if[`topic in key `.bus;
  .bus.topic:distinct .bus.topic,.sched.busTopics;
  if[`con in key `.bus;
   if[(99h=type .bus.con) and not 98h=type key .bus.con;
    if[not null .bus.con`hdl;
     @[neg .bus.con`hdl;(".bt.action";`.bus.server.con.handshake;.self.proc,.bt.md[`topic] .bus.topic);{}];
     ];
    ];
   ];
  ];
 }

.sched.wireIpcPeers:{[jobs;process]
 if[(0=count jobs) or (not 98h=type process) or 0=count process;:()];
 tgts:(distinct exec target from jobs where kind=`ipc) except `;
 {[process;tgt]
  if[tgt in key .sched.peerUids;:()];
  m:select from process where (luid=tgt) or uid=tgt;
  if[0=count m;
   .bt.stdOut0[`warn;`sched] .bt.print["ipc job target '%0' not found in .self.process"] enlist tgt;
   :()
   ];
  r:first m;
  .sched.peerUids[tgt]:r`uid;
  .sched.peerCon[tgt]:0Ni;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  }[process;] each tgts;
 }

.sched.reload:{[]
 if[0=count .sched.jobsFile;:`ok`error!(0b;"no_jobsFile")];
 newJobs:.sched.loadJobsConfig[.sched.jobsFile;()];
 freshSt:.sched.eng.initStates[newJobs;.z.P;.z.p];
 curSaved:.sched.eng.exportSavedState .sched.statesTbl;
 mergedSt:.sched.eng.applySavedState[freshSt;curSaved];
 / Preserve currently running jobs in mergedSt
 runIds:exec id from .sched.statesTbl where running;
 if[0<count runIds;
  oldMap:(.sched.statesTbl`id)!{x} each .sched.statesTbl;
  mergedSt:raze {[oldMap;runIds;st]
   if[(st`id) in runIds;:enlist oldMap st`id];
   enlist st
   }[oldMap;runIds;] each mergedSt;
  ];
 .sched.jobsTbl:newJobs;
 .sched.statesTbl:mergedSt;
 .sched.wireBusTopics exec onBus from newJobs where not null onBus;
 .sched.wireIpcPeers[newJobs;.sched.procTbl];
 .sched.saveState[];
 .bt.stdOut0[`info;`sched] .bt.print["reloaded %0 job(s) from %1"] (count newJobs;.sched.jobsFile);
 `ok`jobs!(1b;count newJobs)
 }

d).sched.reload
 Hot-reload jobsFile preserving paused flags, run counts, and currently running jobs
 q) .sched.reload[]

/ Pre-register standard bus trigger topics at load time so .bus.client.init subscribes automatically
if[not `.sched.trigger in exec sym from 0!.bt.repository where mode=`behaviour;
 .bt.add[`;`.sched.trigger]{[payload] .bt.md[`payload] payload};
 ];
if[not `.watch.alert in exec sym from 0!.bt.repository where mode=`behaviour;
 .bt.add[`;`.watch.alert]{[payload] .bt.md[`payload] payload};
 ];

.bt.add[`.sched.trigger;`.sched.onTrigger]{[payload]
 rows:$[98h=type payload;{x} each payload;99h=type payload;enlist payload;0h=type payload;raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each payload;()];
 {[r]
  if[not 99h=type r;:()];
  jid:.sched.eng.toSym[$[`jobId in key r;r`jobId;`id in key r;r`id;`];`];
  if[null jid;:()];
  ctx:$[`ctx in key r;.sched.eng.toStr r`ctx;`detail in key r;.sched.eng.toStr r`detail;"bus .sched.trigger"];
  .sched.startJob[jid;`bus;0np;ctx];
  } each rows;
 }
.bt.addCatch[`.sched.onTrigger]{[error]
 .bt.stdOut0[`error;`sched] .bt.print["onTrigger error: %0"] enlist error;
 }

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.hopen.init;`.sched.init]{[process;proc0;schema]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.sched.loop~/:{[a] @[{x 0};a;`]} each arg;
 sArg:@[{x[`arg;`sched]};proc0;()!()];
 if[not 99h=type sArg;sArg:()!()];
 getS:{[d;k;def] $[k in key d;d k;def]};
 pi:getS[sArg;`pollInterval;00:00:05];
 pi:$[10h=type pi;"V"$pi;-19h=type pi;pi;-16h=type pi;"v"$pi;00:00:05];
 .sched.pollInterval:$[null pi;00:00:00;pi];
 .sched.runTable:.sched.eng.toSym[getS[sArg;`runTable;`sched_run];`sched_run];
 .sched.publishBus:.sched.eng.toBool[getS[sArg;`publishBus;1b];1b];
 hasSch:(98h=type schema) and .sched.runTable in schema`tname;
 .sched.publishTick:.sched.eng.toBool[getS[sArg;`publishTick;hasSch];hasSch];
 tmplDict:proc0;
 if[`arg in key `.self;if[99h=type .self.arg;tmplDict:.self.arg,tmplDict]];
 jfRaw:.sched.eng.toStr getS[sArg;`jobsFile;""];
 .sched.jobsFile:$[0<count jfRaw;.self.normPath .bt.print[jfRaw] tmplDict;""];
 sfRaw:.sched.eng.toStr getS[sArg;`stateFile;""];
 .sched.stateFile:.self.normPath $[0<count sfRaw;.bt.print[sfRaw] tmplDict;.bt.print["%dataDir%/%env%/sched/state.dat"] proc0];
 if[(0<count .sched.stateFile) and ":"=first .sched.stateFile;.sched.stateFile:1_.sched.stateFile];
 ldRaw:.sched.eng.toStr getS[sArg;`logDir;""];
 .sched.logDir:.self.normPath $[0<count ldRaw;.bt.print[ldRaw] tmplDict;.bt.print["%dataDir%/%env%/sched/logs"] proc0];
 if[(0<count .sched.logDir) and ":"=first .sched.logDir;.sched.logDir:1_.sched.logDir];
 rdRaw:.sched.eng.toStr getS[sArg;`runDir;""];
 .sched.runDir:.self.normPath $[0<count rdRaw;.bt.print[rdRaw] tmplDict;.bt.print["%dataDir%/%env%/sched/run"] proc0];
 if[(0<count .sched.runDir) and ":"=first .sched.runDir;.sched.runDir:1_.sched.runDir];
 .sched.defaultWorkdir:$[`root in key tmplDict;.self.normPath .sched.eng.toStr tmplDict`root;""];
 .sched.procTbl:process;
 .sched.bootTime:.z.P;
 .sched.jobsTbl:.sched.loadJobsConfig[.sched.jobsFile;getS[sArg;`jobs;()]];
 .sched.statesTbl:.sched.eng.initStates[.sched.jobsTbl;.z.P;.z.p];
 saved:.sched.loadSavedState[];
 .sched.statesTbl:.sched.eng.applySavedState[.sched.statesTbl;saved];
 .sched.runsTbl:.sched.eng.emptyRuns[];
 .sched.pendingRuns:.sched.eng.emptyRuns[];
 .sched.pollCnt:0j;
 .sched.lastPoll:0np;
 .sched.con:enlist[`tick]!enlist 0Ni;
 .sched.uids:enlist[`tick]!enlist `;
 .sched.peerCon:(`$())!0#0Ni;
 .sched.peerUids:(`$())!0#`;
 .sched.busTopics:0#`;
 .sched.ensureDir .sched.logDir;
 .sched.ensureDir .sched.runDir;
 admTick:select from process where env=proc0`env, proc=`tick;
 if[0=count admTick;admTick:select from process where env=`admin, proc=`tick];
 if[0<count admTick;
  r:first admTick;
  .sched.uids[`tick]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 .sched.wireIpcPeers[.sched.jobsTbl;process];
 .sched.wireBusTopics exec onBus from .sched.jobsTbl where not null onBus;
 .bt.stdOut0[`info;`sched] .bt.print["sched initialized: %0 job(s), pollInterval=%1, publishTick=%2"] (count .sched.jobsTbl;.sched.pollInterval;.sched.publishTick);
 .sched.summary[]
 }

.bt.addIff[`.sched.onTickUp]{[result] (not null .sched.uids`tick) and (.sched.uids`tick) in result`uid }
.bt.add[`.hopen.success;`.sched.onTickUp]{[result]
 .sched.con[`tick]:(first select from result where uid=.sched.uids`tick)`hdl;
 }

.bt.addIff[`.sched.onPeerUp]{[result] any (value .sched.peerUids) in result`uid }
.bt.add[`.hopen.success;`.sched.onPeerUp]{[result]
 rMap:(result`uid)!result`hdl;
 tgts:where .sched.peerUids in result`uid;
 {[rMap;t] .sched.peerCon[t]:rMap .sched.peerUids t}[rMap;] each tgts;
 }

.bt.addIff[`.sched.onPc]{[zw] (zw in value .sched.con) or zw in value .sched.peerCon }
.bt.add[`.hopen.pc;`.sched.onPc]{[zw]
 roles:where .sched.con=zw;
 if[0<count roles;.sched.con[roles]:0Ni];
 pRoles:where .sched.peerCon=zw;
 if[0<count pRoles;.sched.peerCon[pRoles]:0Ni];
 }

.bt.addDelay[`.sched.loop]{`tipe`time!(`in;.sched.pollInterval)}
.bt.addIff[`.sched.loop]{ (not null .sched.pollInterval) and .sched.pollInterval > 00:00:00 }
.bt.add[`.sched.init`.sched.loop;`.sched.loop]{
 .sched.tickNow[];
 }
.bt.addCatch[`.sched.loop]{[error]
 .bt.stdOut0[`error;`sched] .bt.print["sched.loop error: %0"] enlist error;
 }

.bt.addIff[`.sched.emit]{ .sched.publishBus and 0<count .sched.pendingRuns }
.bt.add[`.sched.loop`.sched.onTrigger;`.sched.emit]{
 rs:.sched.pendingRuns;
 .sched.pendingRuns:.sched.eng.emptyRuns[];
 (.bt.md[`topic]`.sched.event),.bt.md[`payload] rs
 }
.bt.addOnlyBehaviour[`.sched.emit]`.bus.sendTweet;
