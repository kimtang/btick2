
d)lib %btick2%/qlib/bt/bt.q
 Bt library is short for behaviour tag library. This is the core library to implement behaviours, event graphs, string formatting, and timers in btick2.

\d .bt

/ timer functions
tmeSeq:0
maxTme:1000
tmeKeepPayload:0b
tme:enlist`id`fnc`arg`res`scheduleAt`runAt!(0;{};{};{};0np;.z.P)

pruneTme:{[]
 if[(maxTme>0) and maxTme<count .bt.tme;
  p:select from 1_.bt.tme where null runAt;
  d:select from 1_.bt.tme where not null runAt;
  keep:0|maxTme-1+count p;
  .bt.tme:(1#.bt.tme),p,(neg keep) sublist d;
  ];
 }

clearTme:{[]
 .bt.tme:(1#.bt.tme),select from 1_.bt.tme where null runAt;
 }

d).bt.clearTme
 Remove completed timer entries from .bt.tme while keeping pending scheduled timers
 q) .bt.clearTme[]

clearAllTme:{[]
 .bt.tme:1#.bt.tme;
 }

d).bt.clearAllTme
 Remove all timer entries (completed and pending) from .bt.tme
 q) .bt.clearAllTme[]

ts:{
 if[-11h=type x;runId:exec id from `.bt.tme where not null scheduleAt, null runAt, x~/:{[a] @[{x 0};a;`]} each arg;];
 if[not -11h=type x;runId:exec id from `.bt.tme where scheduleAt<=.z.P, null runAt;];
 if[0=count runId;:()];
 / mark runAt before execution to avoid re-entrancy / :noamend error
 update runAt:.z.P from `.bt.tme where id in runId;
 done:select id,fnc,arg,res:{[fnc;arg] @[{[fnc;arg] `result`error!(fnc . arg;`) }fnc;arg;{`result`error!(()!();`$x)}] }'[fnc;arg] from `.bt.tme where id in runId;
 if[not .bt.tmeKeepPayload;
  done:update
   arg:{[f;a;r] $[null r`error;$[f~`.bt.action;1#a;()];a]}'[fnc;arg;res],
   res:{[r] $[null r`error;enlist[`error]!enlist `;r]}@'res
   from done;
  ];
 .bt.tme:.bt.tme lj 1!select id,arg,res from done;
 .bt.pruneTme[];
 }

d).bt.ts
 Timer tick handler. Executes due entries in .bt.tme, or all pending entries targeting a given action symbol.
 q) .bt.ts .z.P
 q) .bt.ts `.my.action

scheduleAt:{[fnc;arg;scheduleAt]
 id:.bt.tmeSeq+:1;
 `.bt.tme insert `id`fnc`arg`res`scheduleAt`runAt!(id;fnc;arg;{};scheduleAt;0np);
 id
 }

d).bt.scheduleAt
 Schedule a function call at an absolute timestamp and return its timer id
 q) .bt.scheduleAt[{[x] x+1};enlist 41;.z.P+00:00:05]

scheduleIn:{[fnc;arg;scheduleIn]
 .bt.scheduleAt[fnc;arg;.z.P + scheduleIn]
 }

d).bt.scheduleIn
 Schedule a function call after a relative duration and return its timer id
 q) .bt.scheduleIn[{[x] x+1};enlist 41;00:00:05]

if[()~key `.z.ts;.z.ts:.bt.ts]; / we will set timer if it is not set before.

fmtLevel:{[level]
 $[level in `info`warn`error;(`info`warn`error!("INFO ";"WARN ";"ERROR")) level;upper string level]
 }

stdOut:{[level;msg]
 level:fmtLevel level;
 1 .bt.print["%level%|%time%|%msg%\n"] `level`msg`time!(level;msg;.z.t)
 }

d).bt.stdOut
 Write a formatted log line to stdout with level and current time
 q) .bt.stdOut[`info;"hello world"]

stdOut0:{[level;library;msg]
 level:fmtLevel level;
 1 .bt.print["%level%|%time%|%library%|%msg%\n"] `level`msg`time`library!(level;msg;.z.t;library)
 }

d).bt.stdOut0
 Write a formatted log line to stdout with level, current time, and library/action tag
 q) .bt.stdOut0[`info;`bt;"hello world"]

/ debug functions

putAction:{
 s:exec seq from .bt.history where action=x,mode=`behaviour;
 if[0=count s;:0#`];
 .bt.putArg max s
 }

d).bt.putAction
 Load arguments from the most recent execution of an action into the root namespace for debugging
 q) .bt.putAction `.my.action

putArg:{
 h:select from .bt.history where seq=x;
 if[0=count h;:0#`];
 h:first h;
 b:.bt.repository h`action`mode;
 {r:x set' y; r,if[not `allData in x;:r,`allData set x!y];r } . (b;h)@\:`arg
 }

