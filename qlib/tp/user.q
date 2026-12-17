
d)lib %btick2%/qlib/tp/user.q
 Helper client hook to forward interactive t) expressions to a remote tp.main process configured in .import.config.tp.
 q) .import.require `tp.user

.import.require`remote;

.bt.add[`.import.init;`.tp.init]{
 if[not 99h=type .import.config;:()];
 if[not `tp in key .import.config;:()];
 tpCfg:.import.config`tp;
 if[(not 99h=type tpCfg) or not `main in key tpCfg;:()];
 mainCfg:tpCfg`main;
 if[not 99h=type mainCfg;:()];
 .remote.add (`user`passwd!(`;"")),mainCfg,enlist[`uid]!enlist `tp.main;
 }

.t.topic:`qexcel

.t.e:{[x]
 .t.r:0 x;
 .remote.async[`tp.main] (".tp.pub";.t.topic;.t.r);
 .t.r
 }
