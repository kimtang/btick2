
d)lib %btick2%/blib/tick/gw.q
 Gateway behaviour plugin: connects to env rdb (tick.sub) and hdb (tick.hdb) backends via hopen, exposing .tick.gw.query (with round-robin & failover across hdb instances) and generic .tick.gw.select across `date/`month/`year/`int partitioned hdb and live rdb.
 q) .import.require `tick.gw

.import.require`tick`hopen`dbmaint;

.tick.gw.con:1!flip`uid`luid`role`host`port`user`passwd`hdl!(`$();`$();`$();`$();0#0j;`$();();0#0ni)
.tick.gw.rr:0j
.tick.gw.partition:`date

.tick.gw.summary:{ .tick.gw.con }

d).tick.gw.summary
 Return the gateway backend connection table (.tick.gw.con)
 q) .tick.gw.summary[]

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.action.init;`.tick.gw.init]{[process;proc0]
 rdbs:select uid,luid,role:`rdb,host,port,user:proc0`uid,passwd:count[i]#enlist"",hdl:0ni from process where `tick.sub in/:lib, env=proc0`env;
 hdbs:select uid,luid,role:`hdb,host,port,user:proc0`uid,passwd:count[i]#enlist"",hdl:0ni from process where `tick.hdb in/:lib, env=proc0`env;
 .tick.gw.con:1!rdbs,hdbs;
 .tick.gw.rr:0j;
 .tick.gw.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .tick.gw.partition;.tick.gw.partition:`date];
 if[0<count .tick.gw.con;.hopen.add@'0!select uid,host,port,user,passwd from .tick.gw.con];
 .bt.md[`gw] .tick.gw.con
 }

