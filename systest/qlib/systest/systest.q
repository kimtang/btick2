
.import.require`plant`pm2;

d)lib %systest%/qlib/systest/systest.q
 Reusable multi-process system-test harness: starts/stops/restarts real plant processes via pm2, polls IPC readiness & assertions with timeout, and checks all processes for runtime errors.
 q) .import.require `systest

.systest.summary:{ `loadPlant`startPlant`stopPlant`stopProc`startProc`waitIpc`waitAllIpc`waitUntil`closeHdls`checkNoErrors }

d).systest.summary
 Return the list of public helper functions in systest
 q) .systest.summary[]

.systest.sleepMs:{[ms]
 t:.z.P + `timespan$ms * 1000000j;
 while[.z.P < t;];
 }

.systest.loadPlant:{[plantName]
 sRoot:.self.btick2,"/systest";
 cfgPath:`$sRoot,"/systest.json";
 arg:`json`repo`plant`root`env`cmd`proc`jobj!(cfgPath;`systest;plantName;`$sRoot;`;`info;`all;()!());
 arg[`jfile]:`$.bt.print[":%root%/plant/%plant%.json"] arg;
 arg[`jobj]:.plant.load arg;
 proc:.plant.process arg;
 `arg`process`dataDir!(arg;proc;sRoot,"/data/",string plantName)
 }

d).systest.loadPlant
 Load a systest plant definition by name (e.g. `test_bus) and return context dict (`arg`process`dataDir)
 q) .systest.loadPlant `test_bus

.systest.startPlant:{[ctx]
 .bt.action[`.pm2.action] ctx[`arg],`cmd`proc`env!(`start;`all;`);
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.pm2.start.check~/:{[a] @[{x 0};a;`]} each arg;
 }

d).systest.startPlant
 Start all processes defined in a systest plant context via pm2
 q) .systest.startPlant ctx

.systest.stopPlant:{[ctx]
 @[.bt.action[`.pm2.action];ctx[`arg],`cmd`proc`env!(`stop;`all;`);{()}];
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.pm2.start.check~/:{[a] @[{x 0};a;`]} each arg;
 }

d).systest.stopPlant
 Stop all processes in a systest plant context via pm2
 q) .systest.stopPlant ctx

.systest.stopProc:{[ctx;env0;proc0]
 .bt.action[`.pm2.action] ctx[`arg],`cmd`env`proc!(`stop;env0;proc0);
 }

d).systest.stopProc
 Stop a single process (env, proc) in a systest plant context via pm2
 q) .systest.stopProc[ctx;`ex1;`client2]

.systest.startProc:{[ctx;env0;proc0]
 .bt.action[`.pm2.action] ctx[`arg],`cmd`env`proc!(`start;env0;proc0);
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.pm2.start.check~/:{[a] @[{x 0};a;`]} each arg;
 }

d).systest.startProc
 Start a single process (env, proc) in a systest plant context via pm2
 q) .systest.startProc[ctx;`ex1;`client2]

.systest.waitUntil:{[fn;timeoutSec]
 deadline:.z.P + `timespan$timeoutSec * 1000000000j;
 ok:0b;
 while[(not ok) and .z.P < deadline;
  ok:@[{1b~x[]};fn;0b];
  if[not ok;.systest.sleepMs 200];
  ];
 ok
 }

d).systest.waitUntil
 Poll a zero-arg predicate fn[] every 200ms until it returns 1b or timeoutSec elapses
 q) .systest.waitUntil[{1b};5]

.systest.waitIpc:{[host;port;timeoutSec]
 hp:`$.bt.print[":%0:%1"] (host;port);
 deadline:.z.P + `timespan$timeoutSec * 1000000000j;
 h:0ni;
 while[(null h) and .z.P < deadline;
  h:@[hopen;(hp;500);0ni];
  if[null h;.systest.sleepMs 200];
  ];
 h
 }

d).systest.waitIpc
 Poll hopen until a process is accepting IPC connections on host:port or timeoutSec elapses
 q) .systest.waitIpc[`localhost;46001;10]

.systest.waitAllIpc:{[ctx;timeoutSec]
 p:ctx`process;
 hs:{[t;row] .systest.waitIpc[row`host;row`port;t]}[timeoutSec;] each p;
 (p`luid)!hs
 }

d).systest.waitAllIpc
 Open IPC handles to every process in ctx`process, returning a dict of luid!hdl
 q) .systest.waitAllIpc[ctx;15]

.systest.closeHdls:{[hdls]
 if[not 99h=type hdls;:()];
 {@[hclose;x;{()}]} each value hdls;
 }

d).systest.closeHdls
 Safely close all handles in a luid!hdl dictionary
 q) .systest.closeHdls hdls

.systest.checkNoErrors:{[hdls]
 errs:{[l;h]
  if[null h;:`luid`btErr`modErr!(l;-1;-1)];
  be:@[{x "count select from .bt.history where (not null error) or mode=`catch"};h;-1];
  me:@[{x "count select from .import.module0.con where not null error"};h;-1];
  `luid`btErr`modErr!(l;be;me)
  }'[key hdls;value hdls];
 select from errs where (btErr<>0) or modErr<>0
 }

d).systest.checkNoErrors
 Query every connected plant process for .bt.history errors/catches and .import.module0.con load errors, returning any offending rows
 q) .systest.checkNoErrors hdls
