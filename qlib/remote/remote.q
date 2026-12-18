
d)lib %btick2%/qlib/remote/remote.q
 Remote IPC query wrapper, f)/s)/b) interactive execution helpers, remote function proxies, and call tracing.
 q) .import.require `remote

.import.require`util`hopen;

.remote.con:1!flip`uid`host`port`user`passwd!"ssjs*"$\:()
.remote.retryCount:3
.remote.retrySleep:1

.bt.add[`.import.init;`.remote.init]{.remote.init[]}

.remote.init:{
 .remote.conf:0#0!.remote.con;
 if[99h=type .import.config;
  if[`remote in key .import.config;
   conf:.import.config`remote;
   if[(99h=type conf) and 0<count conf;
    .remote.conf:raze key[conf]{[x;y] update uid:x from $[98h=type y;y;enlist y]}'value conf;
    ];
   ];
  ];
 if[0<count .remote.conf;.remote.add .remote.conf];
 }

.remote.summary:{[x]
 if[max x~/:(::;`);:0!.remote.con];
 0!select from .remote.con where uid = x
 }

d).remote.summary
 Return all configured remote processes in .remote.con, or filter to a specific uid
 q) .remote.summary[]
 q) .remote.summary `rdb

.remote.add:{[x]
 if[99h=type x;x:enlist x];
 if[0=count x;:.remote.con];
 default:`host`user`passwd!(enlist`localhost;enlist`;({count[x]#enlist""};`i));
 `.remote.con upsert cols[`.remote.con]#0!![x;();1b;] (key[default]except cols x)#default;
 .remote.con
 }

d).remote.add
 Register one (dict) or more (table) remote process connections in .remote.con
 q) .remote.add `uid`host`port`user`passwd!(`rdb;`localhost;23003;`;"")