d).bt.putArg
 Load arguments from a specific .bt.history sequence number into the root namespace
 q) .bt.putArg 1

putResult:{
 h:select from .bt.history where seq=x;
 if[0=count h;:0#`];
 h:first h;
 if[not 99h=type h`result;:0#`];
 {x set' y } . (key;value)@\:enlist[`] _ h`result
 }

d).bt.putResult
 Load result dictionary keys from a specific .bt.history sequence number into the root namespace
 q) .bt.putResult 1

/ utility functions to get printfn function

parse0:{raze .Q.s2 x}
fmtVal:{$[10h=abs type x;(),x;parse0 x]}
printf0:{
 s:"%"vs x 0;
 ""sv enlist[first s],{[args;y]
  if[0=count y;:enlist "%"];
  if[not first[y] in .Q.n;:"%",y];
  (fmtVal args "J"$first y),1_y
  }[1_x]each 1_s
 }
printf2:{
 s:"%"vs x 0;
 t:t where"b"$mod[;2]t:til count s;
 if[0=count t;:raze s];
 d:x 1;
 vals:{[d;k] $[0=count k;"%";fmtVal d `$k]}[d]@'s t;
 raze@[s;t;:;vals]
 }
printf:{$[10h=t:abs type x;(::);not 0h=t;parse0;99h=type x 1;printf2;printf0] x}
guid0:{x?0ng}
guid1:{first 1?0ng}
printf1:{(0 -10 10 100h!(printf;enlist;::;{x[]}))[type x] x}
print:{[x;y] printf $[99h=type y;(x;y);10h=type y;(x;y);enlist[x],y] }

d).bt.print
 Format a template string using named (%key%) or positional (%0, %1) placeholders. Use %% for a literal %.
 q) .bt.print["hello %name%!"] .bt.md[`name]"world"
 q) .bt.print["%0 + %1 = %2"] (1;2;3)
 q) .bt.print["rate: 100%% (%v%)"] .bt.md[`v]42

getArg0:()!()
getArg0[0nh]:{1#`}
getArg0[-11h]:{getArg value x}
getArg0[100h]:{last 2#get x}
getArg0[104h]:{r:getArg first arg:get x;r where (::)~'c#(1_arg),(c:count[r])#(::)}
getArg:{$[type[x] in key getArg0;getArg0[type x]x;1#`]}

d).bt.getArg
 Inspect the unbound parameter names of a lambda, projection, or function symbol
 q) .bt.getArg {[a;b] a+b}
 q) .bt.getArg ({[a;b;c] a+b+c}[1;;3])

execute:{[fnc;arg] fnc . ((enlist[`allData]!enlist[arg]),arg) getArg fnc }

d).bt.execute
 Invoke a function by matching its parameter names against keys in an argument dictionary
 q) .bt.execute[{[a;b] a+b};`a`b!10 20]

md:{(`,x)!({};y)}

d).bt.md
 Build a single-entry dictionary prefixed with null symbol key to preserve general value list type
 q) .bt.md[`a] 42

seq:0
inc:{.bt.seq+:1;.bt.seq}

behaviours:2!flip`trigger`sym`dontcare!()
repository:2!flip`sym`mode`fnc`arg!()
sel:{ s:s!s:distinct `,exec sym from .bt.repository where mode = y;.bt.repository (s x),y}

maxHistory:2000
pruneHistory:{[]
 if[(maxHistory>0) and maxHistory<count .bt.history;
  .bt.history:(1#.bt.history),(neg maxHistory-1) sublist .bt.history;
  ];
 }

clearHistory:{[]
 .bt.history:1#.bt.history;
 }

d).bt.clearHistory
 Clear recorded entries from .bt.history while preserving its table schema
 q) .bt.clearHistory[]

trace0:{ [h;mode;obj] `.bt.history insert data:cols[.bt.history]# h,(`mode`etime`eseq!(mode;.z.P;inc[])),obj; .bt.pruneHistory[]; outputTrace data; }
trace1:{ [h;mode;obj] `.bt.history insert data:cols[.bt.history]# h,(`mode`etime`eseq!(mode;.z.P;inc[])),obj,enlist[`result]!enlist{}; .bt.pruneHistory[]; outputTrace data; }
trace2:{ [h;mode;obj] `.bt.history insert data:cols[.bt.history]# h,(`mode`etime`eseq!(mode;.z.P;inc[])),obj,`result`arg!({};{}); .bt.pruneHistory[]; outputTrace data; }
traceErr:{ [h;mode;obj] $[null obj`error; trace2[h;mode;obj]; trace0[h;mode;obj]] }
trace:traceErr

d).bt.traceErr
 Error-preserving production trace handler: strips arg and result payloads on healthy ticks (like trace2) while retaining full arg and result on errors (like trace0)
 q) .bt.trace:.bt.traceErr

showTrace:`

outputTrace0:{[data] if[not (first 1_` vs a:data`action) in .bt.showTrace;:() ]; .bt.stdOut0[ $[ null data`error;`info;`error] ;a] .bt.print["%error%"] data }
outputTrace1:{[data] .bt.stdOut0[ $[ null data`error;`info;`error] ;`bt] .bt.print["%etime%:%eseq%:%action%:%error%"] data }
outputTrace2:{[data] .bt.stdOut0[ $[ null data`error;`info;`error] ;`bt] .bt.print["%action%:%mode%:%error%"] data }

outputTrace:outputTrace0

eiff:{[sym;allData]
 h:hist sym;
 r:@[{[fnc;arg] `iff`error!(fnc . arg;`) }iff`fnc;;{`iff`error!(0b;`$x)}] arg:allData (iff: .bt.sel . sym,`iff)`arg;
 if[not -1h = type r`iff;trace[h;`iff;(enlist[`arg]!enlist arg),`result`error!(r`iff;`wrong_type)];:`iff`error!(0b;`wrong_type)];
 if[not (r`iff) and null r`error;trace[h;`iff;(enlist[`arg]!enlist arg),`result`error!r `iff`error];];
 r
 }

ecatch:{[sym;allData;error]
 h:hist sym;
 catch:.bt.sel[sym]`catch;
 r:@[{[fnc;arg] `result`error!(fnc . arg;`) }catch`fnc;arg:(allData,enlist[`error]!enlist error:`$error)catch`arg;{`result`error!(()!();`$x)}];
 trace[h;`catch;(enlist[`arg]!enlist arg),r];
 r
 }

edelay:{[sym;allData]
 h:hist sym;
 delay:.bt.sel[sym;`delay];
 if[`.bt.no_delay ~ delay`fnc;:`result`error!(`tipe`time!(`noDelay;0np);`) ];
 r:@[{[fnc;arg] `result`error!(fnc . arg;`) }delay`fnc;arg:allData delay`arg;{`result`error!(()!();`$x)}];
 trace[h;`delay;(enlist[`arg]!enlist arg),r];
 r
 }

actionExec:{[throwErr;sym;allData]
 sym:$[10h=type sym;`$sym;sym];
 if[not 99h=type allData;allData:()!()];
 h:.bt.hist sym;
 allData0:{x,(`$string[key x],\:"0")!value x} allData,enlist[`allData]!enlist allData;
 f:.bt.eiff[sym]allData0;
 if[throwErr and not null f`error;'f`error];
 if[not (f`iff) and null f`error;:()!()];
 r:@[{[fnc;arg] `result`error!(fnc . arg;`) }[b`fnc];;.bt.ecatch[sym;allData0] ] arg:allData0(b:.bt.sel[sym]`behaviour)`arg;
 if[throwErr and not null r`error;.bt.trace[h;`behaviour;(enlist[`arg]!enlist arg),r];'r`error];
 allData:allData,$[99h=type r`result;r`result;()!()];
 allData:allData,$[null r`error;.bt.trigger[sym;allData];()!()];
 .bt.trace[h;`behaviour;(enlist[`arg]!enlist arg),r];
 allData
 }

action0:{[sym;allData] .bt.actionExec[0b;sym;allData]}
action:action0

d).bt.action
 Execute a registered behaviour action with an argument dictionary, triggering downstream behaviours. Errors are captured in .bt.history.
 q) .bt.action[`.my.action] `a`b!1 2

actionThrow:{[sym;allData] .bt.actionExec[1b;sym;allData]}

d).bt.actionThrow
 Execute a registered behaviour action like .bt.action, but re-signal errors from iff or behaviour/catch handlers
 q) .bt.actionThrow[`.my.action] `a`b!1 2

trigger:{[trigger0;allData]
 syms:distinct exec sym from .bt.behaviours where trigger = trigger0;
 if[0=count syms;:allData];
 allData0:allData,enlist[`allData]!enlist allData;
 result:update sym:syms from (flip`result`error!()),.bt.edelay[;allData0]@'syms;
 result:{update sym:x`sym from (flip`tipe`time!()),`tipe`time#/:x`result} exec result,sym from result where null error;
 noDelay:select from result where tipe =`noDelay;
 delayAt:update scheduleAt:time from select from result where tipe =`at;
 delayIn:update scheduleAt:.z.P + time from select from result where tipe =`in;
 delay:delayAt,delayIn;
 {[allData;x].bt.scheduleAt[`.bt.action;(x`sym;allData);x`scheduleAt]}[allData]@'delay;
 l:enlist[()!()],{[allData;sym]@[.bt.action[;allData];sym;{enlist[`error]!enlist `$x}] }[allData]@'exec sym from noDelay;
 allData,raze l where 99h=type each l
 }

hist:{[sym]`action`time`seq!(sym;.z.P;inc[])}

history:enlist`action`mode`time`etime`seq`eseq`result`arg`error!(`;`;.z.P;.z.P;0nj;0nj;()!();()!();`)

/ api

add:{[trigger0;sym;behaviour]
 trigger0:((),trigger0) except `;
 {`.bt.behaviours upsert x,1b}@' ((),trigger0),\:sym;
 addBehaviour[sym]behaviour;
 }

d).bt.add
 Register a behaviour function under sym and attach it to one or more trigger symbols (use ` for a root trigger)
 q) .bt.add[`;`.demo.start]{[a] .bt.md[`b] a+1}
 q) .bt.add[`.demo.start;`.demo.next]{[b] .bt.md[`c] b*2}

addOnlyBehaviour:{[trigger0;sym]
 trigger0:((),trigger0) except `;
 {`.bt.behaviours upsert x,1b}@' ((),trigger0),\:sym;
 }

d).bt.addOnlyBehaviour
 Attach an existing behaviour symbol to additional trigger symbols without changing its implementation
 q) .bt.addOnlyBehaviour[`.demo.alt;`.demo.next]

addRepository:{[sym;mode;fnc]`.bt.repository upsert (sym;mode;fnc;getArg fnc)}
addBehaviour:{[sym;fnc] addRepository[sym;`behaviour;fnc]; }

d).bt.addBehaviour
 Register or replace the behaviour implementation for sym without altering its triggers
 q) .bt.addBehaviour[`.demo.start]{[a] .bt.md[`b] a+10}

