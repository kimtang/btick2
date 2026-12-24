
d)lib %btick2%/blib/watch/watch.q
 Declarative KPI Watchdog & 3-Tier Alert/Auto-Heal behaviour plugin (blib/watch): composable inside admin.ctrl, admin.hk, or standalone admin.watch; evaluates rules against local state + admin.rdb via .hopen with persistSec, cooldownSec, maxPerHour cap, hard tier1/tier2/tier3 safety boundary, .watch.alert bus publishing, opt-in admin:tick persistence, and pluggable Tier-1 heal & Tier-2/3 external/agy dispatchers.
 q) .import.require `watch

.import.require`watch.engine`hopen;

.watch.rulesTbl:.watch.eng.emptyRules[]
.watch.statesTbl:.watch.eng.emptyStates[]
.watch.alertsTbl:.watch.eng.emptyAlerts[]
.watch.maxAlerts:5000j
.watch.alertTimes:0#0np
.watch.maxPerHour:10j
.watch.pollInterval:00:00:10
.watch.pollCnt:0j
.watch.lastPoll:0np
.watch.rulesFile:""
.watch.packetDir:""
.watch.publishTick:0b
.watch.publishBus:1b
.watch.alertTable:`watch_alert
.watch.con:`tick`rdb!2#0Ni
.watch.uids:`tick`rdb!``
.watch.pendingAlerts:.watch.eng.emptyAlerts[]
.watch.checks:(`$())!()
.watch.handlers:(`$())!()

.watch.summary:{[]
 now:.z.P;
 recHr:count .watch.alertTimes where .watch.alertTimes >= now - 3600000000000j;
 `rules`firing`pending`silenced`totalAlerts`alertsLastHour`maxPerHour`pollCnt`lastPoll!(
  count .watch.rulesTbl;
  count select from .watch.statesTbl where status=`FIRING;
  count select from .watch.statesTbl where status=`PENDING;
  count select from .watch.statesTbl where status=`SILENCED;
  count .watch.alertsTbl;
  recHr;
  .watch.maxPerHour;
  .watch.pollCnt;
  .watch.lastPoll
  )
 }

d).watch.summary
 Return compact summary counts of watch rules, firing/pending/silenced counts, and hourly alert budget
 q) .watch.summary[]

.watch.status:{[] .watch.summary[] }

d).watch.status
 Alias for .watch.summary[] returning current watcher status dict
 q) .watch.status[]

.watch.rules:{[]
 r:select id,kind,tier,severity,enabled,table,col,op,limit,persistSec,cooldownSec,clock,action from .watch.rulesTbl;
 s:1!select id,status,lastValue,fireCount,acked,silenceUntil,detail from .watch.statesTbl;
 r lj s
 }

d).watch.rules
 Return all watch rules joined with live evaluation status, lastValue, fireCount, ack, and silence flags
 q) .watch.rules[]

.watch.getAlerts:{[n]
 a:.watch.alertsTbl;
 if[(null n) or (n<=0) or n>=count a;:a];
 (neg "j"$n)#a
 }

d).watch.getAlerts
 Return the latest n watch alerts (or all if n is null or <= 0)
 q) .watch.getAlerts 20

.watch.registerCheck:{[name;fn]
 nm:.watch.eng.toSym[name;`];
 if[null nm;:`ok`error!(0b;"invalid_name")];
 .watch.checks[nm]:fn;
 `ok`name!(1b;nm)
 }

d).watch.registerCheck
 Register a custom q metric check function (fn[rule;now] -> `breached`value`detail!(b;f;str)) for rules with kind=`custom
 q) .watch.registerCheck[`myCheck;{[r;now] `breached`value`detail!(0b;0f;"ok")}]

.watch.registerHandler:{[name;fn]
 nm:.watch.eng.toSym[name;`];
 if[null nm;:`ok`error!(0b;"invalid_name")];
 .watch.handlers[nm]:fn;
 `ok`name!(1b;nm)
 }

