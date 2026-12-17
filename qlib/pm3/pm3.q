
d)lib %btick2%/qlib/pm3/pm3.q
 Lightweight cross-platform q process manager (spawn, list, kill) used by compute, pm2, tp, and qtx worker pools.
 q) .import.require `pm3

.pm3.fmtArg:{[k;v]
 ks:$[10h=type k;k;string k];
 vs0:$[10h=type v;v;string v];
 .bt.print["-%k% %v%"] `k`v!(ks;vs0)
 }

d).pm3.fmtArg
 Format a single CLI flag-value pair as "-key val" without kdb+ type suffixes
 q) .pm3.fmtArg[`mainPort;9000i]

.pm3.fmtArgs:{[d]
 if[any d~/:(`;::);:""];
 if[not 99h=type d;:""];
 d:((key d) except `)#d;
 if[0=count d;:""];
 " " sv .pm3.fmtArg'[key d;value d]
 }

d).pm3.fmtArgs
 Format a dictionary of CLI flags into a space-separated argument string
 q) .pm3.fmtArgs `p`id!(9000;`w1)

.pm3.parseWinCsv:{[lines]
 if[2>count lines;:flip`pid`name`cmd!"js*"$\:()];
 `pid`name`cmd xcol ("js*";", ") 0: lines
 }

.pm3.parsePs:{[lines]
 if[0=count lines;:flip`pid`name`cmd!"js*"$\:()];
 rows:{[line]
  s:trim line;
  if[0=count s;:()];
  p1:s?" ";
  pid:"J"$p1#s;
  if[null pid;:()];
  rest:trim p1 _ s;
  p2:rest?" ";
  name:`$p2#rest;
  cmd:trim p2 _ rest;
  enlist `pid`name`cmd!(pid;name;cmd)
  }@'lines;
 r:raze rows;
 if[0=count r;:flip`pid`name`cmd!"js*"$\:()];
 r
 }

.pm3.init:{
 if[`randomSeed in key `.util;.util.randomSeed[]];
 .pm3.id:`$.bt.print["pm3_%0_%1"] (.z.i;"j"$.z.P);
 }

d).pm3.init
 Initialize unique .pm3.id for tracking child q processes spawned by this session
 q) .pm3.init[]

if["w"~.self.os;.import.module"%btick2%/qlib/pm3/pm3_win.q"];
if[.self.os in "lm";.import.module"%btick2%/qlib/pm3/pm3_lin.q"];

.pm3.init[]