addIff:{[sym;fnc] addRepository[sym;`iff;fnc]; }

d).bt.addIff
 Register a boolean guard predicate for sym; the behaviour only executes if the predicate returns 1b
 q) .bt.addIff[`.demo.next]{[b] b>0}

addCatch:{[sym;fnc] addRepository[sym;`catch;fnc]; }

d).bt.addCatch
 Register an error handler for sym; receives error (symbol) plus allData keys
 q) .bt.addCatch[`.demo.next]{[error] .bt.md[`fallback] error}

addDelay:{[sym;fnc] addRepository[sym;`delay;fnc]; }

d).bt.addDelay
 Register a delay scheduler for sym returning `tipe`time!(`noDelay|`in|`at;duration_or_timestamp)
 q) .bt.addDelay[`.demo.next]{`tipe`time!(`in;00:00:01)}

remove:{[sym] ![;enlist (in;`sym;enlist (),sym);0b;0#`]@'`.bt.behaviours`.bt.repository;}

d).bt.remove
 Remove one or more behaviour symbols from both .bt.behaviours and .bt.repository
 q) .bt.remove `.demo.next

rem:{[trigger0;sym0] delete from `.bt.behaviours where trigger=trigger0,sym=sym0;}

d).bt.rem
 Remove a single (trigger;sym) edge from .bt.behaviours while keeping the behaviour in .bt.repository
 q) .bt.rem[`.demo.start;`.demo.next]