.remote.query0:{[mode;proc;query]
 if[not -11h = type proc;:.remote.summary[]];
 if[0=count select from .hopen.con where uid = proc;
  allProcs:.remote.summary proc;
  if[not proc in allProcs`uid;'`.remote.proc_not_found];
  .bt.action[`.hopen.add]@'`uid`host`port`user`passwd#select from allProcs where uid=proc;
  ];
 procData:first 0!select from .hopen.con where uid = proc;
 seq:.remote.retryCount;
 while[(null procData`hdl) and seq>0;
  delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
  .bt.action[`.hopen.loop] ()!();
  procData:first 0!select from .hopen.con where uid = proc;
  seq-:1;
  if[(null procData`hdl) and (seq>0) and .remote.retrySleep>0;.util.sleep .remote.retrySleep];
  ];
 st:.z.P;
 if[null procData`hdl;:(`result`error!(();`.remote.proc_not_connected)),`st`et`proc!(st;.z.P;proc)];
 r:@[{`result`error!(x y;`)}[mode procData`hdl];query;{`result`error!(();`$x)}];
 et:.z.P;
 :r,`st`et`proc!(st;et;proc)
 }

.remote.query:{[proc;query] .remote.query0[(::);proc;query] }

d).remote.query
 Execute a synchronous query against a named remote process (or `self) and return `result`error`st`et`proc
 q) .remote.query[`self] "1+3"

.remote.async:{[proc;query] .remote.query0[neg;proc;query] }

d).remote.async
 Send an asynchronous message to a named remote process and return `result`error`st`et`proc
 q) .remote.async[`rdb] "1+3"

.remote.qthrow:{[proc;query]
 r:.remote.query[proc;query];
 if[not null r`error;'r`error];
 r`result
 }

d).remote.qthrow
 Execute a synchronous query against proc and return result directly, signaling on error
 q) .remote.qthrow[`self] "1+3"

.remote.qs:{[proc;x]
 r:.remote.query[;x]@'proc;
 if[0<type proc;:r];
 if[not null r`error;'r`error];
 r`result
 }

.remote.q:{ .remote.qs[.f.proc] x }

d).remote.q
 Execute a synchronous query against .f.proc (returning result or table of results for multiple procs)
 q) .f.proc:`self
 q) .remote.q "1+3"

.remote.a:{
 r:.remote.async[;x]@'.f.proc;
 if[0<type .f.proc;:r];
 if[not null r`error;'r`error];
 r`result
 }

d).remote.a
 Send an asynchronous query to .f.proc
 q) .f.proc:`rdb
 q) .remote.a "1+3"

.f.q:{ .f.r:.remote.q x; .f.r }
.f.a:{ .f.r:.remote.a x; .f.r }

.f.cmd0:()!()

.f.cmd0[`str]:{[a]
 a2:(`proc`assign!``),a`a2;
 if[null a2`proc;a2[`proc]:.f.proc];
 r:.remote.qs[a2`proc;] a`cmd;
 if[not null assign:a2`assign; assign set r];
 :r
 }

.f.cmd0[`fun]:{[a]
 a2:(`proc`assign!``),a`a2;
 if[null a2`proc;a2[`proc]:.f.proc];
 r:.remote.qs[a2`proc] get a`cmd;
 if[not null assign:a2`assign; assign set r];
 :r
 }

.f.p:{[x]
 a:.util.pcmd x;
 if[null a`a1; :`cmd`a1`a2!(a`cmd;`str;`proc`assign!(`;a`a2))];
 if[a[`a1] in `f`s; :`cmd`a1`a2!(a`cmd;(`f`s!`fun`str) a`a1;`proc`assign!(`;a`a2))];
 if[a[`a1] like "?:*";
  a1:`$":" vs string a`a1;
  :`cmd`a1`a2!(a`cmd;(`s`f!`str`fun) a1 0;`proc`assign!(a1 1;a`a2))];
 if[a[`a1] in .remote.summary[]`uid; :`cmd`a1`a2!(a`cmd;`str;`proc`assign!a`a1`a2)];
 if[a[`a1] in key .f.cmd0; :`cmd`a1`a2!(a`cmd;a`a1;get string a`a2)];
 :`cmd`a1`a2!(a`cmd;`str;`proc`assign!(`;a`a1))
 }

.f.cmd0[`clip]:{[a]
 a2:`proc`assign!.f.proc,`;
 if[99h=type a`a2;a2:a2,a`a2];
 r:.remote.qs[a2`proc;] a`cmd;
 if[not null assign:a2`assign; assign set r];
 tmpFolder:.util.genTmpFolder[];
 (hsym`$tmpFolder`path) 1: "x"$.Q.s1 r;
 cmd:.util.clip0[$[.self.os in key .util.clip0;.self.os;"l"]];
 @[system;.bt.print[cmd] tmpFolder;{()}];
 hdel hsym`$tmpFolder`path;
 :r
 }

.f.e:{[x] a:.f.p x; .f.r:.f.cmd0[a`a1] a; .f.r }

d).f.e
 Embedded f) language handler to evaluate q expressions on .f.proc or named targets with optional assignment/clipboard
 q) .f.proc:`self
 f) til 10
 f) til 10 || proc ~~ assign

.f.proc:`self

.s.mode:`batch

.s.batch:{system x}
.s.pwsh:{system .bt.print["pwsh -command \"%0\" "] enlist ssr[;"\"";"\\\""] x }

.s.q0:{[mode;x] (.s mode;ltrim x)}
.s.q:{ .s.q0[.s.mode] x }
.s.e:{
 a:.b.getArg x;
 if[`yaml~a`out;a:@[a;`cmd;{x," || yq -o json "}];a:@[a;`out;:;`json];];
 .s.r:.f.q .s.d:.s.q r:.bt.print[a`cmd] a`arg;
 result:.s.r;
 if[a[`out] in `json`txt;result:"\n" sv result];
 if[`json~a`out;result:.j.k result];
 if[`tbl~a`out;result:.remote.toTbl result];
 result
 }

.b.getArg:{
 arg:()!();out:`;x:first r:"||" vs x;
 if[2=count r;
  s:"~~" vs r 1;
  arg:get s 0;
  if[2=count s;out:`$trim s 1];
  ];
 s:"~~" vs x;
 if[2=count s; out:`$trim s 1];
 `cmd`arg`out!(s 0;arg;out)
 }

.b.e:{
 a:.b.getArg x;
 if[`yaml~a`out;a:@[a;`cmd;{x," | yq -o json "}];a:@[a;`out;:;`json];];
 .b.r:.remote.query[`self;] .b.d:.s.q r:.bt.print[a`cmd] a`arg;
 if[not null .b.r`error;'.b.r`error];
 result:.b.r`result;
 if[a[`out] in `json`txt;result:"\n" sv result];
 if[`json~a`out;result:.j.k result];
 if[`tbl~a`out;result:.remote.toTbl result];
 .b.r[`result]:result;
 result
 }

.remote.toTbl:{[lst]
 if[0=count lst;:()];
 mm:max count@'lst;
 lst:{[mm;x] mm# x,mm#" "}[mm]@'lst;
 header:lst 0;
 d:where 1=deltas not " "=header;
 fl:1_deltas d,mm;
 cfl:count fl;
 sheader:lower first flip (cfl#"s";fl)0: 1#lst;
 flip sheader!(cfl#"*";fl)0: 1_lst
 }

d).remote.toTbl
 Parse a fixed-width whitespace-aligned text table (list of lines) into a kdb+ table
 q) .remote.toTbl ("NAME   VAL";"foo    123";"bar    456")

.remote.sbl:{[x]
 summary:.remote.summary x;
 path:.bt.md[`path] 1_ ssr[;":./";":"] string {[x] if[max key[x] like "*sublime-project";:x]; .Q.dd[x;`..]}/[4; `:.];
 (`$.bt.print[":%path%/cfg/system.sbl"] path) 0: .bt.print["/ %uid%:%host%:%port%:%user%:%passwd%"]@'summary
 }

d).remote.sbl
 Write a Sublime Q system.sbl connection file from .remote.summary
 q) .remote.sbl[]

.remote.cfile:{[x]
 summary:.remote.summary x;
 path:.bt.md[`path] 1_ ssr[;":./";":"] string {[x] if[max key[x] like "*sublime-project";:x]; .Q.dd[x;`..]}/[4; `:.];
 t:select path:`${[path;x].bt.print[":%path%/cfg/%uid%.q"] path,x}[path]@'summary,con:.bt.print["/ %uid%:%host%:%port%:%user%:%passwd%"]@'summary from summary;
 select {[path;con] path 0: enlist con}'[path;con] from t where not {x~key x}@'path;
 exec path from t
 }

d).remote.cfile
 Create per-process .q connection stub files under cfg/ from .remote.summary
 q) .remote.cfile[]

.remote.duplicate0:()!()
.remote.duplicate0[1]:{[fnc;arg0] .remote.q (fnc;arg0)}
.remote.duplicate0[2]:{[fnc;arg0;arg1] .remote.q (fnc;arg0;arg1)}
.remote.duplicate0[3]:{[fnc;arg0;arg1;arg2] .remote.q (fnc;arg0;arg1;arg2)}
.remote.duplicate0[4]:{[fnc;arg0;arg1;arg2;arg3] .remote.q (fnc;arg0;arg1;arg2;arg3)}
.remote.duplicate0[5]:{[fnc;arg0;arg1;arg2;arg3;arg4] .remote.q (fnc;arg0;arg1;arg2;arg3;arg4)}
.remote.duplicate0[6]:{[fnc;arg0;arg1;arg2;arg3;arg4;arg5] .remote.q (fnc;arg0;arg1;arg2;arg3;arg4;arg5)}
.remote.duplicate0[7]:{[fnc;arg0;arg1;arg2;arg3;arg4;arg5;arg6] .remote.q (fnc;arg0;arg1;arg2;arg3;arg4;arg5;arg6)}

.remote.duplicate:{[x]
 if[(not type[x] in 10 -11h) or max x~/:(`;::);:.import.doc`.remote.duplicate];
 if[10h=abs type x;x:`$x];
 result:.remote.q ({type get x};x);
 if[not 100h = result;
  x set .remote.q ({get x};x);
  :get x
  ];
 result:.remote.q ({get get x};x);
 l:count result 1;
 x set .remote.duplicate0[l][string x]
 }

d).remote.duplicate
 Create a local proxy function forwarding calls to a function on .f.proc
 q) .remote.duplicate[]
 q) .remote.duplicate `.bt.action

.remote.deepDuplicate:{[x]
 if[(not type[x] in 10 -11h) or max x~/:(`;::);:.import.doc`.remote.deepDuplicate];
 if[10h=abs type x;x:`$x];
 result:.remote.q x;
 if[not 100h = type result;x set result;:x];
 l:(get[result]3) except `;
 l:l where not l like ".z*";
 l:l where 100h=.remote.q ({{type get x}@'x};l);
 (x set result),.remote.duplicate@'l
 }

d).remote.deepDuplicate
 Copy a remote function locally and proxy all helper functions it references back to .f.proc
 q) .remote.deepDuplicate[]

.remote.fduplicate0:()!()
.remote.fduplicate0[1]:{[proc;fnc;arg0] r:.remote.query[;(fnc;arg0)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}
.remote.fduplicate0[2]:{[proc;fnc;arg0;arg1] r:.remote.query[;(fnc;arg0;arg1)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}
.remote.fduplicate0[3]:{[proc;fnc;arg0;arg1;arg2] r:.remote.query[;(fnc;arg0;arg1;arg2)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}
.remote.fduplicate0[4]:{[proc;fnc;arg0;arg1;arg2;arg3] r:.remote.query[;(fnc;arg0;arg1;arg2;arg3)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}
.remote.fduplicate0[5]:{[proc;fnc;arg0;arg1;arg2;arg3;arg4] r:.remote.query[;(fnc;arg0;arg1;arg2;arg3;arg4)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}
.remote.fduplicate0[6]:{[proc;fnc;arg0;arg1;arg2;arg3;arg4;arg5] r:.remote.query[;(fnc;arg0;arg1;arg2;arg3;arg4;arg5)]@'proc;if[0<type proc;:r];if[not null r`error;'r`error];r`result}

