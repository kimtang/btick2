
d)lib %btick2%/blib/watch/engine.q
 Pure headless declarative KPI-watcher & 3-tier alerting engine for blib/watch: rule normalization, sustained-breach persistSec, per-rule cooldownSec, global hourly cap, hard tier1/tier2/tier3 auto-heal boundary, and JSON incident packet builder (zero IPC, zero timers).
 q) .import.require `watch.engine

.watch.eng.summary:{ `normRules`initStates`cmpOp`evalRules`buildPacket`writePacket }

d).watch.eng.summary
 Return the list of public functions provided by watch.engine
 q) .watch.eng.summary[]

.watch.eng.emptyRules:{[]
 flip`id`kind`tier`severity`source`table`col`sym`whereCol`whereIn`excludeSym`op`limit`windowSec`persistSec`cooldownSec`enabled`action`actionTarget`handler`handlerCmd`checkFn`clock`desc!(
  `$();`$();`$();`$();`$();`$();`$();`$();`$();();();`$();0#0f;0#0j;0#0j;0#0j;0#0b;`$();`$();`$();();`$();`$();())
 }

.watch.eng.emptyStates:{[]
 flip`id`status`breachSince`lastAlert`lastValue`silenceUntil`acked`fireCount`detail!(
  `$();`$();0#0np;0#0np;0#0f;0#0np;0#0b;0#0j;())
 }

.watch.eng.emptyAlerts:{[]
 flip`time`id`tier`severity`event`value`limit`heldSec`action`actionAllowed`detail!(
  `timestamp$();`$();`$();`$();`$();0#0f;0#0f;0#0j;`$();0#0b;())
 }

.watch.eng.emptyDispatches:{[]
 flip`id`tier`severity`runHeal`action`actionTarget`runHandler`handler`handlerCmd`value`limit`heldSec`detail!(
  `$();`$();`$();0#0b;`$();`$();0#0b;`$();();0#0f;0#0f;0#0j;())
 }

.watch.eng.toStr:{[x]
 if[10h=type x;:x];
 if[-10h=type x;:enlist x];
 if[-11h=type x;:$[null x;"";string x]];
 if[any x~/:(::;`);:""];
 $[0h=type x;$[0=count x;"";.watch.eng.toStr first x];string x]
 }

.watch.eng.toSym:{[x;def]
 if[-11h=type x;:$[null x;def;x]];
 if[10h=type x;:$[0=count trim x;def;`$trim x]];
 def
 }

.watch.eng.toSymList:{[x]
 if[any x~/:(::;`;"";());:0#`];
 if[-11h=type x;:$[null x;0#`;enlist x]];
 if[11h=type x;:x where not null x];
 if[10h=type x;:(`$trim each "," vs x) except `];
 if[0h=type x;:raze {[e] .watch.eng.toSymList e} each x];
 0#`
 }

.watch.eng.toLong:{[x;def]
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;"j"$x]];
 if[10h=type x;:def^"J"$trim x];
 def
 }

.watch.eng.toFloat:{[x;def]
 if[(type x) in -9 -8 -7 -6 -5h;:$[null x;def;"f"$x]];
 if[10h=type x;:def^"F"$trim x];
 def
 }

.watch.eng.toBool:{[x;def]
 if[-1h=type x;:x];
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;0<>x]];
 if[-11h=type x;:$[x in `true`yes`on`1;1b;x in `false`no`off`0;0b;def]];
 if[10h=type x;:def^`true`yes`on`1`false`no`off`0!(1b;1b;1b;1b;0b;0b;0b;0b) `$lower trim x];
 def
 }

.watch.eng.normRuleRow:{[raw;defId]
 if[not 99h=type raw;:()];
 getK:{[d;k;def] $[k in key d;d k;def]};
 id:.watch.eng.toSym[getK[raw;`id;defId];defId];
 if[null id;:()];
 kind:.watch.eng.toSym[getK[raw;`kind;`threshold];`threshold];
 if[not kind in `staleTable`threshold`rowCount`procState`diskFree`custom;kind:`threshold];
 tier:.watch.eng.toSym[getK[raw;`tier;`tier2];`tier2];
 if[not tier in `tier1`tier2`tier3;tier:`tier2];
 sev:.watch.eng.toSym[getK[raw;`severity;$[tier=`tier3;`critical;tier=`tier2;`warn;`info]];`warn];
 if[not sev in `info`warn`critical;sev:`warn];
 src:.watch.eng.toSym[getK[raw;`source;$[kind in `procState`diskFree`custom;`local;`rdb]];`rdb];
 if[not src in `local`rdb;src:`rdb];
 op:.watch.eng.toSym[getK[raw;`op;$[kind=`diskFree;`lt;`gt]];`gt];
 if[not op in `gt`ge`lt`le`eq`ne;op:`gt];
 act:.watch.eng.toSym[getK[raw;`action;`];`];
 / Hard safety boundary: refuse mutating auto-heal actions on tier2/tier3 at normalization time too
 if[(not tier=`tier1) and not null act;
  .bt.stdOut0[`warn;`watch] .bt.print["rule '%0' (%1) cannot bind auto-heal action '%2'; stripping action (only tier1 permits auto-heal)"] (id;tier;act);
  act:`
  ];
 clk:.watch.eng.toSym[getK[raw;`clock;`local];`local];
 if[not clk in `local`utc;clk:`local];
 enlist `id`kind`tier`severity`source`table`col`sym`whereCol`whereIn`excludeSym`op`limit`windowSec`persistSec`cooldownSec`enabled`action`actionTarget`handler`handlerCmd`checkFn`clock`desc!(
  id;kind;tier;sev;src;
  .watch.eng.toSym[getK[raw;`table;`];`];
  .watch.eng.toSym[getK[raw;`col;`];`];
  .watch.eng.toSym[getK[raw;`sym;`];`];
  .watch.eng.toSym[getK[raw;`whereCol;`];`];
  .watch.eng.toSymList getK[raw;`whereIn;0#`];
  .watch.eng.toSymList getK[raw;`excludeSym;0#`];
  op;
  .watch.eng.toFloat[getK[raw;`limit;0f];0f];
  0j|.watch.eng.toLong[getK[raw;`windowSec;300j];300j];
  0j|.watch.eng.toLong[getK[raw;`persistSec;0j];0j];
  0j|.watch.eng.toLong[getK[raw;`cooldownSec;1800j];1800j];
  .watch.eng.toBool[getK[raw;`enabled;1b];1b];
  act;
  .watch.eng.toSym[getK[raw;`actionTarget;`];`];
  .watch.eng.toSym[getK[raw;`handler;`];`];
  .watch.eng.toStr getK[raw;`handlerCmd;""];
  .watch.eng.toSym[getK[raw;`checkFn;`];`];
  clk;
  .watch.eng.toStr getK[raw;`desc;""])
 }