d).watch.registerHandler
 Register a custom Tier-1 heal action or Tier-2/3 alert handler function (fn[disp;pkt])
 q) .watch.registerHandler[`myNotifier;{[d;pkt] 0N!pkt}]

.watch.ack:{[id]
 rid:.watch.eng.toSym[id;`];
 idx:first where .watch.statesTbl[`id]=rid;
 if[null idx;:`ok`error!(0b;"unknown_rule")];
 .watch.statesTbl[idx;`acked]:1b;
 `ok`id`acked!(1b;rid;1b)
 }

d).watch.ack
 Acknowledge a firing rule to suppress repeat alert dispatches until it recovers
 q) .watch.ack `berror_spike

.watch.silence:{[id;minutes]
 rid:.watch.eng.toSym[id;`];
 idx:first where .watch.statesTbl[`id]=rid;
 if[null idx;:`ok`error!(0b;"unknown_rule")];
 m:.watch.eng.toLong[minutes;0j];
 until:$[m<=0;0np;.z.P + m*60000000000j];
 .watch.statesTbl[idx;`silenceUntil]:until;
 if[m<=0;.watch.statesTbl[idx;`status]:`OK];
 `ok`id`silenceUntil!(1b;rid;until)
 }

d).watch.silence
 Silence rule id for minutes (pass 0 to unsilence immediately)
 q) .watch.silence[`berror_spike;30]

.watch.execDetached:{[cmd]
 if[0=count cmd;:0b];
 if["w"~.self.os;
  psCmd:.bt.print["powershell -NoProfile -Command \"Start-Process -FilePath 'cmd.exe' -ArgumentList '/c %0' -WindowStyle Hidden\""] enlist ssr[cmd;"'";"''"];
  :@[{system x; 1b};psCmd;{0b}]
  ];
 @[{system x; 1b};.bt.print["nohup sh -c '%0' >/dev/null 2>&1 </dev/null &"] enlist ssr[cmd;"'";"'\\''"];{0b}]
 }

.watch.evalMetric:{[rl;now]
 k:rl`kind;
 / Custom check
 if[k=`custom;
  cf:rl`checkFn;
  if[not cf in key .watch.checks;:`breached`value`detail!(0b;0n;.bt.print["missing custom checkFn: %0"] enlist cf)];
  res:@[.watch.checks[cf][rl;];now;{[e] `breached`value`detail!(0b;0n;.bt.print["custom check error: %0"] enlist e)}];
  :$[99h=type res;res;`breached`value`detail!(0b;0n;"invalid_check_result")]
  ];
 / Local co-loaded ctrl_procs check
 if[k=`procState;
  stTarget:$[null rl`sym;`CRASH_LOOP;rl`sym];
  cnt:$[`procs in key `.ctrl;
   count select from .ctrl.procs where status=stTarget;
   0j];
  val:"f"$cnt;
  br:.watch.eng.cmpOp[val;rl`op;rl`limit];
  :`breached`value`detail!(br;val;.bt.print["%0 proc(s) in state %1 (op=%2 limit=%3)"] (cnt;stTarget;rl`op;rl`limit))
  ];
 / Local co-loaded hk diskTbl or remote disk_usage check
 if[k=`diskFree;
  dTbl:$[(rl[`source]=`local) and `diskTbl in key `.hk;
   .hk.diskTbl;
   not null .watch.con`rdb;
   @[.watch.con`rdb;({[t] $[t in tables[];get t;()]};$[`diskTable in key `.hk;.hk.diskTable;`disk_usage]);{()}];
   ()];
  if[(not 98h=type dTbl) or 0=count dTbl;:`breached`value`detail!(0b;0n;"no disk_usage data")];
  cName:$[null rl`col;`freeVolPct;rl`col];
  if[not cName in cols dTbl;:`breached`value`detail!(0b;0n;.bt.print["missing col %0"] enlist cName)];
  sub:$[null rl`sym;dTbl;select from dTbl where env=rl`sym];
  if[0=count sub;:`breached`value`detail!(0b;0n;"no matching env")];
  val:"f"$min sub cName;
  br:.watch.eng.cmpOp[val;rl`op;rl`limit];
  :`breached`value`detail!(br;val;.bt.print["min %0=%1 (op=%2 limit=%3)"] (cName;val;rl`op;rl`limit))
  ];
 / Table-backed checks (staleTable, threshold, rowCount) on local or admin.rdb
 tbl:rl`table;
 if[null tbl;:`breached`value`detail!(0b;0n;"no table configured")];
 if[k=`staleTable;
  qFn:{[t;s] if[not t in tables[];:0np]; tb:get t; $[null s;exec max time from tb;exec max time from tb where sym=s]};
  ts:$[rl[`source]=`local;@[qFn[tbl;];rl`sym;{0np}];
       null .watch.con`rdb;0np;
       @[.watch.con`rdb;(qFn;tbl;rl`sym);{0np}]];
  if[null ts;:`breached`value`detail!(1b;999999f;.bt.print["no rows in %0 (sym=%1)"] (tbl;rl`sym))];
  nowRef:$[rl[`clock]=`utc;.z.p;now];
  age:"f"$0j|("j"$(nowRef - ts) div 1000000000j);
  br:.watch.eng.cmpOp[age;rl`op;rl`limit];
  :`breached`value`detail!(br;age;.bt.print["%0 age=%1s (limit=%2s)"] (tbl;age;rl`limit))
  ];
 if[k=`threshold;
  cName:rl`col;
  if[null cName;:`breached`value`detail!(0b;0n;"no col configured")];
  qFn:{[t;c;s;op]
   if[not t in tables[];:0n];
   tb:get t;
   if[not c in cols tb;:0n];
   if[(not null s) and `sym in cols tb;tb:select from tb where sym=s];
   if[0=count tb;:0n];
   vs0:"f"$tb c;
   $[op in `lt`le;min vs0;max vs0]
   };
  val:$[rl[`source]=`local;.[qFn;(tbl;cName;rl`sym;rl`op);{0n}];
        null .watch.con`rdb;0n;
        @[.watch.con`rdb;(qFn;tbl;cName;rl`sym;rl`op);{0n}]];
  br:.watch.eng.cmpOp[val;rl`op;rl`limit];
  :`breached`value`detail!(br;val;.bt.print["%0.%1=%2 (op=%3 limit=%4)"] (tbl;cName;val;rl`op;rl`limit))
  ];
 if[k=`rowCount;
  nowRef:$[rl[`clock]=`utc;.z.p;now];
  cutoff:nowRef - (rl`windowSec)*1000000000j;
  qFn:{[t;s;cutoff;wc;wi;exS]
   if[not t in tables[];:0j];
   tb:get t;
   if[`time in cols tb;tb:select from tb where time>=cutoff];
   if[(not null s) and `sym in cols tb;tb:select from tb where sym=s];
   if[(0<count exS) and `sym in cols tb;tb:select from tb where not sym in exS];
   if[(not null wc) and (0<count wi) and wc in cols tb;tb:tb where (tb wc) in wi];
   count tb
   };
  cnt:$[rl[`source]=`local;.[qFn;(tbl;rl`sym;cutoff;rl`whereCol;rl`whereIn;rl`excludeSym);{0j}];
        null .watch.con`rdb;0j;
        @[.watch.con`rdb;(qFn;tbl;rl`sym;cutoff;rl`whereCol;rl`whereIn;rl`excludeSym);{0j}]];
  val:"f"$cnt;
  br:.watch.eng.cmpOp[val;rl`op;rl`limit];
  :`breached`value`detail!(br;val;.bt.print["%0 count=%1 in %2s (op=%3 limit=%4)"] (tbl;cnt;rl`windowSec;rl`op;rl`limit))
  ];
 `breached`value`detail!(0b;0n;"unsupported_kind")
 }

.watch.runDispatch:{[d;rl]
 pkt:.watch.eng.buildPacket[d;rl;enlist[`host]!enlist string .z.h];
 / Tier-1 auto-heal ONLY (hard-guarded in engine AND here)
 if[(d`runHeal) and d[`tier]=`tier1;
  act:d`action;
  tgt:d`actionTarget;
  $[act=`ctrl_restart;
    if[`restart in key `.ctrl;@[.ctrl.restart;tgt;{[a;e] .bt.stdOut0[`warn;`watch] .bt.print["tier1 %0 failed: %1"] (a;e)}[act]]];
    act=`hk_run;
    if[`run in key `.hk;@[.hk.run;()!();{[a;e] .bt.stdOut0[`warn;`watch] .bt.print["tier1 %0 failed: %1"] (a;e)}[act]]];
    act in key .watch.handlers;
    @[.watch.handlers[act][d;];pkt;{[a;e] .bt.stdOut0[`warn;`watch] .bt.print["tier1 handler %0 failed: %1"] (a;e)}[act]];
    .bt.stdOut0[`warn;`watch] .bt.print["tier1 action '%0' not available in this process"] enlist act];
  ];
 / Pluggable alert/triage handler (all tiers)
 if[d`runHandler;
  hn:d`handler;
  if[(not null hn) and hn in key .watch.handlers;
   @[.watch.handlers[hn][d;];pkt;{[hn;e] .bt.stdOut0[`warn;`watch] .bt.print["handler %0 failed: %1"] (hn;e)}[hn]];
   ];
  if[0<count d`handlerCmd;
   pf:.watch.eng.writePacket[.watch.packetDir;pkt];
   cmd:.bt.print[d`handlerCmd] `id`tier`severity`packetFile`detail!(d`id;d`tier;d`severity;pf;d`detail);
   .watch.execDetached cmd;
   ];
  ];
 }