always_true:{1b}
throw_error:{[error]'error}
omit_error:{[error]}
do_nothing:{[allData]}
no_delay:{[allData]`tipe`time!(`noDelay;0np)}

addRepository[`;`placeholder]{};
addBehaviour[`]`.bt.do_nothing
addIff[`]`.bt.always_true
addCatch[`]`.bt.throw_error
addDelay[`]`.bt.no_delay

errors:{select from .bt.history where not null error}

d).bt.errors
 Return all .bt.history rows that recorded a non-null error
 q) .bt.errors[]

defaultConfig:`trace`tmeKeepPayload`maxTme`maxHistory!(`traceErr;0b;1000j;2000j)

init:{[]
 userCfg:()!();
 if[`config in key `.import;
  if[99h=type .import.config;
   if[`bt in key .import.config;
    c:.import.config`bt;
    if[99h=type c;userCfg:c];
    ];
   ];
  ];
 cfg:$[`deepMerge in key `.util;.util.deepMerge[.bt.defaultConfig;userCfg];.bt.defaultConfig,userCfg];
 .bt.config:cfg;
 if[`tmeKeepPayload in key cfg;
  v:cfg`tmeKeepPayload;
  .bt.tmeKeepPayload:$[-1h=type v;v;10h=abs type v;"B"$(),v;0b<>v];
  ];
 if[`maxTme in key cfg;
  v:cfg`maxTme;
  n:$[type[v] in -7 -6 -5 -9 -8h;"j"$v;10h=abs type v;"J"$(),v;0nj];
  if[not null n;.bt.maxTme:0j|n;.bt.pruneTme[]];
  ];
 if[`maxHistory in key cfg;
  v:cfg`maxHistory;
  n:$[type[v] in -7 -6 -5 -9 -8h;"j"$v;10h=abs type v;"J"$(),v;0nj];
  if[not null n;.bt.maxHistory:0j|n;.bt.pruneHistory[]];
  ];
 if[`trace in key cfg;
  tr:cfg`trace;
  tr:$[-11h=type tr;tr;10h=abs type tr;`$(),tr;`];
  tmap:`trace0`trace1`trace2`traceErr!(.bt.trace0;.bt.trace1;.bt.trace2;.bt.traceErr);
  $[tr in key tmap;
   .bt.trace:tmap tr;
   .bt.stdOut0[`warn;`bt] .bt.print["ignoring unknown bt.trace '%0' in config"] enlist tr];
  ];
 if[`outputTrace in key cfg;
  ot:cfg`outputTrace;
  ot:$[-11h=type ot;ot;10h=abs type ot;`$(),ot;`];
  omap:`outputTrace0`outputTrace1`outputTrace2!(.bt.outputTrace0;.bt.outputTrace1;.bt.outputTrace2);
  $[ot in key omap;
   .bt.outputTrace:omap ot;
   .bt.stdOut0[`warn;`bt] .bt.print["ignoring unknown bt.outputTrace '%0' in config"] enlist ot];
  ];
 if[`showTrace in key cfg;
  st:cfg`showTrace;
  .bt.showTrace:$[11h=abs type st;st;10h=abs type st;`$("," vs (),st) except enlist "";0h=type st;`$(),/:st;.bt.showTrace];
  ];
 }

d).bt.init
 Merge .bt.defaultConfig (prod-safe defaults) with .import.config[`bt] via .util.deepMerge (user config overrides defaults) and apply to .bt
 q) .bt.init[]

add[`.import.init;`.bt.init]{.bt.init[]}

\d .

if[not `noTimer in key `.bt;system "t 300";];
