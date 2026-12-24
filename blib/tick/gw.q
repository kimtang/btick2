
d)lib %btick2%/blib/tick/gw.q
 Gateway behaviour plugin: connects to env rdb (tick.sub), cdb (tick.cdb), and hdb (tick.hdb) backends via hopen, exposing round-robin .tick.gw.query with live-handle failover, backward-compatible .tick.gw.select, and filter/projection pushdown .tick.gw.selectOpt across 3-tier HDB + CDB + RDB storage.
 q) .import.require `tick.gw

.import.require`tick`hopen`dbmaint;

.tick.gw.con:1!flip`uid`luid`role`host`port`user`passwd`hdl!(`$();`$();`$();`$();0#0j;`$();();0#0ni)
.tick.gw.rr:0j
.tick.gw.partition:`date
.tick.gw.clock:`local

.tick.gw.summary:{ .tick.gw.con }

d).tick.gw.summary
 Return the gateway backend connection table (.tick.gw.con)
 q) .tick.gw.summary[]

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.action.init;`.tick.gw.init]{[process;proc0]
 rdbs:select uid,luid,role:`rdb,host,port,user:proc0`uid,passwd:count[i]#enlist"",hdl:0ni from process where `tick.sub in/:lib, env=proc0`env;
 cdbs:select uid,luid,role:`cdb,host,port,user:proc0`uid,passwd:count[i]#enlist"",hdl:0ni from process where `tick.cdb in/:lib, env=proc0`env;
 hdbs:select uid,luid,role:`hdb,host,port,user:proc0`uid,passwd:count[i]#enlist"",hdl:0ni from process where `tick.hdb in/:lib, env=proc0`env;
 .tick.gw.con:1!rdbs,cdbs,hdbs;
 .tick.gw.rr:0j;
 .tick.gw.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .tick.gw.partition;.tick.gw.partition:`date];
 .tick.gw.clock:.tick.resolveClock proc0;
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
 Execute a q expression on a connected gateway backend resolved by role (`rdb/`cdb/`hdb, round-robin with live-handle failover), luid, or uid
 q) .tick.gw.query[`cdb;"count trade"]