.watch.appendAlerts:{[al]
 if[(not 98h=type al) or 0=count al;:()];
 .watch.alertsTbl,:al;
 if[(count .watch.alertsTbl) > .watch.maxAlerts;
  .watch.alertsTbl:(neg .watch.maxAlerts)#.watch.alertsTbl;
  ];
 .watch.pendingAlerts,:al;
 if[.watch.publishTick and not null .watch.con`tick;
  @[.watch.con`tick;(`upd;.watch.alertTable;al);{[e] .bt.stdOut0[`warn;`watch] .bt.print["admin tick watch_alert publish failed: %0"] enlist e}];
  ];
 }

.watch.evalNow:{[]
 now:.z.P;
 rls:.watch.rulesTbl;
 mVals:{[now;r] .watch.evalMetric[r;now]}[now;] each rls;
 mDict:$[0=count rls;(`$())!();(rls`id)!mVals];
 res:.watch.eng.evalRules[rls;.watch.statesTbl;mDict;now;`maxPerHour`alertTimes!(.watch.maxPerHour;.watch.alertTimes)];
 .watch.statesTbl:res`states;
 .watch.alertTimes:res`alertTimes;
 .watch.pollCnt+:1j;
 .watch.lastPoll:now;
 if[0<count res`alerts;.watch.appendAlerts res`alerts];
 if[0<count res`dispatches;
  rMap:(rls`id)!{x} each rls;
  {[rMap;d] .watch.runDispatch[d;rMap d`id]}[rMap;] each res`dispatches;
  ];
 res`alerts
 }

d).watch.evalNow
 Run one immediate synchronous watch evaluation pass across all rules, returning any newly emitted alerts
 q) .watch.evalNow[]