.watch.eng.normRules:{[raw]
 if[any raw~/:(::;`;();()!());:.watch.eng.emptyRules[]];
 rows:$[98h=type raw;
  raze {[r] .watch.eng.normRuleRow[r;`]} each raw;
  99h=type raw;
  [$[`rules in key raw;:.watch.eng.normRules raw`rules;
    `id in key raw;.watch.eng.normRuleRow[raw;`];
    raze {[d;k] .watch.eng.normRuleRow[d k;k]}[raw;] each (key raw) except `]];
  0h=type raw;
  raze {[r] .watch.eng.normRuleRow[r;`]} each raw;
  ()];
 if[0=count rows;:.watch.eng.emptyRules[]];
 rows
 }

d).watch.eng.normRules
 Normalize declarative watch rule definitions (list, dict, table, or rules wrapper) and enforce tier1-only auto-heal safety boundary
 q) .watch.eng.normRules enlist `id`kind`tier`table`limit!(`berror_spike;`rowCount;`tier2;`berror;5f)

.watch.eng.initStates:{[rules]
 if[0=count rules;:.watch.eng.emptyStates[]];
 n:count rules;
 flip`id`status`breachSince`lastAlert`lastValue`silenceUntil`acked`fireCount`detail!(
  rules`id;n#`OK;n#0np;n#0np;n#0n;n#0np;n#0b;n#0j;n#enlist "")
 }

d).watch.eng.initStates
 Create initial OK state rows matching a normalized rules table
 q) .watch.eng.initStates rules

.watch.eng.cmpOp:{[val;op;lim]
 if[(null val) or null lim;:0b];
 $[op=`gt;val > lim;
   op=`ge;val >= lim;
   op=`lt;val < lim;
   op=`le;val <= lim;
   op=`eq;val = lim;
   op=`ne;val <> lim;
   0b]
 }

