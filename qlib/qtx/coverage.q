
d)lib %btick2%/qlib/qtx/coverage.q
 Hybrid dynamic function and behaviour coverage tracker for qtx.
 q).import.module`qtx.coverage
 q).import.module"%btick2%/qlib/qtx/coverage.q"

.import.require`qtx;

.qtx.cov.orig:(1#`)!enlist(::)
.qtx.cov.hits:(`#())!0#0j
.qtx.cov.wrapped:(`#())!0#0b
.qtx.cov.activeLibs:`#()
.qtx.cov.hStart:0j
.qtx.cov.origLoadFile:(::)
.qtx.cov.running:0b
.qtx.cov.stack:()
.qtx.cov.added:`#()

.qtx.cov.hit:{[k] .qtx.cov.hits[k]+:1j; }

.qtx.cov.arity:{[fn]
 if[100h=type fn;:count last 2#get fn];
 if[104h=type fn;
  g:get fn;
  r:.qtx.cov.arity first g;
  if[null r;:0N];
  args:1_g;
  :sum (::)~'r#args,r#(::)
  ];
 0N
 }

.qtx.cov.wrapFn:{[sym;fn]
 if[100h=type fn;
  params:last 2#get fn;
  if[(0=count params) or 8<count params;:fn];
  ps:";" sv string params;
  s:string sym;
  :value "{[",ps,"] .qtx.cov.hit `",s,"; .qtx.cov.orig[`",s,"][",ps,"]}"
  ];
 if[104h=type fn;
  n:.qtx.cov.arity fn;
  if[(null n) or (n<1) or n>8;:fn];
  ps:";" sv "p",/:string til n;
  s:string sym;
  :value "{[",ps,"] .qtx.cov.hit `",s,"; .qtx.cov.orig[`",s,"][",ps,"]}"
  ];
 fn
 }

.qtx.cov.walkNs:{[ns;skipNs]
 if[ns in skipNs;:`#()];
 if[()~key ns;:`#()];
 ks:(key ns) except `;
 raze {[ns;skipNs;k]
  sym:.Q.dd[ns;k];
  v:@[get;sym;{::}];
  t:type v;
  if[t in 100 104h;:enlist sym];
  if[99h=type v;
   if[11h=type key v;
    if[` in key v;:.qtx.cov.walkNs[sym;skipNs]];
    ];
   ];
  `#()
  }[ns;skipNs]@'ks
 }

.qtx.cov.nsFuncs:{[lib]
 ns:`$".",string lib;
 skip:$[lib=`qtx;enlist `.qtx.cov;`#()];
 fns:.qtx.cov.walkNs[ns;skip];
 fns where {[s] not null .qtx.cov.arity @[get;s;{::}]}@'fns
 }

d).qtx.cov.nsFuncs
 Enumerate all instrumentable functions in a library namespace
 q) .qtx.cov.nsFuncs`datetime

.qtx.cov.btBehaviours:{[lib]
 pat:".",string[lib],".*";
 distinct exec sym from .bt.repository where mode=`behaviour, (string sym) like pat
 }

d).qtx.cov.btBehaviours
 Enumerate all registered .bt behaviours belonging to a library namespace
 q) .qtx.cov.btBehaviours`hopen

.qtx.cov.instrumentLib:{[lib]
 fns:.qtx.cov.nsFuncs lib;
 {[sym]
  if[sym=`.import.loadFile;:()];
  cur:@[get;sym;{::}];
  if[not type[cur] in 100 104h;:()];
  if[(.Q.s1 cur) like "*.qtx.cov.hit*";:()];
  if[not sym in key .qtx.cov.orig;
   .qtx.cov.orig[sym]:cur;
   .qtx.cov.added,:sym;
   ];
  if[not sym in key .qtx.cov.hits;.qtx.cov.hits[sym]:0j];
  .qtx.cov.wrapped[sym]:1b;
  w:@[.qtx.cov.wrapFn[sym];cur;{[orig;err] orig}[cur]];
  .[set;(sym;w);{()}];
  }@'fns;
 fns
 }

.qtx.cov.start:{[libs]
 libs:distinct (),libs;
 if[.qtx.cov.running;
  .qtx.cov.stack,:enlist `hits`activeLibs`hStart`added!(.qtx.cov.hits;.qtx.cov.activeLibs;.qtx.cov.hStart;.qtx.cov.added);
  ];
 .qtx.cov.hits:(`#())!0#0j;
 .qtx.cov.activeLibs:libs;
 .qtx.cov.hStart:count .bt.history;
 .qtx.cov.added:`#();
 {[lib] if[()~key `$".",string lib;@[.import.require;lib;{()}]];}@'libs;
 .qtx.cov.instrumentLib@'libs;
 if[not .qtx.cov.running;
  .qtx.cov.origLoadFile:.import.loadFile;
  .import.loadFile:{[x]
   if[`import in .qtx.cov.activeLibs;.qtx.cov.hit `.import.loadFile];
   res:.qtx.cov.origLoadFile x;
   if[.qtx.cov.running;.qtx.cov.instrumentLib@'.qtx.cov.activeLibs];
   res
   };
  .qtx.cov.running:1b;
  ];
 }

d).qtx.cov.start
 Begin coverage instrumentation for one or more library symbols (re-entrant)
 q) .qtx.cov.start`datetime

.qtx.cov.stop:{
 {[sym]
  if[sym in key .qtx.cov.orig;
   .[set;(sym;.qtx.cov.orig sym);{()}];
   .qtx.cov.orig:(enlist sym) _ .qtx.cov.orig;
   .qtx.cov.wrapped:(enlist sym) _ .qtx.cov.wrapped;
   ];
  }@'distinct .qtx.cov.added;
 .qtx.cov.added:`#();
 if[0<count .qtx.cov.stack;
  prevState:last .qtx.cov.stack;
  .qtx.cov.stack:-1_.qtx.cov.stack;
  .qtx.cov.hits:prevState`hits;
  .qtx.cov.activeLibs:prevState`activeLibs;
  .qtx.cov.hStart:prevState`hStart;
  .qtx.cov.added:prevState`added;
  :();
  ];
 if[.qtx.cov.running;
  .qtx.cov.running:0b;
  if[not (::)~.qtx.cov.origLoadFile;.import.loadFile:.qtx.cov.origLoadFile];
  .qtx.cov.origLoadFile:(::);
  ];
 {[sym] .[set;(sym;.qtx.cov.orig sym);{()}]; }@'(key .qtx.cov.orig) except `;
 .qtx.cov.orig:(1#`)!enlist(::);
 .qtx.cov.wrapped:(`#())!0#0b;
 }

d).qtx.cov.stop
 Restore all instrumented functions and .import.loadFile to their original definitions
 q) .qtx.cov.stop[]

.qtx.cov.report:{[libs]
 libs:distinct (),libs;
 fired:distinct exec action from (.qtx.cov.hStart _ .bt.history);
 raze {[fired;lib]
  fns:.qtx.cov.nsFuncs lib;
  fnHit:sum 0<0^.qtx.cov.hits fns;
  fnTot:count fns;
  fnPct:$[0=fnTot;100f;0.01*floor 10000*fnHit%fnTot];
  bts:.qtx.cov.btBehaviours lib;
  btHit:sum bts in fired;
  btTot:count bts;
  btPct:$[0=btTot;100f;0.01*floor 10000*btHit%btTot];
  uncFns:fns where 0=0^.qtx.cov.hits fns;
  uncBts:bts where not bts in fired;
  enlist `lib`fn_total`fn_hit`fn_pct`bt_total`bt_hit`bt_pct`uncovered!(lib;fnTot;fnHit;fnPct;btTot;btHit;btPct;uncFns,uncBts)
  }[fired]@'libs
 }

d).qtx.cov.report
 Build per-module function and behaviour coverage summary table
 q) .qtx.cov.report`datetime

.qtx.cov.run:{[libs;con]
 libs:distinct (),libs;
 .qtx.cov.start libs;
 execRes:@[{`ok`res!(1b;.qtx.execute x)};con;{`ok`err!(0b;`$x)}];
 rep:$[execRes`ok;.qtx.cov.report libs;()];
 .qtx.cov.stop[];
 if[not execRes`ok;'execRes`err];
 `res`coverage!(execRes`res;rep)
 }

d).qtx.cov.run
 Instrument libs, execute test suite table con, restore originals, and return results plus coverage report
 q) .qtx.cov.run[`datetime;select from .qtx.con where lib=`datetime]
