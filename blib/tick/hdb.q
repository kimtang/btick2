
d)lib %btick2%/blib/tick/hdb.q
 HDB loader behaviour plugin: loads or reloads the on-disk HDB at startup and upon .hdb.reload or .replay.eod notifications.
 q) .import.require `tick.hdb

.tick.hdb.summary:{
 `hdb`env`partition`cwd`reloadCnt`lastReload`tables!(
  $[`hdbDir in key `.tick;.tick.hdbDir;""];
  $[`env in key `.tick;.tick.env;`];
  $[`partition in key `.tick;.tick.partition;`date];
  $[`cwd in key `.tick;.tick.cwd;""];
  $[`reloadCnt in key `.tick;.tick.reloadCnt;0j];
  $[`lastReload in key `.tick;.tick.lastReload;0np];
  tables[]
  )
 }

d).tick.hdb.summary
 Return HDB loader status summary (hdb path, env, partition domain, cwd, reloadCnt, lastReload, loaded tables)
 q) .tick.hdb.summary[]

.bt.add[`.action.init;`.tick.hdb.init]{[process;proc0;schema]
 .tick.hdbDir:.bt.print["%dataDir%/%env%/hdb"] proc0;
 .tick.cwd:"";
 .tick.env:proc0`env;
 .tick.partition:$[`partition in key proc0;proc0`partition;`date];
 .tick.reloadCnt:0j;
 .tick.lastReload:0np;
 .tick.replay:exec luid from process where `tick.replay in/:lib, env=proc0`env;
 }

.bt.addIff[`.tick.loadHdb]{ if[not all `hdbDir`cwd in key `.tick;:0b]; not ()~key hsym `$ $[.tick.cwd~"";.tick.hdbDir;"."] }

.bt.add[`.tick.hdb.init`.hdb.reload`.replay.eod;`.tick.loadHdb]{
 dbpath:$[.tick.cwd~"";.tick.hdbDir;"."];
 @[system;"l ",dbpath;{[p;e] .bt.stdOut0[`error;`tick] .bt.print["hdb reload failed for '%0': %1"] (p;e); 'e}[dbpath]];
 .tick.cwd:.tick.hdbDir;
 .tick.reloadCnt+:1j;
 .tick.lastReload:.z.P;
 }

.bt.addIff[`.hdb.reload]{[payload]
 if[not `env in key `.tick;:0b];
 p:$[98h=type payload;payload;99h=type payload;enlist payload;raze payload];
 if[98h=type p;
  if[not `env in cols p;:0b];
  :.tick.env in p`env
  ];
 if[not 99h=type p;:0b];
 if[not `env in key p;:0b];
 .tick.env=p`env
 }
.bt.add[`;`.hdb.reload]{[payload]
 rows:$[98h=type payload;{x} each payload;99h=type payload;enlist payload;0h=type payload;raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each payload;()];
 {[r]
  if[99h=type r;
   if[all `env`action`tname in key r;
    if[(.tick.env=r`env) and r[`action] in `drop`convertStorage;
     tn:r`tname;
     if[(-11h=type tn) and tn in key `.;![`.;();0b;enlist tn]];
     ];
    ];
   ];
  } each rows;
 }

.bt.addIff[`.replay.eod]{[payload]
 if[not `replay in key `.tick;:0b];
 p:$[98h=type payload;payload;99h=type payload;enlist payload;raze payload];
 if[98h=type p;
  if[`luid in cols p;if[any .tick.replay in p`luid;:1b]];
  if[`env in cols p;if[`env in key `.tick;:.tick.env in p`env]];
  :0b
  ];
 if[not 99h=type p;:0b];
 if[`luid in key p;if[any .tick.replay in p`luid;:1b]];
 if[`env in key p;if[`env in key `.tick;:.tick.env=p`env]];
 0b
 }
.bt.add[`;`.replay.eod]{[allData]}
