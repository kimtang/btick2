
d)lib %btick2%/qlib/pm3/pm3.q
 Lightweight cross-platform q process manager (spawn, list, kill) used by compute and qtx worker pools.
 q).import.module`pm3
 q).import.module`btick2.pm3
 q).import.module"%btick2%/qlib/pm3/pm3.q"

.pm3.fmtArg:{[k;v]
 ks:$[10h=type k;k;string k];
 vs0:$[10h=type v;v;string v];
 .bt.print["-%k% %v%"] `k`v!(ks;vs0)
 }

.pm3.fmtArgs:{[d]
 if[any d~/:(`;::);:""];
 if[not 99h=type d;:""];
 d:((key d) except `)#d;
 if[0=count d;:""];
 " " sv .pm3.fmtArg'[key d;value d]
 }

.pm3.init:{
 if[`radnomSeed in key `.util;.util.radnomSeed[]];
 if[`randomSeed in key `.util;.util.randomSeed[]];
 .pm3.id:`$.bt.print["pm3_%0_%1"] (.z.i;"j"$.z.P);
 }

d).pm3.init
 Initialize unique .pm3.id for tracking child q processes spawned by this session
 q) .pm3.init[]

if["w"~.self.os;.import.module"%btick2%/qlib/pm3/pm3_win.q"];
if["l"~.self.os;.import.module"%btick2%/qlib/pm3/pm3_lin.q"];

.pm3.init[]