.remote.fduplicate1:()!()
.remote.fduplicate1[100h]:{[fnc] count fnc 1}
.remote.fduplicate1[104h]:{[fnc] f:get fnc 0;(count f 1) + 1 - count fnc}

.remote.fduplicate:{[proc;x]
 if[(not type[x] in 10 -11h) or max x~/:(`;::);:.import.doc`.remote.fduplicate];
 if[10h=abs type x;x:`$x];
 r:.remote.query[proc] ({type get x};x);
 if[not null r`error;'r`error];
 tipe:r`result;
 if[not tipe in 100 104h;:x];
 r:.remote.query[proc] ({get get x};x);
 if[not null r`error;'r`error];
 result:r`result;
 l:.remote.fduplicate1[tipe] result;
 x set .remote.fduplicate0[l][proc;string x]
 }

d).remote.fduplicate
 Create a local proxy function pinned to a specific remote proc symbol
 q) .remote.fduplicate[`fixed.proc] `.bt.action

.remote.fdeepDuplicate:{[proc;x]
 if[(not type[x] in 10 -11h) or max x~/:(`;::);:.import.doc`.remote.fdeepDuplicate];
 if[10h=abs type x;x:`$x];
 r:.remote.query[proc] x;
 if[not null r`error;'r`error];
 result:r`result;
 if[not 100h = type result;x set result;:x];
 l:(get[result]3) except `;
 l:l where not l like ".z*";
 lr:.remote.query[proc] ({{type get x}@'x};l);
 l:l where 100h=lr`result;
 (x set result),.remote.fduplicate[proc]@'l
 }

d).remote.fdeepDuplicate
 Copy a function from proc locally and proxy its helper references back to proc
 q) .remote.fdeepDuplicate[`fixed.proc] `.bt.action

.remote.trace.con:1#flip `bseq`eseq`name`zw`st`et`dt`error`arg`result`body!"jjsippns***"$\:()
.remote.trace.con1:1!flip `name`body`nbody!()
.remote.trace.seq:0

.remote.trace.duplicate0:()!()
.remote.trace.duplicate0[1]:{[fncs;arg0] .remote.trace.duplicate1[fncs] enlist arg0}
.remote.trace.duplicate0[2]:{[fncs;arg0;arg1] .remote.trace.duplicate1[fncs] (arg0;arg1)}
.remote.trace.duplicate0[3]:{[fncs;arg0;arg1;arg2] .remote.trace.duplicate1[fncs] (arg0;arg1;arg2)}
.remote.trace.duplicate0[4]:{[fncs;arg0;arg1;arg2;arg3] .remote.trace.duplicate1[fncs] (arg0;arg1;arg2;arg3)}
.remote.trace.duplicate0[5]:{[fncs;arg0;arg1;arg2;arg3;arg4] .remote.trace.duplicate1[fncs] (arg0;arg1;arg2;arg3;arg4)}
.remote.trace.duplicate0[6]:{[fncs;arg0;arg1;arg2;arg3;arg4;arg5] .remote.trace.duplicate1[fncs] (arg0;arg1;arg2;arg3;arg4;arg5)}
.remote.trace.duplicate0[7]:{[fncs;arg0;arg1;arg2;arg3;arg4;arg5;arg6] .remote.trace.duplicate1[fncs] (arg0;arg1;arg2;arg3;arg4;arg5;arg6)}

.remote.trace.duplicate1:{[fncs;args]
 beg:`bseq`st`arg`zw!(.remote.trace.seq+:1;.z.P;args;.z.w);
 r:@[{`et`result`error!(.z.P;0 x;`)};(fncs[`body],args);{`et`result`error!(.z.P;();`$x)}];
 `.remote.trace.con insert update dt:et - st from ((1#`eseq)!1#.remote.trace.seq+:1),beg,fncs,r;
 if[not null r`error;'r`error];
 :r`result
 }

.remote.trace.duplicate2:{[name]
 if[not name~key name;:()];
 if[not 100h=t:type body:get name;:()];
 fncs:`name`body!(name;body);
 l:count (gbody:get body) 1;
 if[0=count gbody 0;:()];
 name set nbody:.remote.trace.duplicate0[l][fncs];
 `.remote.trace.con1 upsert `name`body`nbody!(name;body;nbody);
 name
 }

.remote.trace.fduplicate:{[]
 names:system "f";
 .remote.trace.duplicate names;
 }

.remote.trace.duplicate:{[names]
 if[0>type names;names:enlist names];
 .remote.trace.duplicate2@'names
 }

.remote.trace.init:{[procs]
 if[0>type procs;procs:enlist procs];
 .remote.async[;(set;`.remote.trace;.remote.trace)]@'procs;
 }