.bt.addIff[`.tick.gw.success]{[result]
 if[not `gw in key `.tick;:0b];
 if[not `con in key `.tick.gw;:0b];
 0<count select from result where uid in exec uid from .tick.gw.con
 }
.bt.add[`.hopen.success;`.tick.gw.success]{[result]
 r:select uid,hdl from result where uid in exec uid from .tick.gw.con;
 `.tick.gw.con upsert 1!r;
 .bt.md[`gw] r
 }

.bt.add[`.hopen.pc;`.tick.gw.pc]{[zw]
 if[not `gw in key `.tick;:()];
 if[not `con in key `.tick.gw;:()];
 update hdl:0ni from `.tick.gw.con where hdl=zw;
 }

.tick.gw.unenum:{[tbl]
 if[99h=type tbl;if[98h=type key tbl;tbl:0!tbl]];
 if[(not 98h=type tbl) or 0=count tbl;:tbl];
 flip cols[tbl]!{
  $[(20h<=type x) and type[x]<77h;value x;
    (0h=type x) and 0<count x;{$[(20h<=type x) and type[x]<77h;value x;x]} each x;
    x]
  } each value flip tbl
 }

.tick.gw.pickHdl:{[hdls]
 n:count hdls;
 if[0=n;:0ni];
 if[1=n;:first hdls];
 idx:.tick.gw.rr mod n;
 .tick.gw.rr+:1j;
 hdls idx
 }

.tick.gw.rotateHdls:{[hdls]
 n:count hdls;
 if[n<=1;:hdls];
 idx:.tick.gw.rr mod n;
 .tick.gw.rr+:1j;
 idx rotate hdls
 }

.tick.gw.isAlive:{[h]
 if[null h;:0b];
 (0i=h) or h in key .z.W
 }

.tick.gw.query:{[target;expr]
 m:select from .tick.gw.con where (not null hdl), (role=target) or (luid=target) or uid=target;
 if[0=count m;
  .bt.stdOut0[`error;`tick] .bt.print["gateway backend '%0' not connected"] enlist target;
  '`.tick.gw.unavailable
  ];
 hdls:.tick.gw.rotateHdls exec hdl from m;
 alive:hdls where .tick.gw.isAlive each hdls;
 if[0=count alive;
  dead:hdls where not .tick.gw.isAlive each hdls;
  if[0<count dead;update hdl:0ni from `.tick.gw.con where hdl in dead];
  .bt.stdOut0[`error;`tick] .bt.print["gateway backend '%0' not connected"] enlist target;
  '`.tick.gw.unavailable
  ];
 (first alive) expr
 }

d).tick.gw.query
 Execute a q expression on a connected gateway backend resolved by role (`rdb/`hdb, round-robin with live-handle failover), luid, or uid
 q) .tick.gw.query[`rdb;"count trade"]

.tick.gw.hdbExec:{[hdls;tname;pcol;sp;ep]
 res:();
 i:0;
 while[(i<count hdls) and not 98h=type res;
  h:hdls i;
  if[.tick.gw.isAlive h;
   q1:.[{[h;t;pc;sd;ed] h ({[t;pc;sd;ed]
     if[not t in tables[];:()];
     isPart:1b~.Q.qp get t;
     if[isPart and (null sd) or null ed;:()];
     r:$[isPart;0!?[t;enlist(within;pc;(sd;ed));0b;()];0!select from t];
     if[0=count r;:r];
     flip cols[r]!{$[(20h<=type x) and type[x]<77h;value x;(0h=type x) and 0<count x;{$[(20h<=type x) and type[x]<77h;value x;x]} each x;x]} each value flip r
     };t;pc;sd;ed)};(h;tname;pcol;sp;ep);{()}];
   if[98h=type q1;res:q1];
   ];
  i+:1;
  ];
 res
 }

.tick.gw.isBlankPart:{[x] ((::)~x) or (-11h=type x) and null x }

.tick.gw.select:{[tname;startPart;endPart]
 if[10h=type tname;tname:`$tname];
 if[(not -11h=type tname) or null tname;'`.tick.gw.invalid_table];
 pcol:.tick.gw.partition;
 unpart:(.tick.gw.isBlankPart startPart) and .tick.gw.isBlankPart endPart;
 sp:`; ep:`;
 if[not unpart;
  s0:@[{`ok`v!(1b;.dbmaint.part.cast[x;y])}[pcol];startPart;{`ok`v!(0b;`)}];
  e0:@[{`ok`v!(1b;.dbmaint.part.cast[x;y])}[pcol];endPart;{`ok`v!(0b;`)}];
  if[(not s0`ok) or not e0`ok;'`.tick.gw.invalid_partition];
  sp:s0`v; ep:e0`v;
  if[sp>ep;:()];
  ];
 hRes:(); rRes:();
 hdbRows:select from .tick.gw.con where role=`hdb, not null hdl;
 if[0<count hdbRows;
  hRes:.tick.gw.hdbExec[.tick.gw.rotateHdls exec hdl from hdbRows;tname;pcol;sp;ep];
  ];
 rdbRows:select from .tick.gw.con where role=`rdb, not null hdl;
 cur:.dbmaint.part.today pcol;
 wantRdb:$[unpart;1b;not null cur;cur within (sp;ep);0b];
 addPcol:$[unpart;0b;98h=type hRes;pcol in cols hRes;1b];
 if[(0<count rdbRows) and wantRdb;
  hdls:.tick.gw.rotateHdls exec hdl from rdbRows;
  i:0;
  while[(i<count hdls) and not 98h=type rRes;
   h:hdls i;
   if[.tick.gw.isAlive h;
    q2:.[{[h;t;pc;cv;ap] h ({[t;pc;cv;ap] if[not t in tables[];:()]; r:0!get t; $[ap;(enlist pc) xcols ![r;();0b;(enlist pc)!enlist cv];r]};t;pc;cv;ap)};(h;tname;pcol;cur;addPcol);{()}];
    if[98h=type q2;rRes:q2];
    ];
   i+:1;
   ];
  ];
 if[(98h=type hRes) and 98h=type rRes;
  if[0=count hRes;:rRes];
  if[0=count rRes;:hRes];
  :hRes uj rRes
  ];
 if[98h=type hRes;:hRes];
 if[98h=type rRes;:rRes];
 ()
 }

d).tick.gw.select
 Query a table across connected hdb (historical, round-robin with failover) and rdb (today) backends for a generic partition range (`date/`month/`year/`int) or unpartitioned (`splay/`flat, pass startPart:` and endPart:`), un-enumerating hdb symbols and merging results
 q) .tick.gw.select[`trade;.z.D-1;.z.D]
