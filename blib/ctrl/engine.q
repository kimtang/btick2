
d)lib %btick2%/blib/ctrl/engine.q
 Pure headless process-control engine for blib/ctrl: role-tier inference, dependency DAG topological sorting, external registry normalization, exponential backoff, crash-loop quarantine, state persistence, and reconciliation (zero IPC, zero timers).
 q) .import.require `ctrl.engine

.ctrl.eng.summary:{ `inferTier`buildDeps`topoOrder`normExternal`backoffSec`pruneCrashes`applyBootState`reconcile`saveState`loadState }

d).ctrl.eng.summary
 Return the list of public functions provided by ctrl.engine
 q) .ctrl.eng.summary[]

.ctrl.eng.emptyProcs:{[]
 flip`id`kind`env`proc`uid`tier`dependsOn`desiredState`restartPolicy`status`alive`pid`stale`staleSec`restarts`crashTimes`nextRetryAt`lastStart`lastChange`maintReason`maxRestartsIn10m`killOnStale`startCmd`stopCmd`pidFile`procMatch`healthTable`healthSym`healthMaxAgeSec`healthClock!(
  `$();`$();`$();`$();`$();0#0j;();`$();`$();`$();0#0b;0#0Ni;0#0b;0#0j;0#0j;();0#0np;0#0np;0#0np;();0#0j;0#0b;();();();();`$();`$();0#0j;`$())
 }

.ctrl.eng.emptyEvents:{[]
 flip`time`id`kind`event`oldStatus`newStatus`pid`detail!(`timestamp$();`$();`$();`$();`$();`$();0#0Ni;())
 }

.ctrl.eng.emptyActions:{[]
 flip`id`kind`action`reason!(`$();`$();`$();())
 }

.ctrl.eng.toStr:{[x]
 if[10h=type x;:x];
 if[-10h=type x;:enlist x];
 if[-11h=type x;:$[null x;"";string x]];
 if[any x~/:(::;`);:""];
 $[0h=type x;$[0=count x;"";.ctrl.eng.toStr first x];string x]
 }

