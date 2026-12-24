
d)lib %btick2%/blib/sched/engine.q
 Pure headless job-scheduler engine for blib/sched: 5-field cron parser, interval & excludeDates evaluation, misfire catch-up, overlap/retry state machine, afterJob chaining, and bus-trigger filtering (zero IPC, zero timers, zero OS calls).
 q) .import.require `sched.engine

.sched.eng.summary:{ `parseCron`cronMatch`prevCronFire`nextCronFire`normJobs`initStates`applySavedState`exportSavedState`evalDue`matchBusAlert`planRetry`findChained }

d).sched.eng.summary
 Return the list of public functions provided by sched.engine
 q) .sched.eng.summary[]

.sched.eng.emptyJobs:{[]
 flip`id`kind`enabled`crons`cronStr`everySec`clock`excludeDates`afterJob`onBus`busFilterCol`busFilterIn`busEventIn`busCooldownSec`overlap`timeoutSec`maxRetries`retryDelaySec`misfire`misfireWindowSec`cmd`workdir`topic`target`fn`payload`desc!(
  `$();`$();0#0b;();();0#0j;`$();();`$();`$();`$();();();0#0j;`$();0#0j;0#0j;0#0j;`$();0#0j;();();`$();`$();`$();();())
 }

.sched.eng.emptyStates:{[]
 flip`id`paused`running`queued`queuedTrigger`queuedCtx`activeRunId`activePid`activeStart`activeTrigger`activeLog`activeRunDir`lastRun`lastFireSlot`lastFinish`lastStatus`lastExitCode`lastDurationSec`runCount`failCount`retryCount`nextRetryAt`lastBusTrigger`nextDue`detail!(
  `$();0#0b;0#0b;0#0b;`$();();`$();0#0Ni;0#0np;`$();();();0#0np;0#0np;0#0np;`$();0#0Ni;0#0f;0#0j;0#0j;0#0j;0#0np;0#0np;0#0np;())
 }

.sched.eng.emptyRuns:{[]
 flip`time`sym`runId`kind`trigger`status`exitCode`durationSec`attempt`logPath`detail!(
  `timestamp$();`$();`$();`$();`$();`$();0#0Ni;0#0f;0#0j;();())
 }

.sched.eng.toStr:{[x]
 if[10h=type x;:x];
 if[-10h=type x;:enlist x];
 if[-11h=type x;:$[null x;"";string x]];
 if[any x~/:(::;`);:""];
 $[0h=type x;$[0=count x;"";.sched.eng.toStr first x];string x]
 }