.watch.loadRulesConfig:{[cfgPath;inlineRules]
 rawFile:$[0<count cfgPath;
  [p:hsym `$.self.normPath cfgPath;
   $[p~key p;
    @[{.json.k .j.k "c"$read1 x};p;{[p;e] .bt.stdOut0[`error;`watch] .bt.print["failed to parse rulesFile %0: %1"] (p;e); ()!()}[cfgPath]];
    [.bt.stdOut0[`warn;`watch] .bt.print["rulesFile not found: %0"] enlist cfgPath; ()!()]]];
  ()!()];
 t1:.watch.eng.normRules rawFile;
 t2:.watch.eng.normRules inlineRules;
 $[0=count t1;t2;0=count t2;t1;(select from t1 where not id in t2`id),t2]
 }

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.hopen.init;`.watch.init]{[process;proc0;schema]
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.watch.loop~/:{[a] @[{x 0};a;`]} each arg;
 wArg:@[{x[`arg;`watch]};proc0;()!()];
 if[not 99h=type wArg;wArg:()!()];
 getW:{[d;k;def] $[k in key d;d k;def]};
 pi:getW[wArg;`pollInterval;00:00:10];
 pi:$[10h=type pi;"V"$pi;-19h=type pi;pi;-16h=type pi;"v"$pi;00:00:10];
 .watch.pollInterval:$[null pi;00:00:00;pi];
 .watch.maxPerHour:1j|.watch.eng.toLong[getW[wArg;`maxPerHour;10j];10j];
 .watch.alertTable:.watch.eng.toSym[getW[wArg;`alertTable;`watch_alert];`watch_alert];
 .watch.publishBus:.watch.eng.toBool[getW[wArg;`publishBus;1b];1b];
 hasSch:(98h=type schema) and .watch.alertTable in schema`tname;
 .watch.publishTick:.watch.eng.toBool[getW[wArg;`publishTick;hasSch];hasSch];
 rfRaw:.watch.eng.toStr getW[wArg;`rulesFile;""];
 .watch.rulesFile:$[0<count rfRaw;.self.normPath .bt.print[rfRaw] proc0,.self.arg;""];
 pdRaw:.watch.eng.toStr getW[wArg;`packetDir;""];
 .watch.packetDir:.self.normPath $[0<count pdRaw;.bt.print[pdRaw] proc0,.self.arg;.bt.print["%dataDir%/%env%/watch/packets"] proc0];
 if[(0<count .watch.packetDir) and ":"=first .watch.packetDir;.watch.packetDir:1_.watch.packetDir];
 .watch.rulesTbl:.watch.loadRulesConfig[.watch.rulesFile;getW[wArg;`rules;()]];
 .watch.statesTbl:.watch.eng.initStates .watch.rulesTbl;
 .watch.alertsTbl:.watch.eng.emptyAlerts[];
 .watch.pendingAlerts:.watch.eng.emptyAlerts[];
 .watch.alertTimes:0#0np;
 .watch.pollCnt:0j;
 .watch.lastPoll:0np;
 .watch.con:`tick`rdb!2#0Ni;
 .watch.uids:`tick`rdb!``;
 admTick:select from process where env=proc0`env, proc=`tick;
 if[0=count admTick;admTick:select from process where env=`admin, proc=`tick];
 if[0<count admTick;
  r:first admTick;
  .watch.uids[`tick]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 admRdb:select from process where env=proc0`env, proc=`rdb;
 if[0=count admRdb;admRdb:select from process where env=`admin, proc=`rdb];
 if[0<count admRdb;
  r:first admRdb;
  .watch.uids[`rdb]:r`uid;
  .hopen.add `uid`host`port!(r`uid;r`host;r`port);
  ];
 .bt.stdOut0[`info;`watch] .bt.print["watch initialized: %0 rule(s), maxPerHour=%1"] (count .watch.rulesTbl;.watch.maxPerHour);
 .watch.summary[]
 }