.ctrl.eng.toSym:{[x;def]
 if[-11h=type x;:$[null x;def;x]];
 if[10h=type x;:$[0=count trim x;def;`$trim x]];
 if[-10h=type x;:`$enlist x];
 def
 }

.ctrl.eng.toSymList:{[x]
 if[any x~/:(::;`;"");:0#`];
 if[-11h=type x;:$[null x;0#`;enlist x]];
 if[11h=type x;:x where not null x];
 if[10h=type x;:(`$trim each "," vs x) except `];
 if[0h=type x;:raze .ctrl.eng.toSymList each x];
 0#`
 }

.ctrl.eng.toLong:{[x;def]
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;"j"$x]];
 if[10h=type x;:def^"J"$trim x];
 def
 }

.ctrl.eng.toBool:{[x;def]
 if[-1h=type x;:x];
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;0<>x]];
 if[-11h=type x;:$[x in `true`yes`on`1;1b;x in `false`no`off`0;0b;def]];
 if[10h=type x;:def^`true`yes`on`1`false`no`off`0!(1b;1b;1b;1b;0b;0b;0b;0b) `$lower trim x];
 def
 }

.ctrl.eng.inferTier:{[env;proc;libs;kind]
 ls:.ctrl.eng.toSymList libs;
 if[not kind=`kdb;
  base:$[env=`admin;80j;null env;200j;180j];
  :base+$[kind=`service;0j;kind=`feed;10j;20j]
  ];
 envOff:$[env=`admin;0j;100j];
 role:$[(`bus.server in ls) or proc=`bus;10j;
        (`tick.stream in ls) or proc=`tick;20j;
        (`tick.replay in ls) or proc=`replay;30j;
        (`tick.sub in ls) or proc=`rdb;32j;
        (`tick.cdb in ls) or proc like "cdb*";34j;
        (`tick.hdb in ls) or proc like "hdb*";36j;
        (`bf in ls) or proc=`backfill;38j;
        (`tick.gw in ls) or proc=`gw;40j;
        (`ctrl in ls) or (`hk in ls) or (`watch in ls) or (`sched in ls) or proc in `ctrl`hk`watch`sched;45j;
        env=`risk;50j;
        60j];
 envOff+role
 }

d).ctrl.eng.inferTier
 Infer numeric startup tier for a KDB+ or external process (admin first, then bus -> tick -> replay/rdb/cdb/hdb/backfill -> gw -> custom CEPs -> external)
 q) .ctrl.eng.inferTier[`solana;`tick;`bus.client`tick.stream;`kdb]

.ctrl.eng.buildDeps:{[procs]
 if[0=count procs;:procs];
 allIds:procs`id;
 kdbP:select id,env,proc,tier from procs where kind=`kdb;
 admBus:exec id from kdbP where env=`admin, tier=10j;
 update dependsOn:{[allIds;kdbP;admBus;r]
  ex:.ctrl.eng.toSymList r`dependsOn;
  inf:0#`;
  if[r[`kind]=`kdb;
   ev:r`env; t:r`tier; envOff:$[ev=`admin;0j;100j]; baseT:t-envOff;
   tBus:envOff+10j; tTick:envOff+20j; tRep:envOff+30j; tData:envOff+32 34 36j;
   sameBus:exec id from kdbP where env=ev, tier=tBus;
   sameTick:exec id from kdbP where env=ev, tier=tTick;
   sameReplay:exec id from kdbP where env=ev, tier=tRep;
   sameData:exec id from kdbP where env=ev, tier in tData;
   if[(not ev=`admin) and baseT=10j;inf,:admBus];
   if[baseT>10j;inf,:sameBus];
   if[baseT in 30 32j;inf,:sameTick];
   if[baseT=34j;inf,:sameReplay];
   if[baseT=40j;inf,:sameData];
   if[(baseT>=50j) and 0<count sameTick;inf,:sameTick];
   ];
  (distinct (inf,ex) inter allIds) except r`id
  }[allIds;kdbP;admBus;] each procs from procs
 }

d).ctrl.eng.buildDeps
 Merge inferred btick2 role dependencies with explicit dependsOn declarations for every target in procs
 q) .ctrl.eng.buildDeps procs

.ctrl.eng.topoOrder:{[procs]
 if[0=count procs;:0#`];
 / Deterministic base ordering by (tier, id)
 p:`tier`id xasc select id,tier,dependsOn from procs;
 ids:p`id;
 n:count ids;
 deps:ids!{[ids;d] ((),d) inter ids}[ids;] each p`dependsOn;
 res:0#`;
 rem:ids;
 done:0b;
 while[(0<count rem) and not done;
  ready:rem where {[res;deps;x] all (deps x) in res}[res;deps;] each rem;
  $[0<count ready;
   [pick:first ready; res,:pick; rem:rem except pick];
   [done:1b]
   ];
  ];
 / If a dependency cycle existed, append remaining nodes in (tier, id) order
 if[0<count rem;
  .bt.stdOut0[`warn;`ctrl] .bt.print["dependency cycle detected among: %0; falling back to tier order"] enlist ", " sv string rem;
  res,:rem;
  ];
 res
 }

d).ctrl.eng.topoOrder
 Return topologically sorted target ids respecting dependsOn with deterministic (tier, id) tie-breaking and cycle fallback
 q) .ctrl.eng.topoOrder procs

.ctrl.eng.normExtRow:{[raw;defId]
 if[not 99h=type raw;:()];
 getK:{[d;k;def] $[k in key d;d k;def]};
 id:.ctrl.eng.toSym[getK[raw;`id;defId];defId];
 if[null id;:()];
 kind:.ctrl.eng.toSym[getK[raw;`kind;`service];`service];
 if[not kind in `feed`service`scheduled;kind:`service];
 env:.ctrl.eng.toSym[getK[raw;`env;`];`];
 ds:.ctrl.eng.toSym[getK[raw;`desiredState;`UP];`UP];
 if[not ds in `UP`DOWN`MAINT;ds:`UP];
 rp:.ctrl.eng.toSym[getK[raw;`restartPolicy;`AUTO];`AUTO];
 if[not rp in `AUTO`ALERT_ONLY`MANUAL;rp:`AUTO];
 maxR:1j|.ctrl.eng.toLong[getK[raw;`maxRestartsIn10m;5j];5j];
 hMax:1j|.ctrl.eng.toLong[getK[raw;`healthMaxAgeSec;60j];60j];
 hClk:.ctrl.eng.toSym[getK[raw;`healthClock;`local];`local];
 if[not hClk in `local`utc;hClk:`local];
 kos:.ctrl.eng.toBool[getK[raw;`killOnStale;0b];0b];
 tier:.ctrl.eng.toLong[getK[raw;`tier;.ctrl.eng.inferTier[env;id;0#`;kind]];.ctrl.eng.inferTier[env;id;0#`;kind]];
 enlist `id`kind`env`proc`uid`tier`dependsOn`desiredState`restartPolicy`status`alive`pid`stale`staleSec`restarts`crashTimes`nextRetryAt`lastStart`lastChange`maintReason`maxRestartsIn10m`killOnStale`startCmd`stopCmd`pidFile`procMatch`healthTable`healthSym`healthMaxAgeSec`healthClock!(
  id;kind;env;id;id;tier;.ctrl.eng.toSymList getK[raw;`dependsOn;0#`];ds;rp;`DOWN;0b;0Ni;0b;0j;0j;0#0np;0np;0np;0np;"";maxR;kos;
  .ctrl.eng.toStr getK[raw;`startCmd;""];
  .ctrl.eng.toStr getK[raw;`stopCmd;""];
  .ctrl.eng.toStr getK[raw;`pidFile;""];
  .ctrl.eng.toStr getK[raw;`procMatch;""];
  .ctrl.eng.toSym[getK[raw;`healthTable;`];`];
  .ctrl.eng.toSym[getK[raw;`healthSym;`];`];
  hMax;hClk)
 }

.ctrl.eng.normExternal:{[raw]
 if[any raw~/:(::;`;();()!());:.ctrl.eng.emptyProcs[]];
 rows:$[98h=type raw;
  raze {[r] .ctrl.eng.normExtRow[r;`]} each raw;
  99h=type raw;
  [$[`external in key raw;:.ctrl.eng.normExternal raw`external;
    `processes in key raw;:.ctrl.eng.normExternal raw`processes;
    `id in key raw;.ctrl.eng.normExtRow[raw;`];
    raze {[d;k] .ctrl.eng.normExtRow[d k;k]}[raw;] each (key raw) except `]];
  0h=type raw;
  raze {[r] .ctrl.eng.normExtRow[r;`]} each raw;
  ()];
 if[0=count rows;:.ctrl.eng.emptyProcs[]];
 rows
 }

d).ctrl.eng.normExternal
 Normalize an external-process registry (dict, list of dicts, table, or config wrapper) into the standard ctrl procs table schema
 q) .ctrl.eng.normExternal enlist `id`kind`startCmd!(`cex_feed;`feed;"feeds.ps1 start cex")

.ctrl.eng.fromPlant:{[procTbl;selfUid;overrides;startOnBoot]
 if[0=count procTbl;:.ctrl.eng.emptyProcs[]];
 ov:$[99h=type overrides;overrides;()!()];
 p:select from procTbl where not uid=selfUid;
 if[0=count p;:.ctrl.eng.emptyProcs[]];
 rows:raze {[ov;sob;r]
  id:r`luid;
  o1:$[id in key ov;ov id;r[`proc] in key ov;ov r`proc;()!()];
  getO:{[d;k;def] $[k in key d;d k;def]};
  ds:.ctrl.eng.toSym[getO[o1;`desiredState;$[sob;`UP;`DOWN]];$[sob;`UP;`DOWN]];
  if[not ds in `UP`DOWN`MAINT;ds:`UP];
  rp:.ctrl.eng.toSym[getO[o1;`restartPolicy;`AUTO];`AUTO];
  if[not rp in `AUTO`ALERT_ONLY`MANUAL;rp:`AUTO];
  maxR:1j|.ctrl.eng.toLong[getO[o1;`maxRestartsIn10m;5j];5j];
  kos:.ctrl.eng.toBool[getO[o1;`killOnStale;0b];0b];
  exDep:.ctrl.eng.toSymList getO[o1;`dependsOn;0#`];
  tier:.ctrl.eng.toLong[getO[o1;`tier;.ctrl.eng.inferTier[r`env;r`proc;r`lib;`kdb]];.ctrl.eng.inferTier[r`env;r`proc;r`lib;`kdb]];
  hTbl:.ctrl.eng.toSym[getO[o1;`healthTable;`];`];
  hSym:.ctrl.eng.toSym[getO[o1;`healthSym;r`uid];r`uid];
  hMax:1j|.ctrl.eng.toLong[getO[o1;`healthMaxAgeSec;60j];60j];
  hClk:.ctrl.eng.toSym[getO[o1;`healthClock;`local];`local];
  if[not hClk in `local`utc;hClk:`local];
  enlist `id`kind`env`proc`uid`tier`dependsOn`desiredState`restartPolicy`status`alive`pid`stale`staleSec`restarts`crashTimes`nextRetryAt`lastStart`lastChange`maintReason`maxRestartsIn10m`killOnStale`startCmd`stopCmd`pidFile`procMatch`healthTable`healthSym`healthMaxAgeSec`healthClock!(
   id;`kdb;r`env;r`proc;r`uid;tier;exDep;ds;rp;`DOWN;0b;0Ni;0b;0j;0j;0#0np;0np;0np;0np;"";maxR;kos;
   "";"";"";"";hTbl;hSym;hMax;hClk)
  }[ov;startOnBoot;] each p;
 if[0=count rows;:.ctrl.eng.emptyProcs[]];
 rows
 }

d).ctrl.eng.fromPlant
 Build ctrl process rows from a .self.process table (excluding selfUid) with optional per-process overrides
 q) .ctrl.eng.fromPlant[.self.process;.self.proc`uid;()!();1b]

.ctrl.eng.backoffSec:{[n;sched]
 s:$[(7h=type sched) and 0<count sched;sched;5 15 60j];
 idx:0j|(n-1j)&(-1+count s);
 s idx
 }

d).ctrl.eng.backoffSec
 Compute exponential backoff delay in seconds for the n-th restart attempt using sched (default 5 15 60)
 q) .ctrl.eng.backoffSec[2j;5 15 60j]

.ctrl.eng.pruneCrashes:{[cts;now;winSec]
 c:$[12h=type cts;cts;0#0np];
 if[0=count c;:0#0np];
 cutoff:now - ("j"$winSec)*1000000000j;
 c where c >= cutoff
 }

d).ctrl.eng.pruneCrashes
 Retain only crash timestamps within the trailing winSec window relative to now
 q) .ctrl.eng.pruneCrashes[enlist .z.P;.z.P;600j]

.ctrl.eng.saveState:{[path;procs]
 if[0=count path;:0b];
 p:hsym `$.self.normPath path;
 st:select id,desiredState,status,maintReason,crashTimes,restarts,updatedAt:.z.P from procs;
 ok:@[{x 1: -8!y; 1b}[p;];st;{[p;e] .bt.stdOut0[`warn;`ctrl] .bt.print["failed to save ctrl state %0: %1"] (p;e); 0b}[path]];
 ok
 }

d).ctrl.eng.saveState
 Persist desiredState, maintenance flags, and quarantine/crash history to binary state file
 q) .ctrl.eng.saveState[statePath;procs]

.ctrl.eng.loadState:{[path]
 empty:flip`id`desiredState`status`maintReason`crashTimes`restarts`updatedAt!(`$();`$();`$();();();0#0j;0#0np);
 if[0=count path;:empty];
 p:hsym `$.self.normPath path;
 if[not p~key p;:empty];
 res:@[{-9!read1 x};p;{[p;e] .bt.stdOut0[`warn;`ctrl] .bt.print["failed to read ctrl state %0: %1"] (p;e); ()}[path]];
 if[(not 98h=type res) or not all `id`desiredState`status in cols res;:empty];
 res
 }

d).ctrl.eng.loadState
 Load persisted ctrl state table from binary state file (returning empty schema if missing/corrupt)
 q) .ctrl.eng.loadState statePath

.ctrl.eng.applyBootState:{[procs;saved;adoptRunning]
 if[0=count procs;:procs];
 sMap:$[(98h=type saved) and 0<count saved;1!select id,sDesired:desiredState,sStatus:status,sMaint:maintReason,sCrash:crashTimes,sRest:restarts from saved;
        1!flip`id`sDesired`sStatus`sMaint`sCrash`sRest!(`$();`$();`$();();();0#0j)];
 {[sMap;adopt;r]
  id:r`id;
  hasS:id in key sMap;
  if[hasS;
   sr:sMap id;
   r[`desiredState]:sr`sDesired;
   r[`maintReason]:sr`sMaint;
   r[`crashTimes]:sr`sCrash;
   r[`restarts]:0j^sr`sRest;
   if[sr[`sStatus]=`CRASH_LOOP;r[`status]:`CRASH_LOOP];
   ];
  if[r[`desiredState]=`MAINT;r[`status]:`MAINT;:r];
  if[r[`alive];
   if[(not hasS) and adopt;r[`desiredState]:`UP];
   if[not r[`status]=`CRASH_LOOP;r[`status]:`UP];
   :r
   ];
  if[not r[`status]=`CRASH_LOOP;
   r[`status]:$[r[`desiredState]=`DOWN;`DOWN;`DOWN]
   ];
  r
  }[sMap;adoptRunning;] each procs
 }

d).ctrl.eng.applyBootState
 Merge persisted state and live boot-adoption status into procs without restarting already-running targets
 q) .ctrl.eng.applyBootState[procs;saved;1b]

.ctrl.eng.reconcile:{[procs;now;cfg]
 if[0=count procs;:`procs`actions`events!(procs;.ctrl.eng.emptyActions[];.ctrl.eng.emptyEvents[])];
 c:$[99h=type cfg;cfg;()!()];
 sched:$[`backoffSec in key c;c`backoffSec;5 15 60j];
 winSec:$[`crashWindowSec in key c;c`crashWindowSec;600j];
 aliveMap:exec id!alive from procs;
 ord:.ctrl.eng.topoOrder procs;
 idxMap:(procs`id)!til count procs;
 outRows:procs;
 acts:.ctrl.eng.emptyActions[];
 evs:.ctrl.eng.emptyEvents[];
 i:0;
 while[i<count ord;
  tid:ord i;
  idx:idxMap tid;
  r:outRows idx;
  oldSt:r`status;
  cts:.ctrl.eng.pruneCrashes[r`crashTimes;now;winSec];
  r[`crashTimes]:cts;
  / Handle MAINT
  if[r[`desiredState]=`MAINT;
   if[not oldSt=`MAINT;
    r[`status]:`MAINT; r[`lastChange]:now;
    evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`maint_enter;oldSt;`MAINT;r`pid;r`maintReason);
    ];
   outRows[idx]:r; i+:1;
   ];
  / Handle DOWN
  if[not r[`desiredState]=`MAINT;
   if[r[`desiredState]=`DOWN;
    newSt:$[r`alive;`UP;`DOWN];
    if[not oldSt=newSt;
     r[`status]:newSt; r[`lastChange]:now;
     evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`state_change;oldSt;newSt;r`pid;"desiredState=DOWN");
     ];
    outRows[idx]:r; i+:1;
    ];
   ];
  / Handle UP
  if[r[`desiredState]=`UP;
   $[r`alive;
    [ / Target is alive
     $[(r`stale) and (r`killOnStale) and r[`restartPolicy]=`AUTO;
      [r[`status]:`DEGRADED; r[`lastChange]:now;
       acts,:enlist `id`kind`action`reason!(tid;r`kind;`restart;.bt.print["stale=%0s (killOnStale=1b)"] enlist r`staleSec);
       evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`restart_stale;oldSt;`DEGRADED;r`pid;.bt.print["stale=%0s"] enlist r`staleSec)];
      r`stale;
      [if[not oldSt=`DEGRADED;
        r[`status]:`DEGRADED; r[`lastChange]:now;
        evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`degraded;oldSt;`DEGRADED;r`pid;.bt.print["stale=%0s"] enlist r`staleSec);
        ]];
      [if[not oldSt=`UP;
        r[`status]:`UP; r[`lastChange]:now; r[`nextRetryAt]:0np;
        evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`recovered;oldSt;`UP;r`pid;"process alive");
        ]]
      ];
     ];
    [ / Target is NOT alive
     $[oldSt=`CRASH_LOOP;
      []; / Stay quarantined until explicit unquarantine
      r[`restartPolicy]=`MANUAL;
      [if[not oldSt=`DOWN;
        r[`status]:`DOWN; r[`lastChange]:now;
        evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`down_manual;oldSt;`DOWN;0Ni;"restartPolicy=MANUAL");
        ]];
      r[`restartPolicy]=`ALERT_ONLY;
      [if[not oldSt=`ALERT_DOWN;
        r[`status]:`ALERT_DOWN; r[`lastChange]:now;
        evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`alert_down;oldSt;`ALERT_DOWN;0Ni;"restartPolicy=ALERT_ONLY; manual start required");
        ]];
      [ / restartPolicy = AUTO
       deps:((),r`dependsOn) inter key aliveMap;
       depsOk:$[0=count deps;1b;all aliveMap deps];
       $[not depsOk;
        [if[not oldSt=`WAITING_DEP;
          r[`status]:`WAITING_DEP; r[`lastChange]:now;
          miss:deps where not aliveMap deps;
          evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`waiting_dep;oldSt;`WAITING_DEP;0Ni;.bt.print["waiting on: %0"] enlist ", " sv string miss);
          ]];
        [ / Deps satisfied: check crash-loop threshold and backoff
         $[(count cts) >= r`maxRestartsIn10m;
          [r[`status]:`CRASH_LOOP; r[`lastChange]:now; r[`nextRetryAt]:0np;
           evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`quarantined;oldSt;`CRASH_LOOP;0Ni;.bt.print["%0 crashes in %1s; quarantined"] (count cts;winSec))];
          $[(null r`nextRetryAt) or now >= r`nextRetryAt;
           [cts,:now;
            r[`crashTimes]:cts;
            r[`restarts]+:1j;
            bSec:.ctrl.eng.backoffSec[count cts;sched];
            r[`nextRetryAt]:now + bSec*1000000000j;
            r[`lastStart]:now;
            r[`status]:`STARTING;
            r[`lastChange]:now;
            acts,:enlist `id`kind`action`reason!(tid;r`kind;`start;.bt.print["auto-restart attempt=%0 backoff=%1s"] (count cts;bSec));
            evs,:enlist `time`id`kind`event`oldStatus`newStatus`pid`detail!(now;tid;r`kind;`auto_start;oldSt;`STARTING;0Ni;.bt.print["attempt=%0 nextBackoff=%1s"] (count cts;bSec))];
           / Still in backoff window
           if[not oldSt in `BACKOFF`STARTING;
            r[`status]:`BACKOFF; r[`lastChange]:now;
            ]
           ]
          ]
         ]
        ]
       ]
      ]
     ]
    ];
   outRows[idx]:r;
   i+:1;
   ];
  ];
 `procs`actions`events!(outRows;acts;evs)
 }

d).ctrl.eng.reconcile
 Run one pure reconciliation pass across all supervised targets in topological order, enforcing dependencies, AUTO vs ALERT_ONLY policies, exponential backoff, and crash-loop quarantine
 q) .ctrl.eng.reconcile[procs;.z.P;()!()]
