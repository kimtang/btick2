
d)lib %btick2%/qlib/pm2/pm2.q
 Plant process manager (info, start, stop, restart, sbl, schema updates) delegating OS process listing/spawning/killing to pm3 across Windows and Linux/macOS.
 q) .import.require `pm2

.import.require`pm3;

.pm2.summary:{ `addSchemaToFile`addSchemaToProc`removeSchemaFromFile`startcmd`killcmd`addAlive }

d).pm2.summary
 Return the list of public functions provided by pm2
 q) .pm2.summary[]

.pm2.addSchemaToFile:{[arg;env;tname;schema]
 if[not 10=abs type schema`column;schema:update column:"," sv string column from schema];
 jobj:.j.k "c"$read1 arg`jfile;
 a:((1#`)!1#{}),jobj . env,`schema;
 a[tname]:schema;
 jobj[env;`schema]:` _ a;
 (arg`jfile) 1: .j.j jobj
 }

d).pm2.addSchemaToFile
 Persist a table schema definition into the plant JSON file under env.schema.tname
 q) .pm2.addSchemaToFile[arg;`admin;`orderbook;select column:`time`sym`prx,tipe:"psf" from ([])]

.pm2.addSchemaToProc:{[arg;env;tname0;schema]
 .pm2.addSchemaToFile[arg;env;tname0;schema];
 arg[`jobj]:.j.k "c"$read1 arg`jfile;
 process:.plant.process arg;
 schema1:.plant.schema arg;
 schema2:first select from schema1 where tname=tname0;
 process:select from process where luid in raze schema2`tick`rdb`replay;
 .remote.add p:select uid,host,port,user:`,passwd:count[i]#enlist"",luid from process;
 .remote.query[;(".bt.action";`.tick.add.schema;schema2)]@'(p:exec luid!uid from p) schema2`tick;
 .remote.query[;(".bt.action";`.tick.add.schema;schema2)]@'p schema2`rdb;
 .remote.query[;(".bt.action";`.tick.add.schema;schema2)]@'p schema2`replay;
 }

.pm2.removeSchemaFromFile:{[arg;env;tname]
 jobj:.j.k "c"$read1 arg`jfile;
 a:jobj . env,`schema;
 a:tname _ a;
 jobj[env;`schema]:a;
 (arg`jfile) 1: .j.j jobj
 }

d).pm2.removeSchemaFromFile
 Remove a table schema definition from the plant JSON file under env.schema
 q) .pm2.removeSchemaFromFile[arg;`admin;`orderbook]

.pm2.startcmd0:()!()
.pm2.startcmd0["w"]:{[process] .bt.print["start \"%uid%\" q action.q -json %json% -repo %repo% -plant %plant% -env %env% -proc %proc% -p %port%"]@'process }
.pm2.startcmd0["l"]:{[process] .bt.print["nohup q action.q -json %json% -repo %repo% -plant %plant% -env %env% -proc %proc% -p %port% </dev/null >/dev/null 2>&1 &"]@'process }
.pm2.startcmd0["m"]:.pm2.startcmd0["l"]
.pm2.startcmd:{[process] .pm2.startcmd0[$[.self.os in key .pm2.startcmd0;.self.os;"l"]] process }

d).pm2.startcmd
 Generate OS-specific start command strings for each row of a process table
 q) .pm2.startcmd process

.pm2.killcmd0:()!()
.pm2.killcmd0["w"]:{[process] .bt.print["taskkill /pid %zi% /f"]@'process }
.pm2.killcmd0["l"]:{[process] .bt.print["kill -9 %zi%"]@'process }
.pm2.killcmd0["m"]:.pm2.killcmd0["l"]
.pm2.killcmd:{[process] .pm2.killcmd0[$[.self.os in key .pm2.killcmd0;.self.os;"l"]] process }

d).pm2.killcmd
 Generate OS-specific kill command strings for each row of a process table
 q) .pm2.killcmd process

.pm2.addAlive:{[process]
 if[0=count process;:update zi:0#0ni,alive:0#0b,time:0#0np from process];
 allPids:`uid`zi`time#/:exec get@'pm2File from process where {x~key x}@'pm2File;
 if[0=count allPids;allPids:flip`uid`zi`time!"sip"$\:()];
 livePids:exec "i"$pid from .pm3.summary[];
 allPids:update alive:zi in livePids from allPids;
 update alive:0b^alive, zi:?[0b^alive;zi;0ni] from process lj 1!allPids
 }

d).pm2.addAlive
 Annotate a plant process table with live PID, alive boolean, and start time using pm3.summary
 q) .pm2.addAlive process

.pm2.spawnProc:{[p]
 .pm3.start[p`uid;"action.q";enlist[`p]!enlist p`port;`json`repo`plant`env`proc!(p`json;p`repo;p`plant;p`env;p`proc)]
 }

.pm2.printStatus:{[process;extra]
 if[0=count process;:-1 "No matching processes."];
 hdr:$[0=count extra;
  .bt.print["\njson=%json% | repo=%repo% | plant=%plant%\n"] process 0;
  .bt.print["\njson=%json% | repo=%repo% | plant=%plant% | ind=%ind%\n"] extra,process 0];
 1 hdr;
 1 .Q.s select env,proc,pid:zi,cmd:.bt.print["q pm2.q -json %json% -repo %repo% -plant %plant% -env %env% info %proc%"]@'process,port,luptime:"z"$time from process where (host=.z.h) or host=`localhost;
 }

.bt.add[`;`.pm2.action]{[allData]
 process:.plant.process allData;
 process:update cmd:.pm2.startcmd process from process;
 .bt.md[`process] process
 }

.bt.addIff[`.pm2.info]{[cmd] cmd = `info}
.bt.add[`.pm2.action;`.pm2.info]{[allData;process;proc0]
 process:.pm2.addAlive process;
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 .pm2.printStatus[process;()!()];
 .bt.md[`process] process
 }

.bt.addIff[`.pm2.start]{[cmd] cmd = `start}
.bt.add[`.pm2.action`.pm2.restart;`.pm2.start]{[allData;process;proc0]
 process:.pm2.addAlive process;
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 .pm2.spawnProc each select from process where not alive;
 process:.pm2.addAlive process;
 `process`ind!(process;0)
 }

.bt.addIff[`.pm2.start.check]{[ind;process] (not all process`alive) and ind<10}
.bt.addDelay[`.pm2.start.check]{`time`tipe!(00:00:01;`in)}

.bt.add[`.pm2.start`.pm2.start.check;`.pm2.start.check]{[process;ind]
 process:.pm2.addAlive process;
 `process`ind!(process;ind+1)
 }

.bt.add[`.pm2.start.check;`.pm2.start.check.output]{[process;ind]
 .pm2.printStatus[process;.bt.md[`ind] ind];
 }

.bt.addIff[`.pm2.stop]{[cmd] cmd = `stop}
.bt.add[`.pm2.action;`.pm2.stop]{[allData;process;proc0]
 process:.pm2.addAlive process;
 process:select from process where alive;
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 .pm3.kill exec "j"$zi from process where not null zi;
 process:.pm2.addAlive process;
 .pm2.printStatus[process;()!()];
 .bt.md[`process] process
 }

.bt.addIff[`.pm2.restart]{[cmd] cmd = `restart}
.bt.add[`.pm2.action;`.pm2.restart]{[allData;process;proc0]
 process:.pm2.addAlive process;
 process:select from process where alive;
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 .pm3.kill exec "j"$zi from process where not null zi;
 .bt.md[`cmd]`start
 }

.bt.addIff[`.pm2.sbl]{[cmd] cmd = `sbl}
.bt.add[`.pm2.action;`.pm2.sbl]{}

.bt.addIff[`.pm2.sbl.screen]{[allData] not `path in key allData }
.bt.add[`.pm2.sbl;`.pm2.sbl.screen]{[allData;process;proc0]
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 1@'.bt.print["/ %luid%:%host%:%port%::\n"]@'update host:`localhost from process
 }

.bt.addIff[`.pm2.sbl.path]{[allData] `path in key allData }
.bt.add[`.pm2.sbl;`.pm2.sbl.path]{[allData;process;proc0;path]
 if[not null allData`env;process:select from process where env=allData`env];
 process:select from process where (proc like string[proc0]) or proc0=`all;
 (.Q.dd[hsym path;`cfg`system.sbl]) 0: .bt.print["/ %luid%:%host%:%port%::"]@'update host:`localhost from process
 }

.bt.add[`.import.init;`.pm2.init]{
 default:`repo`plant!``;
 if[99h=type .import.config;
  if[`pm2 in key .import.config;
   .pm2.config:.import.config`pm2;
   if[(99h=type .pm2.config) and `default in key .pm2.config;default:default,.pm2.config`default];
   ];
  ];
 .pm2.parseArg1:
  .util.arg
  .util.optArg0[`json;`;`]
  .util.optArg0[`repo;`;default`repo]
  .util.optArg0[`plant;`;default`plant]
  .util.optArg0[`env;`;`]
  .util.posArg0[`cmd;`;`info]
  .util.posArg0[`proc;`;`all]@;
 }
