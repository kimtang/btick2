
d)lib %btick2%/blib/bf/bf.q
 Backfill behaviour plugin: maintains empty in-memory schema tables, supports dynamic on-the-fly table registration/acceptance/dropping (.bf.define/.bf.accept/.bf.drop/.bf.tables), exposes register/push/commit/reject/abort APIs across partitioned (`date/`month/`year/`int), splayed, and flat HDB layouts via dbmaint, persists accepted schemas as external plant JSON files, cleans up on client disconnect, and broadcasts .hdb.reload / .tick.add.schema over the message bus.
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
.bf.allowDynamic:1b
.bf.schemaDir:""
.bf.proc:()!()
.bf.c:()!()
.bf.t:()!()
.bf.storage:()!()
.bf.tstatus:(`$())!`$()
.bf.sfile:(`$())!()
.bf.tipe:2!flip`tname`column`tipe!"ssc"$\:()
.bf.hattr:2!flip`tname`column`hattr!"ssc"$\:()
.bf.schemas:flip`env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage!(`$();`$();();();();();();();();();();())

.bf.storageType:{[st]
 if[99h=type st;if[`type in key st;st:st`type]];
 if[10h=type st;st:`$st];
 $[(-11h=type st) and st in `partition`splay`flat;st;`partition]
 }

.bf.rebuildMeta:{[]
 if[0=count .bf.schemas;
  .bf.c:()!();
  .bf.t:()!();
  .bf.storage:()!();
  .bf.tipe:2!flip`tname`column`tipe!"ssc"$\:();
  .bf.hattr:2!flip`tname`column`hattr!"ssc"$\:();
  :()
  ];
 .bf.c:exec tname!column from .bf.schemas;
 .bf.t:exec tname!tname from .bf.schemas;
 .bf.storage:exec tname!(.bf.storageType each storage) from .bf.schemas;
 .bf.tipe:2!ungroup select tname,column,tipe from .bf.schemas;
 .bf.hattr:2!ungroup select tname,column,hattr from .bf.schemas;
 }

.bf.resolveSchemaDir:{[proc0;bfArg]
 if[`schemaDir in key bfArg;
  sd:bfArg`schemaDir;
  if[10h=type sd;if[0<count sd;:.self.normPath sd]];
  if[(-11h=type sd) and not null sd;:.self.normPath string sd];
  ];
 if[`fileDir in key proc0;
  fd:proc0`fileDir;
  if[(-11h=type fd) and not null fd;
   s:string fd;
   if[":"=first s;s:1_s];
   parts:"/" vs .self.normPath s;
   if[2<count parts;
    :("/" sv -2_parts),"/schemas/",string proc0`env
    ];
   ];
  ];
 ""
 }

.bf.emptyTbl:{[cs;tp] flip cs!{$[x in "*S";();x$()]} each tp }

.bt.add[`.action.init;`.bf.init]{[proc0;schema]
 s0:select from schema where env=proc0`env;
 .bf.env:proc0`env;
 .bf.partition:$[`partition in key proc0;proc0`partition;`date];
 if[not .dbmaint.part.valid .bf.partition;.bf.partition:`date];
 .bf.proc:proc0;
 .bf.hdb:.bt.print["%dataDir%/%env%/hdb"] proc0;
 .bf.archive:.bt.print["%dataDir%/%env%/archive"] proc0;
 .bf.symFile:`$.bt.print["%env%sym"] proc0;
 pArg:$[`arg in key proc0;proc0`arg;()!()];
 bfArg:$[(99h=type pArg) and `bf in key pArg;pArg`bf;()!()];
 .bf.allowDynamic:$[(99h=type bfArg) and `allowDynamic in key bfArg;"b"$bfArg`allowDynamic;1b];
 .bf.schemaDir:.bf.resolveSchemaDir[proc0;bfArg];
 .bf.schemas:select from s0;
 .bf.rebuildMeta[];
 tns:exec tname from .bf.schemas;
 .bf.tstatus:$[0=count tns;(`$())!`$();tns!(count[tns]#`static)];
 .bf.sfile:$[0=count tns;(`$())!();tns!(count[tns]#enlist "")];
 .bt.execute[{[tname;column;tipe] tname set .bf.emptyTbl[column;tipe]}]@'.bf.schemas;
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
 pend:$[0=count .bf.tstatus;0#`;where `pending=.bf.tstatus];
 `hdb`env`partition`tables`pendingTables`allowDynamic`schemaDir`openJobs`totalJobs!(
  .bf.hdb;.bf.env;.bf.partition;key .bf.t;pend;.bf.allowDynamic;.bf.schemaDir;
  count select from .bf.jobs where status=`open;count .bf.jobs)
 }

d).bf.summary
 Return backfill service summary (HDB path, env, partition domain, managed/pending tables, allowDynamic, schemaDir, open/total job counts)
 q) .bf.summary[]

.bf.status:{ .bf.jobs }

d).bf.status
 Return the backfill job audit table (.bf.jobs)
 q) .bf.status[]

.bf.tables:{
 if[0=count .bf.schemas;
  :flip`tname`storage`status`schemaFile`column`tipe`rattr`hattr`tick`rdb`hdb`replay!(`$();`$();`$();();();();();();();();();())
  ];
 select tname,storage:.bf.storage tname,status:.bf.tstatus tname,schemaFile:.bf.sfile tname,column,tipe,rattr,hattr,tick,rdb,hdb,replay from .bf.schemas
 }