.sched.eng.toSym:{[x;def]
 if[-11h=type x;:$[null x;def;x]];
 if[10h=type x;:$[0=count trim x;def;`$trim x]];
 def
 }

.sched.eng.toSymList:{[x]
 if[any x~/:(::;`;"";());:0#`];
 if[-11h=type x;:$[null x;0#`;enlist x]];
 if[11h=type x;:x where not null x];
 if[10h=type x;:(`$trim each "," vs x) except `];
 if[0h=type x;:raze {[e] .sched.eng.toSymList e} each x];
 0#`
 }

.sched.eng.toStrList:{[x]
 if[any x~/:(::;`;"";());:()];
 if[10h=type x;:enlist x];
 if[-11h=type x;:$[null x;();enlist string x]];
 if[11h=type x;:string x where not null x];
 if[0h=type x;:(.sched.eng.toStr each x) except enlist""];
 ()
 }

.sched.eng.toLong:{[x;def]
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;"j"$x]];
 if[10h=type x;:def^"J"$trim x];
 def
 }

.sched.eng.toBool:{[x;def]
 if[-1h=type x;:x];
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;0<>x]];
 if[-11h=type x;:$[x in `true`yes`on`1;1b;x in `false`no`off`0;0b;def]];
 if[10h=type x;:def^`true`yes`on`1`false`no`off`0!(1b;1b;1b;1b;0b;0b;0b;0b) `$lower trim x];
 def
 }

.sched.eng.toSec:{[x;def]
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;0j|"j"$x]];
 if[-19h=type x;:$[null x;def;"j"$x]];
 if[-16h=type x;:$[null x;def;"j"$x div 1000000000j]];
 if[10h=type x;
  s:trim x;
  if[0=count s;:def];
  if[":" in s;
   v:"V"$s;
   if[not null v;:"j"$v];
   n:"N"$s;
   if[not null n;:"j"$n div 1000000000j];
   :def
   ];
  :def^"J"$s
  ];
 def
 }

.sched.eng.toDates:{[x]
 if[any x~/:(::;`;"";());:0#0Nd];
 if[-14h=type x;:$[null x;0#0Nd;enlist x]];
 if[14h=type x;:x where not null x];
 strs:.sched.eng.toStrList x;
 ds:{"D"$ssr[trim x;"-";"."]} each strs;
 ds where not null ds
 }

.sched.eng.monthNames:`jan`feb`mar`apr`may`jun`jul`aug`sep`oct`nov`dec!1 2 3 4 5 6 7 8 9 10 11 12i
.sched.eng.dowNames:`sun`mon`tue`wed`thu`fri`sat!0 1 2 3 4 5 6i

.sched.eng.parseAtom:{[tok;lo;hi;nameMap]
 s:lower trim tok;
 if[0=count s;:0Ni];
 if[(count nameMap)>0;
  k:`$s;
  if[k in key nameMap;:nameMap k];
  ];
 v:"I"$s;
 if[null v;:0Ni];
 if[(hi=6i) and v=7i;v:0i];
 if[(v<lo) or v>hi;:0Ni];
 v
 }

.sched.eng.parseField:{[fstr;lo;hi;nameMap]
 s:trim (),fstr;
 if[0=count s;:`ok`vals`any!(0b;0#0i;0b)];
 isAny:s~enlist "*";
 parts:"," vs s;
 vals:0#0i;
 ok:1b;
 idx:0;
 while[ok and idx<count parts;
  p:trim (),parts idx;
  sp:"/" vs p;
  if[2<count sp;ok:0b];
  step:$[2=count sp;"I"$trim (),sp 1;1i];
  if[(null step) or step<=0i;ok:0b];
  base:trim (),sp 0;
  if[ok;
   $[base~enlist "*";
     vals,:"i"$lo + step * til 1i + (hi - lo) div step;
     "-" in base;
     [rg:"-" vs base;
      if[2<>count rg;ok:0b];
      if[ok;
       a:.sched.eng.parseAtom[rg 0;lo;hi;nameMap];
       b:.sched.eng.parseAtom[rg 1;lo;hi;nameMap];
       if[(null a) or (null b) or a>b;ok:0b];
       if[ok;vals,:"i"$a + step * til 1i + (b - a) div step];
       ];
      ];
     [a:.sched.eng.parseAtom[base;lo;hi;nameMap];
      if[null a;ok:0b];
      if[ok;
       vals,:$[2=count sp;"i"$a + step * til 1i + (hi - a) div step;enlist a];
       ];
      ]];
   ];
  idx+:1;
  ];
 if[(not ok) or 0=count vals;:`ok`vals`any!(0b;0#0i;0b)];
 `ok`vals`any!(1b;asc distinct vals;isAny)
 }

.sched.eng.cronMacros:(`$("@hourly";"@daily";"@weekly";"@monthly"))!("0 * * * *";"0 0 * * *";"0 0 * * 0";"0 0 1 * *")

.sched.eng.parseCron:{[expr]
 s:trim .sched.eng.toStr expr;
 if[0=count s;:`ok`raw`error!(0b;"";"empty_cron")];
 mk:`$lower s;
 if[mk in key .sched.eng.cronMacros;s:.sched.eng.cronMacros mk];
 toks:(" " vs s) except enlist"";
 if[5<>count toks;:`ok`raw`error!(0b;s;"expected_5_fields")];
 mi:.sched.eng.parseField[toks 0;0i;59i;(`$())!0#0i];
 hh:.sched.eng.parseField[toks 1;0i;23i;(`$())!0#0i];
 dm:.sched.eng.parseField[toks 2;1i;31i;(`$())!0#0i];
 mo:.sched.eng.parseField[toks 3;1i;12i;.sched.eng.monthNames];
 dw:.sched.eng.parseField[toks 4;0i;6i;.sched.eng.dowNames];
 if[not all (mi`ok;hh`ok;dm`ok;mo`ok;dw`ok);
  :`ok`raw`error!(0b;s;"invalid_cron_field")
  ];
 `ok`raw`min`hour`dom`month`dow`domAny`dowAny!(
  1b;s;mi`vals;hh`vals;dm`vals;mo`vals;dw`vals;dm`any;dw`any)
 }

d).sched.eng.parseCron
 Parse a standard 5-field cron expression (min hour dom month dow) or macro (@hourly/@daily/@weekly/@monthly) into a matcher dict
 q) .sched.eng.parseCron "30 19,23 * * 1-5"

.sched.eng.dowOfDate:{[dt]
 ("i"$("i"$dt) + 6i) mod 7i
 }

.sched.eng.dayMatches:{[spec;dt;exDates]
 if[dt in exDates;:0b];
 mo:"i"$`mm$dt;
 if[not mo in spec`month;:0b];
 dm:"i"$`dd$dt;
 dw:.sched.eng.dowOfDate dt;
 dOk:dm in spec`dom;
 wOk:dw in spec`dow;
 if[(not spec`domAny) and not spec`dowAny;:dOk or wOk];
 dOk and wOk
 }

.sched.eng.cronMatch:{[spec;ts;exDates]
 if[(not 99h=type spec) or (not spec`ok) or null ts;:0b];
 dt:"d"$ts;
 if[not .sched.eng.dayMatches[spec;dt;exDates];:0b];
 hh:"i"$`hh$ts;
 if[not hh in spec`hour;:0b];
 mi:"i"$`uu$ts;
 mi in spec`min
 }

d).sched.eng.cronMatch
 Return 1b if timestamp ts matches the parsed cron spec and is not in excludeDates
 q) .sched.eng.cronMatch[.sched.eng.parseCron "0 * * * *";2026.12.24D13:00:00.000000000;0#0Nd]

.sched.eng.truncMin:{[ts]
 if[null ts;:0np];
 "p"$("j"$ts) - ("j"$ts) mod 60000000000j
 }

.sched.eng.prevCronOne:{[spec;ts;exDates;maxDays]
 if[(not 99h=type spec) or (not spec`ok) or null ts;:0np];
 t:.sched.eng.truncMin ts;
 dt:"d"$t;
 minDt:dt - "i"$1j|maxDays;
 hh:"i"$`hh$t;
 mi:"i"$`uu$t;
 hList:spec`hour;
 mList:spec`min;
 while[dt >= minDt;
  if[.sched.eng.dayMatches[spec;dt;exDates];
   hCand:hList where hList <= hh;
   if[0<count hCand;
    h:last hCand;
    $[h = hh;
      [mCand:mList where mList <= mi;
       if[0<count mCand;
        :dt + "n"$((("j"$h)*3600000000000j) + (("j"$last mCand)*60000000000j))
        ];
       hCand2:hList where hList < hh;
       if[0<count hCand2;
        :dt + "n"$((("j"$last hCand2)*3600000000000j) + (("j"$last mList)*60000000000j))
        ]];
      :dt + "n"$((("j"$h)*3600000000000j) + (("j"$last mList)*60000000000j))];
    ];
   ];
  dt-:1i;
  hh:23i;
  mi:59i;
  ];
 0np
 }

.sched.eng.prevCronFire:{[specs;ts;exDates;maxDays]
 if[(0=count specs) or null ts;:0np];
 cands:{[ts;ex;md;sp] .sched.eng.prevCronOne[sp;ts;ex;md]}[ts;exDates;maxDays;] each specs;
 cands:cands where not null cands;
 $[0=count cands;0np;max cands]
 }

d).sched.eng.prevCronFire
 Find the most recent matching fire timestamp <= ts across a list of parsed cron specs (within maxDays)
 q) .sched.eng.prevCronFire[enlist .sched.eng.parseCron "15 13 * * *";2026.12.24D14:00:00.000000000;0#0Nd;7j]

.sched.eng.nextCronOne:{[spec;ts;exDates;maxDays]
 if[(not 99h=type spec) or (not spec`ok) or null ts;:0np];
 t:(.sched.eng.truncMin ts) + 60000000000j;
 dt:"d"$t;
 maxDt:dt + "i"$1j|maxDays;
 hh:"i"$`hh$t;
 mi:"i"$`uu$t;
 hList:spec`hour;
 mList:spec`min;
 while[dt <= maxDt;
  if[.sched.eng.dayMatches[spec;dt;exDates];
   hCand:hList where hList >= hh;
   if[0<count hCand;
    h:first hCand;
    $[h = hh;
      [mCand:mList where mList >= mi;
       if[0<count mCand;
        :dt + "n"$((("j"$h)*3600000000000j) + (("j"$first mCand)*60000000000j))
        ];
       hCand2:hList where hList > hh;
       if[0<count hCand2;
        :dt + "n"$((("j"$first hCand2)*3600000000000j) + (("j"$first mList)*60000000000j))
        ]];
      :dt + "n"$((("j"$h)*3600000000000j) + (("j"$first mList)*60000000000j))];
    ];
   ];
  dt+:1i;
  hh:0i;
  mi:0i;
  ];
 0np
 }

.sched.eng.nextCronFire:{[specs;ts;exDates;maxDays]
 if[(0=count specs) or null ts;:0np];
 cands:{[ts;ex;md;sp] .sched.eng.nextCronOne[sp;ts;ex;md]}[ts;exDates;maxDays;] each specs;
 cands:cands where not null cands;
 $[0=count cands;0np;min cands]
 }

d).sched.eng.nextCronFire
 Find the next strictly-future matching fire timestamp > ts across a list of parsed cron specs (within maxDays)
 q) .sched.eng.nextCronFire[enlist .sched.eng.parseCron "0 * * * *";2026.12.24D13:10:00.000000000;0#0Nd;7j]

.sched.eng.normJobRow:{[raw;defId]
 if[not 99h=type raw;:()];
 getK:{[d;k;def] $[k in key d;d k;def]};
 id:.sched.eng.toSym[getK[raw;`id;defId];defId];
 if[null id;:()];
 kind:.sched.eng.toSym[getK[raw;`kind;`cmd];`cmd];
 if[not kind in `cmd`bus`ipc`qfn;kind:`cmd];
 enabled:.sched.eng.toBool[getK[raw;`enabled;1b];1b];
 cRaw:$[`crons in key raw;raw`crons;`cron in key raw;raw`cron;()];
 cList:.sched.eng.toStrList cRaw;
 parsed:.sched.eng.parseCron each cList;
 bad:parsed where not {x`ok} each parsed;
 if[0<count bad;
  {.bt.stdOut0[`warn;`sched] .bt.print["job '%0': ignoring invalid cron '%1' (%2)"] (x;y`raw;y`error)}[id;] each bad;
  ];
 good:parsed where {x`ok} each parsed;
 cStr:"; " sv {x`raw} each good;
 evSec:.sched.eng.toSec[$[`every in key raw;raw`every;`everySec in key raw;raw`everySec;0j];0j];
 clk:.sched.eng.toSym[getK[raw;`clock;`local];`local];
 if[not clk in `local`utc;clk:`local];
 exDates:.sched.eng.toDates getK[raw;`excludeDates;()];
 afterJob:.sched.eng.toSym[getK[raw;`afterJob;`];`];
 onBus:.sched.eng.toSym[getK[raw;`onBus;`];`];
 bfCol:.sched.eng.toSym[getK[raw;`busFilterCol;`];`];
 bfIn:.sched.eng.toSymList getK[raw;`busFilterIn;0#`];
 beIn:.sched.eng.toSymList getK[raw;`busEventIn;0#`];
 bCool:0j|.sched.eng.toLong[getK[raw;`busCooldownSec;300j];300j];
 ov:.sched.eng.toSym[getK[raw;`overlap;`skip];`skip];
 if[not ov in `skip`queue;ov:`skip];
 tOut:0j|.sched.eng.toLong[getK[raw;`timeoutSec;$[kind=`cmd;300j;0j]];300j];
 maxR:0j|.sched.eng.toLong[getK[raw;`maxRetries;0j];0j];
 rDel:5j|.sched.eng.toLong[getK[raw;`retryDelaySec;60j];60j];
 mf:.sched.eng.toSym[getK[raw;`misfire;`skip];`skip];
 if[not mf in `skip`catchUp;mf:`skip];
 mfWin:60j|.sched.eng.toLong[getK[raw;`misfireWindowSec;3600j];3600j];
 enlist `id`kind`enabled`crons`cronStr`everySec`clock`excludeDates`afterJob`onBus`busFilterCol`busFilterIn`busEventIn`busCooldownSec`overlap`timeoutSec`maxRetries`retryDelaySec`misfire`misfireWindowSec`cmd`workdir`topic`target`fn`payload`desc!(
  id;kind;enabled;good;cStr;evSec;clk;exDates;afterJob;onBus;bfCol;bfIn;beIn;bCool;ov;tOut;maxR;rDel;mf;mfWin;
  .sched.eng.toStr getK[raw;`cmd;""];
  .sched.eng.toStr getK[raw;`workdir;""];
  .sched.eng.toSym[getK[raw;`topic;`];`];
  .sched.eng.toSym[getK[raw;`target;`];`];
  .sched.eng.toSym[getK[raw;`fn;`];`];
  .sched.eng.toStr getK[raw;`payload;""];
  .sched.eng.toStr getK[raw;`desc;""])
 }

.sched.eng.normJobs:{[raw]
 if[any raw~/:(::;`;();()!());:.sched.eng.emptyJobs[]];
 rows:$[98h=type raw;
  raze {[r] .sched.eng.normJobRow[r;`]} each raw;
  99h=type raw;
  [$[`jobs in key raw;:.sched.eng.normJobs raw`jobs;
    `id in key raw;.sched.eng.normJobRow[raw;`];
    raze {[d;k] .sched.eng.normJobRow[d k;k]}[raw;] each (key raw) except `]];
  0h=type raw;
  raze {[r] .sched.eng.normJobRow[r;`]} each raw;
  ()];
 if[0=count rows;:.sched.eng.emptyJobs[]];
 rows
 }

d).sched.eng.normJobs
 Normalize raw job definitions from JSON (dict with jobs list, dict map, table, or list of dicts) into the canonical jobs table
 q) .sched.eng.normJobs enlist `id`kind`cron`cmd!(`j1;`cmd;"0 * * * *";"echo ok")

.sched.eng.initStates:{[jobs;nowLocal;nowUtc]
 if[0=count jobs;:.sched.eng.emptyStates[]];
 raze {[nl;nu;j]
  nowClk:$[j[`clock]=`utc;nu;nl];
  nd:$[0<count j`crons;
   .sched.eng.nextCronFire[j`crons;nowClk;j`excludeDates;31j];
   0<j`everySec;
   nowClk + (j`everySec)*1000000000j;
   0np];
  enlist `id`paused`running`queued`queuedTrigger`queuedCtx`activeRunId`activePid`activeStart`activeTrigger`activeLog`activeRunDir`lastRun`lastFireSlot`lastFinish`lastStatus`lastExitCode`lastDurationSec`runCount`failCount`retryCount`nextRetryAt`lastBusTrigger`nextDue`detail!(
   j`id;not j`enabled;0b;0b;`;"";`;0Ni;0np;`;"";"";0np;0np;0np;`NEVER;0Ni;0f;0j;0j;0j;0np;0np;nd;"")
  }[nowLocal;nowUtc;] each jobs
 }

d).sched.eng.initStates
 Initialize live scheduler state rows for each normalized job
 q) .sched.eng.initStates[jobs;.z.P;.z.p]

.sched.eng.exportSavedState:{[states]
 select id,paused,lastRun,lastFireSlot,lastFinish,lastStatus,lastExitCode,lastDurationSec,runCount,failCount from states
 }

d).sched.eng.exportSavedState
 Extract the persistent subset of scheduler state rows suitable for saving to state.dat
 q) .sched.eng.exportSavedState states

.sched.eng.applySavedState:{[states;saved]
 if[(0=count states) or (not 98h=type saved) or 0=count saved;:states];
 sMap:(saved`id)!{x} each saved;
 raze {[sMap;st]
  id:st`id;
  if[not id in key sMap;:enlist st];
  sv0:sMap id;
  if[`paused in key sv0;st[`paused]:sv0`paused];
  if[`lastRun in key sv0;st[`lastRun]:sv0`lastRun];
  if[`lastFireSlot in key sv0;st[`lastFireSlot]:sv0`lastFireSlot];
  if[`lastFinish in key sv0;st[`lastFinish]:sv0`lastFinish];
  if[`lastStatus in key sv0;st[`lastStatus]:sv0`lastStatus];
  if[`lastExitCode in key sv0;st[`lastExitCode]:sv0`lastExitCode];
  if[`lastDurationSec in key sv0;st[`lastDurationSec]:sv0`lastDurationSec];
  if[`runCount in key sv0;st[`runCount]:sv0`runCount];
  if[`failCount in key sv0;st[`failCount]:sv0`failCount];
  enlist st
  }[sMap;] each states
 }

d).sched.eng.applySavedState
 Overlay persisted job state (paused, lastRun, lastFireSlot, lastStatus, failCount) onto fresh state rows on boot
 q) .sched.eng.applySavedState[states;saved]

.sched.eng.evalDue:{[jobs;states;nowLocal;nowUtc;bootTimeLocal]
 if[0=count jobs;:`states`due!(states;flip`id`trigger`fireSlot`ctx!(`$();`$();0#0np;()))];
 sMap:(states`id)!{x} each states;
 ctx:`nl`nu`bt!(nowLocal;nowUtc;bootTimeLocal);
 res:{[sMap;ctx;j]
  id:j`id;
  st:sMap id;
  nowClk:$[j[`clock]=`utc;ctx`nu;ctx`nl];
  / Compute nextDue for visibility
  st[`nextDue]:$[0<count j`crons;
   .sched.eng.nextCronFire[j`crons;nowClk;j`excludeDates;31j];
   0<j`everySec;
   $[null st`lastFireSlot;nowClk + (j`everySec)*1000000000j;(st`lastFireSlot) + (j`everySec)*1000000000j];
   0np];
  if[(not j`enabled) or st`paused;:`st`due!(st;())];
  / 1. Pending retry due?
  if[(not null st`nextRetryAt) and (ctx[`nl] >= st`nextRetryAt) and not st`running;
   st[`nextRetryAt]:0np;
   :`st`due!(st;enlist `id`trigger`fireSlot`ctx!(id;`retry;st`lastFireSlot;"retry attempt"))
   ];
  / 2. Queued run ready once active run finished?
  if[(st`queued) and not st`running;
   qt:st`queuedTrigger; qc:st`queuedCtx;
   st[`queued]:0b; st[`queuedTrigger]:`; st[`queuedCtx]:"";
   :`st`due!(st;enlist `id`trigger`fireSlot`ctx!(id;qt;nowClk;qc))
   ];
  / 3. Cron schedule check
  if[0<count j`crons;
   nowMin:.sched.eng.truncMin nowClk;
   prevF:.sched.eng.prevCronFire[j`crons;nowMin;j`excludeDates;7j];
   if[not null prevF;
    alreadyRan:(not null st`lastFireSlot) and prevF <= st`lastFireSlot;
    if[not alreadyRan;
     ageSec:"j"$(nowMin - prevF) div 1000000000j;
     / Exact current minute match (ageSec=0): always due!
     if[ageSec = 0j;
      :`st`due!(st;enlist `id`trigger`fireSlot`ctx!(id;`cron;prevF;"scheduled cron"))
      ];
     / Missed slot (ageSec > 0): check misfire policy
     if[(j[`misfire]=`catchUp) and (ageSec <= j`misfireWindowSec);
      :`st`due!(st;enlist `id`trigger`fireSlot`ctx!(id;`misfire;prevF;.bt.print["misfire catchUp (late %0s)"] enlist ageSec))
      ];
     / Misfire skip: advance lastFireSlot so we do not re-evaluate this missed slot
     st[`lastFireSlot]:prevF;
     ];
    ];
   ];
  / 4. Interval schedule check
  if[0<j`everySec;
   ivNs:(j`everySec)*1000000000j;
   ref:$[not null st`lastFireSlot;st`lastFireSlot;
         j[`clock]=`utc;ctx[`nu] - (ctx[`nl] - ctx`bt);ctx`bt];
   if[(nowClk - ref) >= ivNs;
    :`st`due!(st;enlist `id`trigger`fireSlot`ctx!(id;`interval;nowClk;"scheduled interval"))
    ];
   ];
  `st`due!(st;())
  }[sMap;ctx;] each jobs;
 newSt:raze {enlist x`st} each res;
 dueRows:raze {x`due} each res;
 if[0=count dueRows;dueRows:flip`id`trigger`fireSlot`ctx!(`$();`$();0#0np;())];
 `states`due!(newSt;dueRows)
 }

d).sched.eng.evalDue
 Evaluate all jobs against current local/UTC timestamps to determine due cron, interval, misfire catchUp, retry, and queued triggers
 q) .sched.eng.evalDue[jobs;states;.z.P;.z.p;bootTs]

