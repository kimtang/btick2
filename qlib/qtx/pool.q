
d)lib %btick2%/qlib/qtx/pool.q
 Persistent worker-pool runner for qtx powered by qlib/compute and qlib/pm3.
 q).import.module`qtx.pool
 q).import.module"%btick2%/qlib/qtx/pool.q"

.import.require`qtx;

.qtx.pool.active:0b
.qtx.pool.expected:0j
.qtx.pool.done:0j
.qtx.pool.results:()
.qtx.pool.deadline:0np
.qtx.pool.arg0:()!()
.qtx.pool.exitOnDone:1b

.qtx.pool.filterCon:{[con;tag0;auid0]
 if[0=count con;:0#con];
 select from con where
  ((`all in tag0)  or tag  in tag0),
  ((`all in auid0) or (auid in auid0) or uid in auid0)
 }

.qtx.pool.execFile:{[job]
 oldCwd:.qtx.getCwd[];
 res:@[{[job]
  .qtx.autoRun:0b;
  .qtx.updateData:job`updateData;
  .qtx.reset[];
  .qtx.module0 enlist job`row;
  con:.qtx.pool.filterCon[.qtx.con;job`tag;job`auid];
  covTbl:();
  r:$[job`coverage;
    [
     .import.require`qtx.coverage;
     libs:distinct exec lib from con;
     rc:.qtx.cov.run[libs;con];
     covTbl:rc`coverage;
     rc`res
    ];
    .qtx.execute con
    ];
  sm:$[0<count r;0!.qtx.rsummary0 r lj 1!0!con;()];
  fl:.qtx.failures0[r;con];
  le:select repo,root,lib,file,error,fullPath from .qtx.loadErrors;
  ok:(0=count fl) and 0=count le;
  `ok`val!(1b;`row`summary`failures`loadErrors`coverage`ok!(job`row;sm;fl;le;covTbl;ok))
  };job;{`ok`err!(0b;`$x)}];
 .qtx.setCwd oldCwd;
 if[not res`ok;'res`err];
 res`val
 }

d).qtx.pool.execFile
 Execute a single test file job inside a worker process and return structured results
 q) .qtx.pool.execFile `row`tag`auid`updateData`coverage!(row;enlist`all;enlist`all;0b;0b)

.qtx.pool.bindPort:{
 if[0<system"p";:system"p"];
 p:20000 + ("j"$.z.i + "j"$.z.P) mod 25000;
 i:0;
 while[(0=system"p") and i<50;
  @[{system .bt.print["p %0"] x};p+i;{()}];
  i+:1;
  ];
 if[0=system"p";'`qtx.pool.noPort];
 system"p"
 }

d).qtx.pool.bindPort
 Bind an ephemeral listening port on the coordinator if none is open
 q) .qtx.pool.bindPort[]

.qtx.pool.onResult:{[arg1]
 if[not .qtx.pool.active;:()];
 .qtx.pool.done+:1j;
 .qtx.pool.results,:enlist arg1;
 if[.qtx.pool.done >= .qtx.pool.expected;
  .qtx.pool.finish[0b];
  ];
 }

.qtx.pool.finish:{[timedOut]
 if[not .qtx.pool.active;:()];
 .qtx.pool.active:0b;
 @[.compute.stop;::;{()}];
 resList:.qtx.pool.results;
 summaryRows:raze {[entry]
  if[not null entry`error;
   -1 .bt.print["\n--- [worker] ERROR: %0 ---"] enlist string entry`error;
   :enlist `repo`root`lib`file`pass`error!(`;`;`;`;0b;entry`error)
   ];
  p:entry`result;
  row:p`row;
  -1 .bt.print["\n--- [worker] %repo%/%root%/%lib%/%file% ---"] row;
  if[0<count p`summary;-1 .Q.s2 p`summary];
  if[0<count p`loadErrors;
   -1 "=== LOAD ERRORS ===";
   -1 .Q.s2 p`loadErrors;
   ];
  if[0<count p`failures;
   -1 "=== FAILURES ===";
   -1 .Q.s2 p`failures;
   ];
  if[0<count p`coverage;
   -1 "=== COVERAGE ===";
   -1 .Q.s2 p`coverage;
   ];
  enlist `repo`root`lib`file`pass`error!(row`repo;row`root;row`lib;row`file;p`ok;`)
  }@'resList;
 if[0<count summaryRows;
  summaryRows:`repo`root`lib`file xasc summaryRows;
  -1 "\n=== WORKER POOL SUMMARY ===";
  -1 .Q.s2 summaryRows;
  ];
 if[timedOut;
  -1 .bt.print["\n=== WORKER POOL TIMEOUT (%done%/%expected% completed) ==="] `done`expected!(.qtx.pool.done;.qtx.pool.expected);
  ];
 allOk:(not timedOut) and (.qtx.pool.done = .qtx.pool.expected) and (0<count summaryRows) and all summaryRows`pass;
 .qtx.exitCode:$[allOk;0i;1i];
 if[.qtx.pool.exitOnDone;exit .qtx.exitCode];
 }

.bt.addIff[`.qtx.pool.watchdog]{.qtx.pool.active}
.bt.addDelay[`.qtx.pool.watchdog]{`tipe`time!(`in;00:00:00.250)}
.bt.add[`.qtx.pool.start`.qtx.pool.watchdog;`.qtx.pool.watchdog]{
 if[.z.P >= .qtx.pool.deadline;
  .qtx.pool.finish[1b];
  ];
 }

.bt.add[`;`.qtx.pool.start]{}

.qtx.pool.run:{[arg0]
 .import.require`compute;
 files:.qtx.selectFiles arg0;
 if[0=count files;
  -1 "No test files matched the given filter.";
  .qtx.pool.active:0b;
  .qtx.exitCode:$[arg0`allowEmpty;0i;1i];
  if[arg0`exit;exit .qtx.exitCode];
  :()
  ];
 .qtx.pool.bindPort[];
 nWorkers:arg0[`workers] & count files;
 .qtx.pool.active:1b;
 .qtx.pool.expected:count files;
 .qtx.pool.done:0j;
 .qtx.pool.results:();
 .qtx.pool.arg0:arg0;
 .qtx.pool.exitOnDone:arg0`exit;
 timeoutSec:60^arg0`timeout;
 .qtx.pool.deadline:.z.P + "n"$1000000000 * timeoutSec;
 .compute.reset[];
 .compute.start nWorkers;
 jobs:{[arg0;row]
  job:`row`tag`auid`updateData`coverage!(row;arg0`tag;arg0`auid;arg0`updateData;arg0`coverage);
  ({[j] .import.require`qtx.pool; .qtx.pool.execFile j};job)
  }[arg0]@'files;
 .compute.addTask ([]task:jobs;cbk:count[jobs]#enlist .qtx.pool.onResult);
 .bt.action[`.qtx.pool.start]()!();
 }

d).qtx.pool.run
 Execute matching test files concurrently across a persistent qlib/compute + pm3 worker pool
 q) .qtx.pool.run .qtx.arg