d).bf.tables
 Return managed backfill tables with storage layout, lifecycle status (`static/`pending/`accepted), schema JSON path, columns, types, attributes, and routing
 q) .bf.tables[]

.bf.partPath:{[part;tname]
 .dbmaint.part.path[.bf.hdb;.bf.partition;part;tname]
 }

.bf.tablePath:{[part;tname]
 st:$[tname in key .bf.storage;.bf.storage tname;`partition];
 $[st=`partition;.bf.partPath[part;tname];.Q.dd[hsym `$.bf.hdb;tname]]
 }

.bf.normJobId:{[jid]
 if[not type[jid] in -7 -6 -5h;'`.bf.invalid_job_id];
 j:"j"$jid;
 if[null j;'`.bf.invalid_job_id];
 j
 }

.bf.reservedNames:.Q.res,`date`month`year`int`sym`upd`ipd`i`x`y`z

.bf.normTname:{[tn]
 if[10h=type tn;tn:`$tn];
 if[(not -11h=type tn) or null tn;'`.bf.invalid_table_name];
 s:string tn;
 if[(0=count s) or not (first s) in .Q.a,.Q.A;'`.bf.invalid_table_name];
 if[not all s in .Q.a,.Q.A,.Q.n,"_";'`.bf.invalid_table_name];
 if[(tn in .bf.reservedNames) or tn=.bf.symFile;'`.bf.reserved_name];
 tn
 }

.bf.validIdent:{[sym0]
 if[(not -11h=type sym0) or null sym0;:0b];
 s:string sym0;
 if[(0=count s) or not (first s) in .Q.a,.Q.A;:0b];
 (all s in .Q.a,.Q.A,.Q.n,"_") and not sym0 in .Q.res
 }

.bf.normRoute:{[mode;val]
 def:enlist .Q.dd[.bf.env;mode];
 if[(::)~val;:def];
 if[10h=type val;
  if[0=count val;:0#`];
  val:`$"," vs val;
  ];
 if[-11h=type val;
  if[null val;:0#`];
  val:enlist val;
  ];
 if[0h=type val;
  if[0=count val;:0#`];
  val:`$val;
  ];
 if[not 11h=type val;'`.bf.invalid_schema];
 val:val where not null val;
 if[0=count val;:0#`];
 raze {[def;e;x] $[`default=x;def; "." in string x;enlist x;enlist .Q.dd[e;x]]}[def;.bf.env;] each val
 }

.bf.validTipeChars:"bgxhijefcspmdznuvt*S"

.bf.inferSchema:{[tn;schemaOrSample;opts]
 o:$[99h=type opts;opts;()!()];
 isTbl:$[98h=type schemaOrSample;1b;99h=type schemaOrSample;98h=type key schemaOrSample;0b];
 sd:$[isTbl;[
   tbl:$[99h=type schemaOrSample;0!schemaOrSample;schemaOrSample];
   m:0!meta tbl;
   if[0=count m;'`.bf.invalid_schema];
   tp:{$[x="S";"S"; x in " C",(.Q.A except "S");"*"; x]} each m`t;
   `column`tipe!(m`c;tp)
  ];
  99h=type schemaOrSample;schemaOrSample;
  '`.bf.invalid_schema];
 m0:sd,o;
 if[not all `column`tipe in key m0;'`.bf.invalid_schema];
 cRaw:m0`column;
 cs:$[11h=type cRaw;cRaw;
      -11h=type cRaw;enlist cRaw;
      10h=type cRaw;`$"," vs cRaw;
      0h=type cRaw;`$cRaw;
      '`.bf.invalid_schema];
 cs:cs where not null cs;
 if[(0=count cs) or (count cs)<>count distinct cs;'`.bf.invalid_schema];
 if[not all .bf.validIdent each cs;'`.bf.invalid_schema];
 tRaw:m0`tipe;
 tp:$[10h=type tRaw;tRaw; -10h=type tRaw;enlist tRaw; -11h=type tRaw;string tRaw; '`.bf.invalid_schema];
 if[(count cs)<>count tp;'`.bf.invalid_schema];
 if[not all tp in .bf.validTipeChars;'`.bf.invalid_schema];
 stRaw:$[`storage in key m0;m0`storage;`partition];
 if[99h=type stRaw;if[`type in key stRaw;stRaw:stRaw`type]];
 if[10h=type stRaw;stRaw:`$stRaw];
 if[(not -11h=type stRaw) or not stRaw in `partition`splay`flat;'`.bf.invalid_storage];
 if[(stRaw=`partition) and .bf.partition in cs;'`.bf.invalid_schema];
 ra:$[`rattr in key m0;m0`rattr;"*"^(`sym`time!"gs") cs];
 if[-10h=type ra;ra:enlist ra];
 if[(not 10h=type ra) or ((count cs)<>count ra) or not all ra in "*sgpu";'`.bf.invalid_schema];
 ha:$[`hattr in key m0;m0`hattr;"*"^(`sym`time!"pS") cs];
 if[-10h=type ha;ha:enlist ha];
 if[(not 10h=type ha) or ((count cs)<>count ha) or not all ha in "*spgSu";'`.bf.invalid_schema];
 stObj:$[stRaw=`partition;`type`mode`partitionCol`partAttrCol`sortCol!(`partition;`auto;.bf.partition;`sym;`time);
         stRaw=`splay;`type`mode`partitionCol`partAttrCol`sortCol!(`splay;`auto;.bf.partition;`sym;`time);
         `type`mode`partitionCol`partAttrCol`sortCol!`flat`auto``sym`time];
 tk:.bf.normRoute[`tick;$[`tick in key m0;m0`tick;(::)]];
 rd:.bf.normRoute[`rdb;$[`rdb in key m0;m0`rdb;(::)]];
 hd:.bf.normRoute[`hdb;$[`hdb in key m0;m0`hdb;(::)]];
 rp:.bf.normRoute[`replay;$[`replay in key m0;m0`replay;(::)]];
 up:$[`upd in key m0;m0`upd;(::)];
 `env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage!(.bf.env;tn;cs;tp;ra;ha;tk;rd;hd;rp;up;stObj)
 }

.bf.formatSchemaJson:{[row]
 st:.bf.storageType row`storage;
 lines:enlist "  \"tname\": ",.j.j string row`tname;
 lines,:enlist "  \"column\": ",.j.j "," sv string row`column;
 lines,:enlist "  \"tipe\": ",.j.j row`tipe;
 lines,:enlist "  \"rattr\": ",.j.j row`rattr;
 lines,:enlist "  \"hattr\": ",.j.j row`hattr;
 lines,:enlist "  \"storage.s\": ",.j.j string st;
 / include routing fields only when non-default
 rFields:`tick`rdb`hdb`replay;
 extra:raze {[row;f]
  def:enlist .Q.dd[.bf.env;f];
  v:row f;
  if[v~def;:()];
  enlist "  \"",string[f],".S\": ",.j.j string v
  }[row;] each rFields;
 body:lines,extra;
 body:(-1_{x,","} each body),enlist last body;
 "\n" sv (enlist 1#"{"),body,(enlist 1#"}"),(enlist "")
 }

.bf.upsertSchema:{[row]
 tn:row`tname;
 keep:select from .bf.schemas where not tname=tn;
 r:cols[.bf.schemas]#row;
 if[0=count keep;
  .bf.schemas:enlist r;
  :()
  ];
 .bf.schemas:flip cols[keep]!{[c;col;v]
  if[(0h=type col) or 98h=type col;:1_({x,enlist y}/[enlist (::);col]),enlist v];
  if[(neg type col)<>type v;:1_({x,enlist y}/[enlist (::);col]),enlist v];
  col,v
  }'[cols keep;value flip keep;value r];
 }

.bf.define:{[tn;schemaOrSample;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[not .bf.allowDynamic;'`.bf.dynamic_disabled];
 tn:.bf.normTname tn;
 if[tn in key .bf.t;
  if[not `pending=.bf.tstatus tn;'`.bf.table_exists];
  if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
  ];
 if[(not tn in key .bf.t) and tn in key `.;'`.bf.name_collision];
 row:.bf.inferSchema[tn;schemaOrSample;opts];
 .bf.upsertSchema row;
 .bf.tstatus[tn]:`pending;
 .bf.sfile[tn]:"";
 .bf.rebuildMeta[];
 tn set .bf.emptyTbl[row`column;row`tipe];
 `tname`storage`status`column`tipe`rattr`hattr!(tn;.bf.storage tn;`pending;row`column;row`tipe;row`rattr;row`hattr)
 }

d).bf.define
 Register (or re-define while pending) a new table on the fly from a schema dict or sample kdb+ table; table enters `pending status and is immediately backfillable
 q) .bf.define[`exp_ledger;([]runId:`$();ts:0#0Np;score:0#0f);enlist[`storage]!enlist `splay]

.bf.drop:{[tn;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[not .bf.allowDynamic;'`.bf.dynamic_disabled];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 if[not `pending=.bf.tstatus tn;'`.bf.cannot_drop_accepted];
 if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 delHdb:$[99h=type opts;$[`deleteHdb in key opts;"b"$opts`deleteHdb;0b];-1h=type opts;opts;0b];
 st:.bf.storage tn;
 delete from `.bf.schemas where tname=tn;
 .bf.tstatus:(enlist tn) _ .bf.tstatus;
 .bf.sfile:(enlist tn) _ .bf.sfile;
 .bf.rebuildMeta[];
 if[tn in key `.;![`.;();0b;enlist tn]];
 removed:0#`;
 if[delHdb;
  removed:.dbmaint.table.rm[.bf.hdb;st;.bf.partition;tn];
  if[0<count removed;
   .bt.action[`.bf.sendReload] `jobId`tname`part`partDir`storage`rows`action!(0j;tn;`;`;st;0j;`drop);
   ];
  ];
 `tname`status`deletedHdb`removed!(tn;`dropped;delHdb;removed)
 }

d).bf.drop
 Discard a `pending dynamic table from bf in-memory (and optionally remove its on-disk HDB data + reload HDB when deleteHdb:1b); rejects `static/`accepted or locked tables
 q) .bf.drop[`exp_ledger;enlist[`deleteHdb]!enlist 1b]

.bt.add[`;`.bf.sendAddSchema]{[allData]
 `topic`payload!(`.tick.add.schema;allData)
 }
.bt.addOnlyBehaviour[`.bf.sendAddSchema]`.bus.sendTweet;

.bf.accept:{[arg]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[not .bf.allowDynamic;'`.bf.dynamic_disabled];
 tn:$[99h=type arg;arg`tname;arg];
 o:$[99h=type arg;arg;()!()];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 if[not `pending=.bf.tstatus tn;'`.bf.not_pending];
 if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 row:first select from .bf.schemas where tname=tn;
 writeJson:$[`writeJson in key o;"b"$o`writeJson;1b];
 sdir:$[`schemaDir in key o;$[10h=type o`schemaDir;o`schemaDir;string o`schemaDir];.bf.schemaDir];
 sfile:"";
 if[writeJson;
  if[0=count sdir;'`.bf.no_schema_dir];
  jStr:.bf.formatSchemaJson row;
  if[not @[{.j.k x; 1b};jStr;{0b}];'`.bf.schema_write_failed];
  sfile:.self.normPath[sdir],"/",string[tn],".json";
  tmpF:hsym `$sfile,".tmp";
  dstF:hsym `$sfile;
  wok:@[{[sd;tf;df;js] .dbmaint.mkdir sd; tf 1: "x"$js; df 1: "x"$js; @[hdel;tf;{()}]; 1b}[sdir;tmpF;dstF;];jStr;{[tf;e] @[hdel;tf;{()}]; 0b}[tmpF;]];
  if[not wok;'`.bf.schema_write_failed];
  ];
 .bf.tstatus[tn]:`accepted;
 .bf.sfile[tn]:sfile;
 .bt.action[`.bf.sendAddSchema] row;
 `tname`storage`status`schemaFile!(tn;.bf.storage tn;`accepted;sfile)
 }

d).bf.accept
 Promote a `pending dynamic table to `accepted, write its pretty-printed external schema JSON under <schemaDir>/<tname>.json, and broadcast .tick.add.schema over the bus
 q) .bf.accept `exp_ledger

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
 st0:$[`storage in key allData;allData`storage;`partition];
 act0:$[`action in key allData;allData`action;`commit];
 p:`env`uid`luid`source`partition`storage`action`tname`part`partDir`jobId`rows!(.bf.env;uid0;luid0;`backfill;.bf.partition;st0;act0;allData`tname;allData`part;allData`partDir;allData`jobId;allData`rows);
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

.bf.insertJob:{[row]
 if[0=count .bf.jobs;`.bf.jobs insert row;:()];
 if[(0h<>type .bf.jobs`part) and (neg type .bf.jobs`part)<>type row 2;
  .bf.jobs:flip cols[.bf.jobs]!{[c;col;v] $[(c=`part) or 0h=type col;col,enlist v;col,v]}'[cols .bf.jobs;value flip .bf.jobs;row];
  :()
  ];
 `.bf.jobs insert row;
 }

.bf.register:{[tn;part;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 st:$[tn in key .bf.storage;.bf.storage tn;`partition];
 pv:`; pdirSym:`;
 if[st=`partition;
  cp:@[{`ok`v!(1b;.dbmaint.part.cast[.bf.partition;x])};part;{`ok`v!(0b;`)}];
  if[not cp`ok;'`.bf.invalid_partition];
  pv:cp`v;
  pdirSym:.dbmaint.part.dirName[.bf.partition;pv];
  ];
 if[st in `splay`flat;
  isBlank:((::)~part) or (""~part) or (0>type part) and null part;
  if[not isBlank;'`.bf.invalid_partition];
  pv:`;
  pdirSym:tn;
  ];
 o:$[99h=type opts;opts;-11h=type opts;enlist[`mode]!enlist opts;10h=type opts;enlist[`mode]!enlist `$opts;()!()];
 mode:$[`mode in key o;o`mode;`replace];
 if[10h=type mode;mode:`$mode];
 allowEmpty:$[`allowEmpty in key o;"b"$o`allowEmpty;0b];
 if[not mode in `replace`append`newOnly;'`.bf.invalid_mode];
 if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 if[(mode=`newOnly) and not ()~key .bf.tablePath[pv;tn];'`.bf.partition_exists];
 delete from tn;
 .bf.seq+:1j;
 jid:.bf.seq;
 .bf.insertJob (jid;tn;pv;pdirSym;mode;`open;0j;.z.w;.z.P;0np;allowEmpty;"");
 .bf.pruneJobs[];
 `jobId`tname`part`partDir`storage`mode`status!(jid;tn;pv;pdirSym;st;mode;`open)
 }

d).bf.register
 Register a new backfill job for (tname; part; opts) supporting `partition (`date/`month/`year/`int), `splay (part:`), and `flat (part:`) tables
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
 st:$[tn in key .bf.storage;.bf.storage tn;`partition];
 tbl:get tn;
 if[(0=count tbl) and not job`allowEmpty;'`.bf.empty_commit];
 tpath:.bf.tablePath[pv;tn];
 exists:not ()~key tpath;
 if[(mode=`newOnly) and exists;'`.bf.partition_exists];
 wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(st;.bf.hdb;.bf.partition;pv;tn;.bf.c tn;.bf.tipe;.bf.hattr;.bf.symFile;.bf.zd;mode;.bf.archive;st=`partition);
 wr:@[{`ok`rows!(1b;.dbmaint.table.write . x)};(wArg;tbl);{[e] `ok`err!(0b;e)}];
 if[not wr`ok;
  delete from tn;
  update status:`failed, etime:.z.P, reason:enlist wr`err from `.bf.jobs where jobId=jid;
  .bt.stdOut0[`error;`bf] .bt.print["backfill write failed for job %0 (%1/%2): %3"] (jid;pdirSym;tn;wr`err);
  '`.bf.write_failed
  ];
 wcnt:wr`rows;
 delete from tn;
 update status:`committed, rows:wcnt, etime:.z.P from `.bf.jobs where jobId=jid;
 .bt.action[`.bf.sendReload] `jobId`tname`part`partDir`storage`rows!(jid;tn;pv;pdirSym;st;wcnt);
 `jobId`tname`part`partDir`storage`mode`rows`status!(jid;tn;pv;pdirSym;st;mode;wcnt;`committed)
 }

d).bf.commit
 Write staged rows for an open backfill job to HDB (`partition/`splay/`flat, replace/append/newOnly), clear memory, and broadcast .hdb.reload on the bus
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