.bt.addIff[`.watch.onTickUp]{[result] (not null .watch.uids`tick) and (.watch.uids`tick) in result`uid }
.bt.add[`.hopen.success;`.watch.onTickUp]{[result]
 .watch.con[`tick]:(first select from result where uid=.watch.uids`tick)`hdl;
 }

.bt.addIff[`.watch.onRdbUp]{[result] (not null .watch.uids`rdb) and (.watch.uids`rdb) in result`uid }
.bt.add[`.hopen.success;`.watch.onRdbUp]{[result]
 .watch.con[`rdb]:(first select from result where uid=.watch.uids`rdb)`hdl;
 }

.bt.addIff[`.watch.onPc]{[zw] zw in value .watch.con }
.bt.add[`.hopen.pc;`.watch.onPc]{[zw]
 roles:where .watch.con=zw;
 .watch.con[roles]:0Ni;
 }

.bt.addDelay[`.watch.loop]{`tipe`time!(`in;.watch.pollInterval)}
.bt.addIff[`.watch.loop]{ (not null .watch.pollInterval) and .watch.pollInterval > 00:00:00 }
.bt.add[`.watch.init`.watch.loop;`.watch.loop]{
 .watch.evalNow[];
 }
.bt.addCatch[`.watch.loop]{[error]
 .bt.stdOut0[`error;`watch] .bt.print["watch.loop error: %0"] enlist error;
 }

.bt.addIff[`.watch.emit]{ .watch.publishBus and 0<count .watch.pendingAlerts }
.bt.add[`.watch.loop;`.watch.emit]{
 al:.watch.pendingAlerts;
 .watch.pendingAlerts:.watch.eng.emptyAlerts[];
 `topic`payload!(`.watch.alert;al)
 }
.bt.addOnlyBehaviour[`.watch.emit]`.bus.sendTweet;
