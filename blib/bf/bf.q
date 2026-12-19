
d)lib %btick2%/blib/bf/bf.q
 Backfill behaviour plugin: maintains empty in-memory schema tables, exposes register/push/commit/reject/abort APIs for generic HDB partitions (`date/`month/`year/`int), persists via dbmaint.part, cleans up on client disconnect, and broadcasts .hdb.reload over the message bus.
 q) .import.require `bf

.import.require`dbmaint;

if[()~key `.bf.zd;.bf.zd:17 1 0];
if[()~key `.bf.maxJobs;.bf.maxJobs:10000j];

.bf.emptyJobs:{ flip`jobId`tname`part`partDir`mode`status`rows`hdl`stime`etime`allowEmpty`reason!"js*sssjippb*"$\:() }
.bf.jobs:.bf.emptyJobs[]
.bf.seq:0j
.bf.env:`
.bf.partition:`date
.bf.hdb:""
.bf.archive:""
.bf.symFile:`sym
.bf.proc:()!()
.bf.c:()!()
.bf.t:()!()
.bf.tipe:2!flip`tname`column`tipe!"ssc"$\:()
.bf.hattr:2!flip`tname`column`hattr!"ssc"$\:()
.bf.schemas:flip`env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage!(`$();`$();();();();();();();();();();())

.bt.add[`.action.init;`.bf.init]{[proc0;schema]
 s0:select from schema where env=proc0`env;
 .bf.env:proc0`env;
 .bf.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .bf.partition;.bf.partition:`date];
 .bf.proc:proc0;
 .bf.hdb:.bt.print["%dataDir%/%env%/hdb"] proc0;
 .bf.archive:.bt.print["%dataDir%/%env%/archive"] proc0;
 .bf.symFile:`$.bt.print["%env%sym"] proc0;
 .bf.schemas:select from s0;
 .bf.c:exec tname!column from .bf.schemas;
 .bf.t:exec tname!tname from .bf.schemas;
 .bf.tipe:2!ungroup select tname,column,tipe from .bf.schemas;
 .bf.hattr:2!ungroup select tname,column,hattr from .bf.schemas;
 .bt.execute[{[tname;column;tipe] tname set flip column!tipe$\:()}]@'.bf.schemas;
 .bf.jobs:.bf.emptyJobs[];
 .bf.seq:0j;
 .bt.md[`bf] .bf.summary[]
 }

.bf.pruneJobs:{[]
 if[(.bf.maxJobs>0) and .bf.maxJobs<count .bf.jobs;
  op:select from .bf.jobs where status=`open;
  cl:select from .bf.jobs where not status=`open;
  keep:0|.bf.maxJobs-count op;
  .bf.jobs:op,(neg keep) sublist cl;
  ];
 }

.bf.summary:{
 `hdb`env`partition`tables`openJobs`totalJobs!(.bf.hdb;.bf.env;.bf.partition;key .bf.t;count select from .bf.jobs where status=`open;count .bf.jobs)
 }

d).bf.summary
 Return backfill service summary (HDB path, env, partition domain, managed tables, open/total job counts)
 q) .bf.summary[]

.bf.status:{ .bf.jobs }

d).bf.status
 Return the backfill job audit table (.bf.jobs)
 q) .bf.status[]

.bf.partPath:{[part;tname]
 .dbmaint.part.path[.bf.hdb;.bf.partition;part;tname]
 }