.remote.trace.trace:{[proc;x]
 .remote.query[proc;(".remote.trace.rec";x)];
 }

.remote.trace.initTrace:{[procs;x]
 if[0>type procs;procs:enlist procs];
 .remote.trace.init[procs];
 .remote.query[;(set;`.remote.trace;.remote.trace)]@'procs;
 :.remote.trace.trace[;x]@'procs
 }

.remote.trace.getCon0:{[uids]
 if[max uids~/:(`;::);uids:.f.proc];
 uids:(),uids;
 r:.remote.query[;"select bseq,eseq,name,zw,st,et,dt,error,arg,result from .remote.trace.con"]@'uids;
 `st xasc `proc xcols raze exec {[x;y] update proc:y from x}'[result;proc] from r
 }

.remote.trace.getCon1:{[uids]
 if[max uids~/:(`;::);uids:.f.proc];
 uids:(),uids;
 r:.remote.query[;".remote.trace.con1"]@'uids;
 `proc xcols raze exec {[x;y] 0!update proc:y from x}'[result;proc] from r
 }

.remote.trace.reduplicate:{[x]
 {x[`name] set x`nbody}@'0!.remote.trace.con1
 }

.remote.trace.reset0:{[x]
 {x[`name] set x`body}@'0!.remote.trace.con1;
 }

.remote.trace.reset:{[proc] if[0>type proc;proc:enlist proc]; .remote.async[;".remote.trace.reset0[]"]@'proc;}

.remote.trace.rec0:()!()
.remote.trace.rec0[100h]:{[x] c:count first get x; if[0=c;:()]; .remote.trace.duplicate2 x }
.remote.trace.rec0[99h]:{[x] k:key[x]; if[not 11h=type k;:()]; k:k except `; l:.Q.dd'[x;k]; .remote.trace.rec1@'l }
.remote.trace.rec1:{ if[()~key x;:()]; if[not (t:type get x) in key .remote.trace.rec0;:()]; .remote.trace.rec0[t] x }

.remote.trace.rec:{[x] .remote.trace.rec1@'x }

.remote.trace.putArg0:()!()

.remote.trace.putArg0[-7h]:{
 cont:select from .remote.trace.con where bseq=x;
 if[not 1=count cont;'`.remote.trace.putArg0.nobseq];
 cont:first cont;
 g:get cont`body;
 g[1] set' cont`arg;
 cont`body
 }

.remote.trace.putArg0[-11h]:{
 cont:select from .remote.trace.con where name=x;
 if[1>count cont;'`.remote.trace.putArg0.nobseq];
 cont:first cont;
 g:get cont`body;
 g[1] set' cont`arg;
 cont`body
 }

.remote.trace.putArg:{[x] .remote.trace.putArg0[type x] x }

.remote.trace.summary:{[x]
 if[0=count x;:x];
 pcon:`bseq xasc update p:i,c:i from `bseq xasc select bseq,eseq,name,st,et,dt from x;
 pcon:`bseq xasc pcon lj 1!select bseq:bseq + 1,c:p from pcon;
 pcon:{[x]`bseq xasc x lj 1!select bseq:eseq + 1,c:c from x} over pcon;
 pcon
 }

.remote.trace.summary1:{[x]
 if[0=count x;:flip`name`cnt`dt0`pdt`spdt!(`$();0#0;0#0nn;0#0f;0#0f)];
 pcon:.remote.trace.summary x;
 m:1+group 1_pcon`c;
 dt0:{[x;y] @[x;y`k;-;sum x y`v]} over enlist[pcon`dt],([]k:key m;v:value m);
 pcon:update dt0 from pcon;
 dt1:sum pcon`dt0;
 0!update spdt:sums pdt from `pdt xdesc select cnt:count i,dt0:sum dt0,pdt:sum[dt0] % dt1 by name from pcon
 }