.tick.gw.normWhere:{[w]
 if[(::)~w;:()];
 if[(type[w] in 0 99h) and 0=count w;:()];
 if[99h=type w;
  if[98h=type key w;'`.tick.gw.invalid_where];
  ks:key w;
  if[not 11h=type ks;'`.tick.gw.invalid_where];
  :{[k;v]
   tv:type v;
   if[-11h=tv;:(=;k;enlist v)];
   if[11h=tv;:(in;k;enlist v)];
   if[(tv in 5 6 7 8 9 12 13 14 15 16 17 18 19h) and 2=count v;:(within;k;v)];
   if[10h=tv;:(in;k;enlist enlist v)];
   if[0h=tv;:(in;k;enlist v)];
   if[tv<0;:(=;k;v)];
   (in;k;v)
   }'[ks;value w]
  ];
 if[0h=type w;
  if[(0<count w) and (type[first w] >= 100h);:enlist w];
  :w
  ];
 '`.tick.gw.invalid_where
 }

d).tick.gw.normWhere
 Normalize a filter specification (functional parse-tree list or simple column!val dict) into a kdb+ functional where-clause list
 q) .tick.gw.normWhere `sym`time!(`AAPL;(09:30;16:00))

.tick.gw.stripPartWhere:{[wClauses;pcol]
 if[0=count wClauses;:()];
 wClauses where not {[pc;cl]
  if[(0h=type cl) and 1<count cl;
   if[(-11h=type cl 1) and pc=cl 1;:1b];
   ];
  0b
  }[pcol;] each wClauses
 }

.tick.gw.hdbExec:{[hdls;ctx]
 res:`ok`isPart`parts`tbl!(0b;0b;();());
 rfn:{[c]
  t:c`tname; pc:c`pcol; sd:c`sp; ed:c`ep; wc:c`wc; cols0:c`cols;
  if[not t in tables[];:`ok`isPart`parts`tbl!(1b;0b;();())];
  isPart:1b~.Q.qp get t;
  if[isPart and (null sd) or null ed;:`ok`isPart`parts`tbl!(1b;1b;();())];
  allCols:cols get t;
  cList:$[isPart;(enlist (within;pc;(sd;ed))),wc;wc];
  if[0<count cols0;
   keepC:cols0 inter allCols;
   if[0=count keepC;:`ok`isPart`parts`tbl!(1b;isPart;();())];
   selC:$[isPart and keepC~enlist pc;keepC,first allCols except pc;keepC];
   aDict:selC!selC;
   ];
  if[0=count cols0;aDict:()];
  r:0!?[t;cList;0b;aDict];
  if[0<count r;
   r:flip cols[r]!{$[(20h<=type x) and type[x]<77h;value x;(0h=type x) and 0<count x;{$[(20h<=type x) and type[x]<77h;value x;x]} each x;x]} each value flip r;
   ];
  if[0<count cols0;
   ord:cols0 inter cols r;
   dropC:(cols r) except ord;
   if[0<count dropC;r:![r;();0b;dropC]];
   if[0<count ord;r:ord xcols r];
   ];
  / Only mark partitions where table t actually has >0 rows (immune to .Q.chk 0-row stubs from other tables!)
  hParts:$[isPart and `pv in key `.Q;
   [pcTbl:0!?[t;enlist (within;pc;(sd;ed));(enlist `p)!enlist pc;(enlist `n)!enlist (count;`i)];
    exec p from pcTbl where n>0];
   ()];
  `ok`isPart`parts`tbl!(1b;isPart;hParts;r)
  };
 dead:0#0i;
 i:0;
 while[(i<count hdls) and not res`ok;
  h:hdls i;
  $[.tick.gw.isAlive h;
   [q1:.[{[h;fn;c] h (fn;c)};(h;rfn;ctx);{`ok`isPart`parts`tbl!(0b;0b;();())}];
    if[(99h=type q1) and 1b~q1`ok;res:q1]];
   dead,:h];
  i+:1;
  ];
 if[0<count dead;update hdl:0ni from `.tick.gw.con where hdl in dead];
 res
 }

.tick.gw.rdbExec:{[hdls;ctx]
 res:`ok`hasT`trimmed`minTime`tbl!(0b;0b;0b;0np;());
 c0:@[ctx;`wc;:;.tick.gw.stripPartWhere[ctx`wc;ctx`pcol]];
 rfn:{[c]
  t:c`tname; pc:c`pcol; cv:c`curPart; ap:c`addPcol; wc:c`wc; cols0:c`cols;
  if[not t in tables[];:`ok`hasT`trimmed`minTime`tbl!(1b;0b;0b;0np;())];
  tbl0:get t;
  n0:count tbl0;
  allCols:cols tbl0;
  tr:$[`rdb in key `.tick;$[`trimmed in key .tick.rdb;$[t in key .tick.rdb.trimmed;1b~.tick.rdb.trimmed t;0b];0b];0b];
  minT:$[(0<n0) and `time in allCols;min tbl0`time;0np];
  wantPcol:$[0<count cols0;pc in cols0;ap];
  reqC:$[0<count cols0;cols0 except pc;0#`];
  keepC:$[0<count cols0;reqC inter allCols;0#`];
  if[(0<count cols0) and (0=count keepC) and not wantPcol;:`ok`hasT`trimmed`minTime`tbl!(1b;1b;tr;minT;())];
  aDict:$[0<count cols0;$[0<count keepC;keepC!keepC;(enlist first allCols)!enlist first allCols];()];
  r:0!?[t;wc;0b;aDict];
  if[wantPcol and not pc in cols r;
   r:(enlist pc) xcols ![r;();0b;(enlist pc)!enlist cv];
   ];
  if[0<count cols0;
   ord:cols0 inter cols r;
   dropC:(cols r) except ord;
   if[0<count dropC;r:![r;();0b;dropC]];
   if[0<count ord;r:ord xcols r];
   ];
  `ok`hasT`trimmed`minTime`tbl!(1b;1b;tr;minT;r)
  };
 dead:0#0i;
 i:0;
 while[(i<count hdls) and not res`ok;
  h:hdls i;
  $[.tick.gw.isAlive h;
   [q2:.[{[h;fn;c] h (fn;c)};(h;rfn;c0);{`ok`hasT`trimmed`minTime`tbl!(0b;0b;0b;0np;())}];
    if[(99h=type q2) and 1b~q2`ok;res:q2]];
   dead,:h];
  i+:1;
  ];
 if[0<count dead;update hdl:0ni from `.tick.gw.con where hdl in dead];
 res
 }

.tick.gw.cdbExec:{[hdls;ctx]
 res:`ok`used`date`tbl!(0b;0b;0nd;());
 c0:@[ctx;`wc;:;.tick.gw.stripPartWhere[ctx`wc;ctx`pcol]];
 rfn:{[c]
  t:c`tname; pc:c`pcol; sd:c`sp; ed:c`ep; unp:c`unpart; hp:c`hdbParts; ri:c`rdbMeta; wc:c`wc; cols0:c`cols; incInt:c`incInt; ap:c`addPcol;
  cdbDt:$[`cdb in key `.tick;$[`date in key .tick.cdb;.tick.cdb.date;0nd];0nd];
  if[(null cdbDt) or not t in tables[];:`ok`used`date`tbl!(1b;0b;cdbDt;())];
  cdbPart:$[pc=`date;cdbDt;pc=`month;"m"$cdbDt;pc=`year;"j"$`year$cdbDt;0nj];
  if[null cdbPart;:`ok`used`date`tbl!(1b;0b;cdbDt;())];
  if[(not unp) and not cdbPart within (sd;ed);:`ok`used`date`tbl!(1b;0b;cdbDt;())];
  / Date-partition guard: never duplicate a date where HDB already holds >0 rows for t
  if[(pc=`date) and (0<count hp) and cdbPart in hp;:`ok`used`date`tbl!(1b;0b;cdbDt;())];
  cList:wc;
  / Overlap handling with live RDB for today's date
  cdbToday:$[`cdb in key `.tick;$[`today in key .tick.cdb;.tick.cdb.today[];$[`today in key c;c`today;.z.D]];$[`today in key c;c`today;.z.D]];
  if[ri[`ok] and ri[`hasT] and cdbDt=cdbToday;
   if[not ri`trimmed;:`ok`used`date`tbl!(1b;0b;cdbDt;())];
   if[(not null ri`minTime) and `time in cols get t;
    cList:cList,enlist (<;`time;ri`minTime);
    ];
   ];
  allCols:cols get t;
  baseCols:$[incInt;allCols;allCols except `int];
  wantPcol:$[0<count cols0;pc in cols0;ap];
  reqC:$[0<count cols0;cols0 except pc;baseCols];
  keepC:reqC inter allCols;
  if[(not incInt) and 0=count cols0;keepC:baseCols];
  if[(0<count cols0) and (0=count keepC) and not wantPcol;:`ok`used`date`tbl!(1b;1b;cdbDt;())];
  aDict:$[0<count keepC;keepC!keepC;(enlist first allCols)!enlist first allCols];
  r:0!?[t;cList;0b;aDict];
  if[0<count r;
   r:flip cols[r]!{$[(20h<=type x) and type[x]<77h;value x;(0h=type x) and 0<count x;{$[(20h<=type x) and type[x]<77h;value x;x]} each x;x]} each value flip r;
   ];
  if[wantPcol and not pc in cols r;
   r:(enlist pc) xcols ![r;();0b;(enlist pc)!enlist cdbPart];
   ];
  if[0<count cols0;
   ord:cols0 inter cols r;
   dropC:(cols r) except ord;
   if[0<count dropC;r:![r;();0b;dropC]];
   if[0<count ord;r:ord xcols r];
   ];
  `ok`used`date`tbl!(1b;1b;cdbDt;r)
  };
 dead:0#0i;
 i:0;
 while[(i<count hdls) and not res`ok;
  h:hdls i;
  $[.tick.gw.isAlive h;
   [q3:.[{[h;fn;c] h (fn;c)};(h;rfn;c0);{`ok`used`date`tbl!(0b;0b;0nd;())}];
    if[(99h=type q3) and 1b~q3`ok;res:q3]];
   dead,:h];
  i+:1;
  ];
 if[0<count dead;update hdl:0ni from `.tick.gw.con where hdl in dead];
 res
 }

.tick.gw.mergeTables:{[tbls]
 valid:tbls where {98h=type x} each tbls;
 if[0=count valid;:()];
 nonEmpty:valid where {0<count x} each valid;
 if[0=count nonEmpty;:first valid];
 (uj/) nonEmpty
 }

.tick.gw.isBlankPart:{[x] ((::)~x) or (-11h=type x) and null x }

.tick.gw.selectOpt:{[tname;startPart;endPart;opts]
 if[10h=type tname;tname:`$tname];
 if[(not -11h=type tname) or null tname;'`.tick.gw.invalid_table];
 if[not ((::)~opts) or (()~opts) or ((99h=type opts) and not 98h=type key opts);'`.tick.gw.invalid_opts];
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 wClauses:$[`where in key o;.tick.gw.normWhere o`where;()];
 projCols:$[`cols in key o;(),o`cols;0#`];
 if[10h=type projCols;projCols:`$"," vs projCols];
 if[(0<count projCols) and not 11h=type projCols;'`.tick.gw.invalid_cols];
 incInt:$[`includeInt in key o;1b~"b"$o`includeInt;0b];
 byVal:$[`by in key o;o`by;0b];
 if[-11h=type byVal;byVal:$[null byVal;0b;(enlist byVal)!enlist byVal]];
 if[11h=type byVal;byVal:$[0=count byVal;0b;byVal!byVal]];
 aggVal:$[`aggs in key o;o`aggs;()];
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
 / 1. HDB tier
 hInfo:`ok`isPart`parts`tbl!(0b;0b;();());
 hdbRows:select from .tick.gw.con where role=`hdb, not null hdl;
 if[0<count hdbRows;
  hCtx:`tname`pcol`sp`ep`wc`cols!(tname;pcol;sp;ep;wClauses;projCols);
  hInfo:.tick.gw.hdbExec[.tick.gw.rotateHdls exec hdl from hdbRows;hCtx];
  ];
 hRes:hInfo`tbl;
 addPcol:$[unpart;0b;98h=type hRes;pcol in cols hRes;1b];
 / 2. RDB tier (atomic watermark + filtered rows)
 rInfo:`ok`hasT`trimmed`minTime`tbl!(0b;0b;0b;0np;());
 rdbRows:select from .tick.gw.con where role=`rdb, not null hdl;
 cur:.dbmaint.part.todayFor[pcol;.tick.gw.clock];
 wantRdb:$[unpart;1b;not null cur;cur within (sp;ep);0b];
 if[(0<count rdbRows) and wantRdb;
  rCtx:`tname`pcol`curPart`addPcol`wc`cols!(tname;pcol;cur;addPcol;wClauses;projCols);
  rInfo:.tick.gw.rdbExec[.tick.gw.rotateHdls exec hdl from rdbRows;rCtx];
  ];
 rRes:rInfo`tbl;
 / 3. CDB tier (intraday staging + EOD handoff + RDB-down / CDB-only fallback)
 cRes:();
 cdbRows:select from .tick.gw.con where role=`cdb, not null hdl;
 if[(0<count cdbRows) and not pcol=`int;
  cCtx:`tname`pcol`sp`ep`unpart`hdbParts`rdbMeta`wc`cols`incInt`addPcol`today!(tname;pcol;sp;ep;unpart;hInfo`parts;`ok`hasT`trimmed`minTime#rInfo;wClauses;projCols;incInt;addPcol;.tick.todayFor .tick.gw.clock);
  cInfo:.tick.gw.cdbExec[.tick.gw.rotateHdls exec hdl from cdbRows;cCtx];
  if[cInfo`used;cRes:cInfo`tbl];
  ];
 / 4. Merge HDB -> CDB -> RDB and apply any post-merge by/aggs on gw for exact non-additive results
 merged:.tick.gw.mergeTables (hRes;cRes;rRes);
 if[not 98h=type merged;:merged];
 hasBy:not 0b~byVal;
 hasAgg:(99h=type aggVal) and 0<count aggVal;
 if[hasBy or hasAgg;
  :0!?[merged;();byVal;$[hasAgg;aggVal;()]];
  ];
 merged
 }

d).tick.gw.selectOpt
 Query a table across connected hdb, cdb, and rdb backends with optional pushdown `where (functional parse-tree or col!val dict), `cols projection, `includeInt flag, and exact post-merge `by/`aggs
 q) .tick.gw.selectOpt[`trade;.z.D;.z.D;`where`cols!((enlist `sym)!enlist `AAPL;`time`sym`price)]

.tick.gw.select:{[tname;startPart;endPart]
 .tick.gw.selectOpt[tname;startPart;endPart;()!()]
 }

d).tick.gw.select
 Query a table across connected hdb (historical), cdb (intraday staging), and rdb (live) backends for a generic partition range (`date/`month/`year/`int) or unpartitioned (`splay/`flat, pass startPart:` and endPart:`)
 q) .tick.gw.select[`trade;.z.D-1;.z.D]