.bf.normJobId:{[jid]
 if[not type[jid] in -7 -6 -5h;'`.bf.invalid_job_id];
 j:"j"$jid;
 if[null j;'`.bf.invalid_job_id];
 j
 }

.bf.normData:{[tname;data]
 cs:.bf.c tname;
 if[99h=type data;if[98h=type key data;data:0!data]];
 tbl:$[98h=type data;data;
       99h=type data;$[0=count data;'`.bf.schema_mismatch;
         (0<=min type each value data) and 1=count distinct count each value data;flip data;
         enlist data];
       0h=type data;$[count[cs]=count data;((10b!(flip;enlist)) 0<=min type@'data) cs!data;'`.bf.schema_mismatch];
       '`.bf.schema_mismatch];
 if[not (all cs in cols tbl) and (count cs)=count cols tbl;'`.bf.schema_mismatch];
 cs#tbl
 }

.bt.add[`;`.bf.sendReload]{[allData]
 uid0:$[99h=type .bf.proc;$[`uid in key .bf.proc;.bf.proc`uid;`backfill];`backfill];
 luid0:$[99h=type .bf.proc;$[`luid in key .bf.proc;.bf.proc`luid;`backfill];`backfill];
 p:`env`uid`luid`source`partition`tname`part`partDir`jobId`rows!(.bf.env;uid0;luid0;`backfill;.bf.partition;allData`tname;allData`part;allData`partDir;allData`jobId;allData`rows);
 `topic`payload!(`.hdb.reload;p)
 }
.bt.addOnlyBehaviour[`.bf.sendReload]`.bus.sendTweet;

.bt.add[`.hopen.pc;`.bf.pc]{[zw]
 if[(null zw) or 0i>=zw;:()];
 stale:select jobId,tname from .bf.jobs where status=`open, hdl=zw;
 if[0=count stale;:()];
 {[r]
  @[{delete from x};r`tname;{()}];
  update status:`rejected, rows:0j, etime:.z.P, reason:enlist "client_disconnected" from `.bf.jobs where jobId=r`jobId;
  .bt.stdOut0[`warn;`bf] .bt.print["auto-rejected open backfill job %jobId% for '%tname%' after client disconnect"] r;
  } each stale;
 }

.bf.register:{[tn;part;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 cp:@[{`ok`v!(1b;.dbmaint.part.cast[.bf.partition;x])};part;{`ok`v!(0b;`)}];
 if[not cp`ok;'`.bf.invalid_partition];
 pv:cp`v;
 pdirSym:.dbmaint.part.dirName[.bf.partition;pv];
 o:$[99h=type opts;opts;-11h=type opts;enlist[`mode]!enlist opts;10h=type opts;enlist[`mode]!enlist `$opts;()!()];
 mode:$[`mode in key o;o`mode;`replace];
 if[10h=type mode;mode:`$mode];
 allowEmpty:$[`allowEmpty in key o;"b"$o`allowEmpty;0b];
 if[not mode in `replace`append`newOnly;'`.bf.invalid_mode];
 if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 if[(mode=`newOnly) and not ()~key .bf.partPath[pv;tn];'`.bf.partition_exists];
 delete from tn;
 .bf.seq+:1j;
 jid:.bf.seq;
 `.bf.jobs insert (jid;tn;pv;pdirSym;mode;`open;0j;.z.w;.z.P;0np;allowEmpty;"");
 .bf.pruneJobs[];
 `jobId`tname`part`partDir`mode`status!(jid;tn;pv;pdirSym;mode;`open)
 }

d).bf.register
 Register a new backfill job for (tname; part; opts) using the env partition domain (`date/`month/`year/`int)
 q) .bf.register[`trade;2025.01m;`replace]

.bf.push:{[jid;data]
 jid:.bf.normJobId jid;
 m:select from .bf.jobs where jobId=jid, status=`open;
 if[0=count m;'`.bf.unknown_or_closed_job];
 job:first m;
 tbl:.bf.normData[job`tname;data];
 ok:@[{[t;d] t insert d; 1b}[job`tname];tbl;{0b}];
 if[not ok;'`.bf.schema_mismatch];
 rcnt:count get job`tname;
 update rows:rcnt from `.bf.jobs where jobId=jid;
 `jobId`tname`rows!(jid;job`tname;rcnt)
 }

d).bf.push
 Push a table, keyed table, dictionary, or column list into an open backfill job's in-memory staging table
 q) .bf.push[1j;([]time:enlist .z.P;sym:enlist `AAPL;price:enlist 150f;size:enlist 100)]

.bf.commit:{[jid]
 jid:.bf.normJobId jid;
 m:select from .bf.jobs where jobId=jid, status=`open;
 if[0=count m;'`.bf.unknown_or_closed_job];
 job:first m;
 tn:job`tname;
 pv:job`part;
 pdirSym:job`partDir;
 mode:job`mode;
 tbl:get tn;
 if[(0=count tbl) and not job`allowEmpty;'`.bf.empty_commit];
 pdir:.bf.partPath[pv;tn];
 exists:not ()~key pdir;
 if[(mode=`newOnly) and exists;'`.bf.partition_exists];
 wArg:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(.bf.hdb;.bf.partition;pv;tn;.bf.c tn;.bf.tipe;.bf.hattr;.bf.symFile;.bf.zd;mode;.bf.archive;1b);
 wr:@[{`ok`rows!(1b;.dbmaint.part.write . x)};(wArg;tbl);{[e] `ok`err!(0b;e)}];
 if[not wr`ok;
  delete from tn;
  update status:`failed, etime:.z.P, reason:enlist wr`err from `.bf.jobs where jobId=jid;
  .bt.stdOut0[`error;`bf] .bt.print["backfill write failed for job %0 (%1/%2): %3"] (jid;pdirSym;tn;wr`err);
  '`.bf.write_failed
  ];
 wcnt:wr`rows;
 delete from tn;
 update status:`committed, rows:wcnt, etime:.z.P from `.bf.jobs where jobId=jid;
 .bt.action[`.bf.sendReload] `jobId`tname`part`partDir`rows!(jid;tn;pv;pdirSym;wcnt);
 `jobId`tname`part`partDir`mode`rows`status!(jid;tn;pv;pdirSym;mode;wcnt;`committed)
 }

d).bf.commit
 Write staged rows for an open backfill job to HDB (replace/append/newOnly), clear memory, and broadcast .hdb.reload on the bus
 q) .bf.commit 1j

.bf.reject:{[jid;reason]
 jid:.bf.normJobId jid;
 m:select from .bf.jobs where jobId=jid, status=`open;
 if[0=count m;'`.bf.unknown_or_closed_job];
 job:first m;
 tn:job`tname;
 r:$[10h=type reason;reason;0=count reason;"";string reason];
 delete from tn;
 update status:`rejected, rows:0j, etime:.z.P, reason:enlist r from `.bf.jobs where jobId=jid;
 `jobId`tname`part`partDir`status`reason!(jid;tn;job`part;job`partDir;`rejected;r)
 }

d).bf.reject
 Discard staged rows for an open backfill job, clear the in-memory table, and mark the job rejected without writing to HDB
 q) .bf.reject[1j;"bad_data"]

.bf.abort:{[tn;reason]
 if[10h=type tn;tn:`$tn];
 m:select from .bf.jobs where tname=tn, status=`open;
 if[0=count m;'`.bf.no_open_job];
 .bf.reject[first m`jobId;reason]
 }

d).bf.abort
 Force-reject the currently open backfill job for a table name to release its lock and clear memory
 q) .bf.abort[`trade;"operator_reset"]