.sched.eng.planRetry:{[job;st;status;nowLocal]
 if[status=`OK;
  st[`failCount]:0j;
  st[`retryCount]:0j;
  st[`nextRetryAt]:0np;
  :st
  ];
 if[status in `FAILED`TIMEOUT;
  st[`failCount]+:1j;
  if[st[`retryCount] < job`maxRetries;
   st[`retryCount]+:1j;
   st[`nextRetryAt]:nowLocal + (job`retryDelaySec)*1000000000j;
   ];
  :st
  ];
 st
 }

d).sched.eng.planRetry
 Update consecutive failCount, retryCount, and nextRetryAt on job completion
 q) .sched.eng.planRetry[job;st;`FAILED;.z.P]

.sched.eng.findChained:{[jobs;states;completedId;status]
 if[not status=`OK;:0#`];
 sMap:(states`id)!states`paused;
 exec id from jobs where enabled, afterJob=completedId, not sMap id
 }

d).sched.eng.findChained
 Return enabled, unpaused downstream job IDs whose afterJob matches completedId when status=`OK
 q) .sched.eng.findChained[jobs;states;`hkex_etl;`OK]

.sched.eng.matchBusAlert:{[job;st;payload;nowLocal]
 if[(not job`enabled) or st`paused;:enlist[`matched]!enlist 0b];
 if[(not null st`lastBusTrigger) and (job[`busCooldownSec]>0j);
  elSec:"j"$(nowLocal - st`lastBusTrigger) div 1000000000j;
  if[elSec < job`busCooldownSec;:enlist[`matched]!enlist 0b];
  ];
 rows:$[98h=type payload;payload;
        99h=type payload;enlist payload;
        0h=type payload;raze {[x] $[98h=type x;x;99h=type x;enlist x;()]} each payload;
        ()];
 if[(not 98h=type rows) or 0=count rows;:enlist[`matched]!enlist 0b];
 fRows:rows;
 if[(0<count job`busEventIn) and `event in cols fRows;
  fRows:select from fRows where event in job`busEventIn;
  ];
 if[(not null job`busFilterCol) and (0<count job`busFilterIn) and (job`busFilterCol) in cols fRows;
  fRows:fRows where (fRows job`busFilterCol) in job`busFilterIn;
  ];
 if[0=count fRows;:enlist[`matched]!enlist 0b];
 r0:first fRows;
 rid:$[`id in key r0;.sched.eng.toStr r0`id;"bus"];
 rsev:$[`severity in key r0;.sched.eng.toStr r0`severity;""];
 rdet:$[`detail in key r0;.sched.eng.toStr r0`detail;""];
 ctx:.bt.print["bus:%0 id=%1 sev=%2 %3"] (job`onBus;rid;rsev;rdet);
 `matched`ctx`count!(1b;ctx;count fRows)
 }

d).sched.eng.matchBusAlert
 Evaluate whether an incoming bus topic payload matches a job's busFilterCol/busFilterIn/busEventIn and cooldown constraints
 q) .sched.eng.matchBusAlert[job;st;alertTbl;.z.P]