d).watch.eng.cmpOp
 Compare numeric value against limit using symbolic operator (`gt/`ge/`lt/`le/`eq/`ne), returning 0b on nulls
 q) .watch.eng.cmpOp[85f;`gt;80f]

.watch.eng.evalRules:{[rules;states;metrics;now;cfg]
 if[0=count rules;:`states`alerts`dispatches`alertTimes!(states;.watch.eng.emptyAlerts[];.watch.eng.emptyDispatches[];0#0np)];
 c:$[99h=type cfg;cfg;()!()];
 maxHr:1j|.watch.eng.toLong[$[`maxPerHour in key c;c`maxPerHour;10j];10j];
 aTimes:$[`alertTimes in key c;$[12h=type c`alertTimes;c`alertTimes;0#0np];0#0np];
 aTimes:aTimes where aTimes >= now - 3600000000000j;
 sIdx:(states`id)!til count states;
 outSt:states;
 alerts:.watch.eng.emptyAlerts[];
 disps:.watch.eng.emptyDispatches[];
 mDict:$[99h=type metrics;metrics;(`$())!()];
 i:0;
 while[i<count rules;
  rl:rules i;
  rid:rl`id;
  if[not rl`enabled;i+:1];
  if[rl`enabled;
   si:sIdx rid;
   st:$[null si;
    `id`status`breachSince`lastAlert`lastValue`silenceUntil`acked`fireCount`detail!(rid;`OK;0np;0np;0n;0np;0b;0j;"");
    outSt si];
   oldSt:st`status;
   m:$[rid in key mDict;mDict rid;`breached`value`detail!(0b;0n;"no_metric")];
   br:1b~m`breached;
   val:.watch.eng.toFloat[m`value;0n];
   det:.watch.eng.toStr m`detail;
   st[`lastValue]:val;
   st[`detail]:det;
   silenced:(not null st`silenceUntil) and now < st`silenceUntil;
   $[silenced;
    [st[`status]:`SILENCED];
    not br;
    [ / Recovered or OK
     st[`breachSince]:0np;
     st[`acked]:0b;
     st[`status]:`OK;
     if[oldSt=`FIRING;
      alerts,:enlist `time`id`tier`severity`event`value`limit`heldSec`action`actionAllowed`detail!(now;rid;rl`tier;`info;`resolved;val;rl`limit;0j;`;0b;det);
      ];
     ];
    [ / Breached
     if[null st`breachSince;st[`breachSince]:now];
     held:"j"$(now - st`breachSince) div 1000000000j;
     $[held < rl`persistSec;
      [st[`status]:`PENDING];
      [ / Sustained breach >= persistSec
       st[`status]:`FIRING;
       coolOk:(null st`lastAlert) or (now - st`lastAlert) >= (rl`cooldownSec)*1000000000j;
       capOk:(count aTimes) < maxHr;
       if[(not st`acked) and coolOk and capOk;
        st[`lastAlert]:now;
        st[`fireCount]+:1j;
        aTimes,:now;
        / Enforce hard safety boundary again at dispatch time
        healOk:(rl[`tier]=`tier1) and not null rl`action;
        handOk:(not null rl`handler) or 0<count rl`handlerCmd;
        alerts,:enlist `time`id`tier`severity`event`value`limit`heldSec`action`actionAllowed`detail!(now;rid;rl`tier;rl`severity;`alert;val;rl`limit;held;rl`action;healOk;det);
        disps,:enlist `id`tier`severity`runHeal`action`actionTarget`runHandler`handler`handlerCmd`value`limit`heldSec`detail!(rid;rl`tier;rl`severity;healOk;rl`action;rl`actionTarget;handOk;rl`handler;rl`handlerCmd;val;rl`limit;held;det);
        ];
       ]
      ];
     ]
    ];
   $[null si;outSt,:enlist st;outSt[si]:st];
   i+:1;
   ];
  ];
 `states`alerts`dispatches`alertTimes!(outSt;alerts;disps;aTimes)
 }

d).watch.eng.evalRules
 Evaluate all enabled watch rules against supplied metrics, enforcing persistSec, cooldownSec, maxPerHour cap, silence/ack, and tier1-only auto-heal boundary
 q) .watch.eng.evalRules[rules;states;metrics;.z.P;enlist[`maxPerHour]!enlist 10j]

.watch.eng.buildPacket:{[dispRow;ruleRow;ctx]
 c:$[99h=type ctx;ctx;()!()];
 `ts`ruleId`tier`severity`value`limit`heldSec`detail`desc`context!(
  string .z.P;
  string dispRow`id;
  string dispRow`tier;
  string dispRow`severity;
  dispRow`value;
  dispRow`limit;
  dispRow`heldSec;
  .watch.eng.toStr dispRow`detail;
  $[99h=type ruleRow;.watch.eng.toStr ruleRow`desc;""];
  c)
 }

d).watch.eng.buildPacket
 Build a JSON-serializable structured incident packet dictionary for Tier-2/Tier-3 external dispatchers (e.g. webhook or agy CLI)
 q) .watch.eng.buildPacket[first disps;first rules;()!()]

.watch.eng.writePacket:{[dirPath;pkt]
 if[0=count dirPath;:""];
 dp:.self.normPath dirPath;
 if[(0<count dp) and ":"=first dp;dp:1_dp];
 rid:$[`ruleId in key pkt;.watch.eng.toStr pkt`ruleId;"rule"];
 fn:dp,"/",rid,"_",string["j"$.z.P],".json";
 ok:@[{(hsym `$x) 0: enlist .j.j y; 1b}[fn;];pkt;{0b}];
 $[ok;fn;""]
 }

d).watch.eng.writePacket
 Serialize an incident packet dictionary to a JSON file under dirPath and return its file path
 q) .watch.eng.writePacket["/tmp/packets";pkt]
