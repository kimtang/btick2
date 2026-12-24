
d)lib %btick2%/blib/bf/bf.q
 Backfill behaviour plugin: maintains empty in-memory schema tables, supports dynamic on-the-fly table registration/acceptance/dropping (.bf.define/.bf.accept/.bf.drop/.bf.tables), full schema evolution (.bf.alter, .bf.addCol/.bf.renameCol/.bf.castCol/.bf.dropCol/.bf.setDefault/.bf.setAttr/.bf.reorderCols/.bf.fnCol/.bf.copyCol/.bf.convertStorage, .bf.redefine/.bf.diffSchema/.bf.inspect/.bf.migrations), opt-in push evolution, register/push/commit/reject/abort APIs across partitioned (`date/`month/`year/`int), splayed, and flat HDB layouts via dbmaint, persists schemas as external plant JSON files, cleans up on client disconnect, and broadcasts .hdb.reload / .tick.add.schema / .tick.alter.schema over the message bus.
 q) .import.require `bf

.import.require`dbmaint;

if[()~key `.bf.zd;.bf.zd:.dbmaint.defaultZd[]];
if[()~key `.bf.maxJobs;.bf.maxJobs:10000j];

.bf.emptyJobs:{ flip`jobId`tname`part`partDir`mode`status`rows`hdl`stime`etime`allowEmpty`reason!"js*sssjippb*"$\:() }
.bf.emptyMigrations:{ flip`migId`tname`status`ops`storageBefore`storageAfter`partsAffected`rowsAffected`coercedRows`dryRun`schemaFile`stime`etime`reason!"jss*ss*jjb*pp*"$\:() }
.bf.jobs:.bf.emptyJobs[]
.bf.jobOpts:(`long$())!()
.bf.migrations:.bf.emptyMigrations[]
.bf.seq:0j
.bf.migSeq:0j
.bf.env:`
.bf.partition:`date
.bf.hdb:""
.bf.archive:""
.bf.symFile:`sym
.bf.allowDynamic:1b
.bf.allowAlter:1b
.bf.schemaDir:""
.bf.proc:()!()
.bf.c:()!()
.bf.t:()!()
.bf.storage:()!()
.bf.defaults:(`$())!()
.bf.tstatus:(`$())!`$()
.bf.sfile:(`$())!()
.bf.tipe:2!flip`tname`column`tipe!"ssc"$\:()
.bf.hattr:2!flip`tname`column`hattr!"ssc"$\:()
.bf.schemas:flip`env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage`defaults!(`$();`$();();();();();();();();();();();())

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
  .bf.defaults:(`$())!();
  .bf.tipe:2!flip`tname`column`tipe!"ssc"$\:();
  .bf.hattr:2!flip`tname`column`hattr!"ssc"$\:();
  :()
  ];
 .bf.c:exec tname!column from .bf.schemas;
 .bf.t:exec tname!tname from .bf.schemas;
 .bf.storage:exec tname!(.bf.storageType each storage) from .bf.schemas;
 .bf.defaults:exec tname!({$[99h=type x;x;()!()]} each defaults) from .bf.schemas;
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
 if[not `defaults in cols s0;s0:update defaults:count[i]#enlist (()!()) from s0];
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
 .bf.allowAlter:$[(99h=type bfArg) and `allowAlter in key bfArg;"b"$bfArg`allowAlter;1b];
 if[(99h=type bfArg) and `zd in key bfArg;.bf.zd:.dbmaint.parseZd[bfArg`zd;.bf.zd]];
 .bf.schemaDir:.bf.resolveSchemaDir[proc0;bfArg];
 .bf.schemas:select from s0;
 .bf.rebuildMeta[];
 tns:exec tname from .bf.schemas;
 .bf.tstatus:$[0=count tns;(`$())!`$();tns!(count[tns]#`static)];
 .bf.sfile:$[0=count tns;(`$())!();tns!(count[tns]#enlist "")];
 .bt.execute[{[tname;column;tipe] tname set .bf.emptyTbl[column;tipe]}]@'.bf.schemas;
 .bf.jobs:.bf.emptyJobs[];
 .bf.jobOpts:(`long$())!();
 .bf.migrations:.bf.emptyMigrations[];
 .bf.seq:0j;
 .bf.migSeq:0j;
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
 `hdb`env`partition`tables`pendingTables`allowDynamic`allowAlter`schemaDir`openJobs`totalJobs`totalMigrations!(
  .bf.hdb;.bf.env;.bf.partition;key .bf.t;pend;.bf.allowDynamic;.bf.allowAlter;.bf.schemaDir;
  count select from .bf.jobs where status=`open;count .bf.jobs;count .bf.migrations)
 }

d).bf.summary
 Return backfill service summary (HDB path, env, partition domain, managed/pending tables, allowDynamic, allowAlter, schemaDir, open/total job and migration counts)
 q) .bf.summary[]

.bf.status:{ .bf.jobs }

d).bf.status
 Return the backfill job audit table (.bf.jobs)
 q) .bf.status[]

.bf.migrations:{ .bf.migrations }

d).bf.migrations
 Return the schema-evolution migration audit table (.bf.migrations)
 q) .bf.migrations[]

.bf.tables:{
 if[0=count .bf.schemas;
  :flip`tname`storage`status`schemaFile`column`tipe`rattr`hattr`defaults`tick`rdb`hdb`replay!(`$();`$();`$();();();();();();();();();();())
  ];
 select tname,storage:.bf.storage tname,status:.bf.tstatus tname,schemaFile:.bf.sfile tname,column,tipe,rattr,hattr,defaults,tick,rdb,hdb,replay from .bf.schemas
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
 defsRaw:$[`defaults in key m0;$[99h=type m0`defaults;m0`defaults;()!()];()!()];
 defs:()!();
 if[0<count defsRaw;
  dks:key[defsRaw] inter cs;
  i0:0;
  while[i0<count dks;
   k0:dks i0;
   dv:.dbmaint.type.castAtom[tp cs?k0;defsRaw k0];
   defs:.dbmaint.mem.dset[defs;k0;dv];
   i0+:1;
   ];
  ];
 `env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage`defaults!(.bf.env;tn;cs;tp;ra;ha;tk;rd;hd;rp;up;stObj;defs)
 }

.bf.formatDefaultEntry:{[c;tc;v]
 cs:string c;
 if[tc="*";:"    ",(.j.j cs),": ",.j.j v];
 if[tc="b";:"    ",(.j.j cs,".b"),": ",.j.j v];
 if[tc="c";:"    ",(.j.j cs,".q"),": ",.j.j -3!v];
 if[tc="s";
  if[null v;:"    ",(.j.j cs,".q"),": ",.j.j -3!v];
  :"    ",(.j.j cs,".s"),": ",.j.j string v
  ];
 if[tc="S";
  if[0=count v;:"    ",(.j.j cs,".q"),": ",.j.j -3!v];
  :"    ",(.j.j cs,".S"),": ",.j.j string v
  ];
 if[tc in "hijef";
  if[null v;:"    ",(.j.j cs,".q"),": ",.j.j -3!v];
  :"    ",(.j.j cs,".",enlist tc),": ",.j.j v
  ];
 if[tc="d";
  if[null v;:"    ",(.j.j cs,".q"),": ",.j.j -3!v];
  :"    ",(.j.j cs,".d"),": ",.j.j string v
  ];
 "    ",(.j.j cs,".q"),": ",.j.j -3!v
 }

.bf.formatSchemaJson:{[row]
 st:.bf.storageType row`storage;
 lines:enlist "  \"tname\": ",.j.j string row`tname;
 lines,:enlist "  \"column\": ",.j.j "," sv string row`column;
 lines,:enlist "  \"tipe\": ",.j.j row`tipe;
 lines,:enlist "  \"rattr\": ",.j.j row`rattr;
 lines,:enlist "  \"hattr\": ",.j.j row`hattr;
 lines,:enlist "  \"storage.s\": ",.j.j string st;
 defs:$[(`defaults in key row) and 99h=type row`defaults;row`defaults;()!()];
 dks:(row`column) inter key defs;
 isStat:(row`tname) in key .bf.tstatus;
 isStat:$[isStat;`static=.bf.tstatus row`tname;0b];
 if[(0<count dks) or isStat;
  $[0=count dks;
   lines,:enlist "  \"defaults\": {}";
   [dEntries:{[row;defs;c] .bf.formatDefaultEntry[c;row[`tipe] row[`column]?c;defs c]}[row;defs;] each dks;
    dEntries:(-1_{x,","} each dEntries),enlist last dEntries;
    lines,:enlist "  \"defaults\": {\n",("\n" sv dEntries),"\n  }"]];
  ];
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

.bf.persistSchemaJson:{[row;opts]
 o:$[99h=type opts;opts;()!()];
 sdir:$[`schemaDir in key o;$[10h=type o`schemaDir;o`schemaDir;string o`schemaDir];.bf.schemaDir];
 if[0=count sdir;'`.bf.no_schema_dir];
 jStr:.bf.formatSchemaJson row;
 if[not @[{.j.k x; 1b};jStr;{0b}];'`.bf.schema_write_failed];
 sfile:.self.normPath[sdir],"/",string[row`tname],".json";
 tmpF:hsym `$sfile,".tmp";
 dstF:hsym `$sfile;
 wok:@[{[sd;tf;df;js] .dbmaint.mkdir sd; tf 1: "x"$js; df 1: "x"$js; @[hdel;tf;{()}]; 1b}[sdir;tmpF;dstF;];jStr;{[tf;e] @[hdel;tf;{()}]; 0b}[tmpF;]];
 if[not wok;'`.bf.schema_write_failed];
 sfile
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

.bt.add[`;`.bf.sendAlterSchema]{[allData]
 `topic`payload!(`.tick.alter.schema;allData)
 }
.bt.addOnlyBehaviour[`.bf.sendAlterSchema]`.bus.sendTweet;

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
 sfile:$[writeJson;.bf.persistSchemaJson[row;o];""];
 .bf.tstatus[tn]:`accepted;
 .bf.sfile[tn]:sfile;
 .bt.action[`.bf.sendAddSchema] row;
 `tname`storage`status`schemaFile!(tn;.bf.storage tn;`accepted;sfile)
 }

d).bf.accept
 Promote a `pending dynamic table to `accepted, write its pretty-printed external schema JSON under <schemaDir>/<tname>.json, and broadcast .tick.add.schema over the bus
 q) .bf.accept `exp_ledger

/ ============================================================================
/ Schema Evolution API: .bf.alter, 1-liners, .bf.diffSchema, .bf.redefine, .bf.inspect
/ ============================================================================

.bf.storageObj:{[st]
 $[st=`partition;`type`mode`partitionCol`partAttrCol`sortCol!(`partition;`auto;.bf.partition;`sym;`time);
   st=`splay;`type`mode`partitionCol`partAttrCol`sortCol!(`splay;`auto;.bf.partition;`sym;`time);
   `type`mode`partitionCol`partAttrCol`sortCol!`flat`auto``sym`time]
 }

.bf.setJobOpt:{[jid;o]
 .bf.jobOpts:(enlist 0Nj) _ (((enlist 0Nj)!enlist (::)),.bf.jobOpts),(enlist jid)!enlist o;
 }

.bf.delJobOpt:{[jid]
 if[jid in key .bf.jobOpts;.bf.jobOpts:(enlist jid) _ .bf.jobOpts];
 }

.bf.recordMigration:{[row]
 if[0=count .bf.migrations;
  `.bf.migrations insert row;
  :()
  ];
 .bf.migrations:flip cols[.bf.migrations]!{[c;col;v]
  if[(0h=type col) or c in `ops`partsAffected`schemaFile`reason;:1_({x,enlist y}/[enlist (::);col]),enlist v];
  col,v
  }'[cols .bf.migrations;value flip .bf.migrations;row];
 if[(.bf.maxJobs>0) and .bf.maxJobs<count .bf.migrations;
  .bf.migrations:(neg .bf.maxJobs) sublist .bf.migrations;
  ];
 }

.bf.alter:{[tn;ops;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[not .bf.allowAlter;'`.bf.alter_disabled];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 o:$[99h=type opts;opts;()!()];
 allowOpen:$[`allowOpenJob in key o;"b"$o`allowOpenJob;0b];
 if[(not allowOpen) and 0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 dryRun:$[`dryRun in key o;"b"$o`dryRun;0b];
 opsList:.dbmaint.mem.normOps ops;
 row:first select from .bf.schemas where tname=tn;
 stBefore:.bf.storage tn;
 defsBefore:$[tn in key .bf.defaults;.bf.defaults tn;()!()];
 tStat:.bf.tstatus tn;
 defWriteJson:tStat in `accepted`static;
 doWriteJson:$[`writeJson in key o;"b"$o`writeJson;defWriteJson];
 if[(not dryRun) and doWriteJson;
  sdirChk:$[`schemaDir in key o;$[10h=type o`schemaDir;o`schemaDir;string o`schemaDir];.bf.schemaDir];
  if[0=count sdirChk;'`.bf.no_schema_dir];
  ];
 dbArg:`storage`hdbDir`ptype`tname`cols`tipeStr`rattrStr`hattrStr`defaults`symFile`gz`archiveDir!(
  stBefore;.bf.hdb;.bf.partition;tn;row`column;row`tipe;row`rattr;row`hattr;defsBefore;.bf.symFile;.bf.zd;.bf.archive);
 t0:.z.P;
 res:@[{`ok`r`err!(1b;.dbmaint.table.alter . x;"")};(dbArg;opsList;o);{[e] `ok`r`err!(0b;()!();e)}];
 if[not res`ok;
  .bf.migSeq+:1j;
  .bf.recordMigration (.bf.migSeq;tn;`failed;opsList;stBefore;stBefore;0#`;0j;0j;dryRun;"";t0;.z.P;res`err);
  '`$res`err
  ];
 r:res`r;
 if[dryRun;
  :`ok`dryRun`tname`ops`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows!(
    1b;1b;tn;opsList;r`storageBefore;r`storageAfter;r`schemaBefore;r`schemaAfter;r`partsAffected;r`rowsAffected;r`coercedRows)
  ];
 mAfter:r`schemaAfter;
 stAfter:r`storageAfter;
 newRow:row;
 newRow[`column]:mAfter`column;
 newRow[`tipe]:mAfter`tipe;
 newRow[`rattr]:mAfter`rattr;
 newRow[`hattr]:mAfter`hattr;
 newRow[`defaults]:mAfter`defaults;
 newRow[`storage]:.bf.storageObj stAfter;
 / Update in-memory staging table cleanly (preserving staged rows if allowOpenJob)
 curTbl:get tn;
 $[0<count curTbl;
  [mBefore:r`schemaBefore;
   mr:.dbmaint.mem.alter[curTbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
   tn set mr`tbl];
  tn set .bf.emptyTbl[mAfter`column;mAfter`tipe]];
 .bf.upsertSchema newRow;
 .bf.rebuildMeta[];
 / Persist external schema JSON for accepted & static tables
 sfile:$[tn in key .bf.sfile;.bf.sfile tn;""];
 if[doWriteJson;
  sfile:.bf.persistSchemaJson[newRow;o];
  .bf.sfile[tn]:sfile;
  ];
 / Broadcast .hdb.reload and .tick.alter.schema
 doBroadcast:$[`broadcast in key o;"b"$o`broadcast;1b];
 if[doBroadcast and ((0<count r`partsAffected) or stBefore<>stAfter);
  act:$[stBefore<>stAfter;`convertStorage;`alter];
  .bt.action[`.bf.sendReload] `jobId`tname`part`partDir`storage`rows`action!(0j;tn;`;`;stAfter;r`rowsAffected;act);
  ];
 if[doBroadcast and tStat in `accepted`static;
  .bt.action[`.bf.sendAlterSchema] `alterUid`env`tname`schema`ops`storageBefore`storageAfter!(first -1?0Ng;.bf.env;tn;newRow;opsList;stBefore;stAfter);
  ];
 .bf.migSeq+:1j;
 mid:.bf.migSeq;
 .bf.recordMigration (mid;tn;`applied;opsList;stBefore;stAfter;r`partsAffected;r`rowsAffected;r`coercedRows;0b;sfile;t0;.z.P;"");
 `migId`tname`status`storageBefore`storageAfter`column`tipe`rattr`hattr`defaults`partsAffected`rowsAffected`coercedRows`schemaFile`backupDir!(
  mid;tn;`applied;stBefore;stAfter;mAfter`column;mAfter`tipe;mAfter`rattr;mAfter`hattr;mAfter`defaults;r`partsAffected;r`rowsAffected;r`coercedRows;sfile;r`backupDir)
 }

d).bf.alter
 Execute an atomic batch of schema-evolution ops on a managed table (pending, accepted, or static), migrating HDB data, persisting JSON, and broadcasting .hdb.reload/.tick.alter.schema
 q) .bf.alter[`trade;enlist `op`col`tipe`default!(`addCol;`fee;"f";0.001);()!()]

.bf.addCol:{[tn;col;tipe;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`col`tipe!(`addCol;col;tipe);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.addCol
 Add a column with type, optional default/rattr/hattr/after/before to a managed table and migrate existing HDB data
 q) .bf.addCol[`trade;`fee;"f";enlist[`default]!enlist 0.001]

.bf.renameCol:{[tn;oldCol;newCol;opts]
 o:$[99h=type opts;opts;()!()];
 .bf.alter[tn;enlist `op`oldCol`newCol!(`renameCol;oldCol;newCol);o]
 }

d).bf.renameCol
 Rename a column across schema metadata, on-disk HDB data, JSON, and live plant processes
 q) .bf.renameCol[`trade;`px;`price;()!()]

.bf.castCol:{[tn;col;newTipe;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`col`tipe!(`castCol;col;newTipe);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.castCol
 Change a column's type across schema metadata, on-disk HDB data, JSON, and live plant processes (supports fn, onError: `fail/`null/`default, default)
 q) .bf.castCol[`trade;`size;"f";()!()]

.bf.dropCol:{[tn;col;opts]
 o:$[99h=type opts;opts;()!()];
 .bf.alter[tn;enlist `op`col!(`dropCol;col);o]
 }

d).bf.dropCol
 Drop a column across schema metadata, on-disk HDB data, JSON, and live plant processes
 q) .bf.dropCol[`trade;`legacy;()!()]

.bf.setDefault:{[tn;col;val;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`col`default!(`setDefault;col;val);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.setDefault
 Set or clear a persistent column default value (pass fillNulls:1b in opts to backfill existing HDB nulls; clear:1b or val:(::) to remove)
 q) .bf.setDefault[`trade;`fee;0.001;enlist[`fillNulls]!enlist 1b]

.bf.setAttr:{[tn;col;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`col!(`setAttr;col);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.setAttr
 Update rattr and/or hattr on a column (re-sorting on-disk HDB when hattr changes)
 q) .bf.setAttr[`trade;`sym;`rattr`hattr!("g";"p")]

.bf.reorderCols:{[tn;newCols;opts]
 o:$[99h=type opts;opts;()!()];
 .bf.alter[tn;enlist `op`cols!(`reorderCols;newCols);o]
 }

d).bf.reorderCols
 Reorder columns across schema metadata, on-disk HDB data, JSON, and live plant processes
 q) .bf.reorderCols[`trade;`time`sym`price`size;()!()]

.bf.fnCol:{[tn;col;fn;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`col`fn!(`fnCol;col;fn);o];
 if[`newTipe in key op;op[`tipe]:op`newTipe];
 .bf.alter[tn;enlist op;o]
 }

d).bf.fnCol
 Transform a column in place using a custom q function (pass newTipe in opts if type changes; optional parts filter for data-only updates)
 q) .bf.fnCol[`trade;`price;{x*100.0};()!()]

.bf.copyCol:{[tn;srcCol;dstCol;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`srcCol`dstCol!(`copyCol;srcCol;dstCol);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.copyCol
 Duplicate an existing column to dstCol across schema metadata, on-disk HDB data, JSON, and live plant processes
 q) .bf.copyCol[`trade;`price;`raw_price;()!()]

.bf.convertStorage:{[tn;targetStorage;opts]
 o:$[99h=type opts;opts;()!()];
 op:.dbmaint.mem.dmerge[`op`storage!(`convertStorage;targetStorage);o];
 .bf.alter[tn;enlist op;o]
 }

d).bf.convertStorage
 Convert a managed table's HDB layout between `flat, `splay, and `partition (`keepPartCol, `partCol, `partVal)
 q) .bf.convertStorage[`exp_ledger;`flat;()!()]

.bf.inspect:{[tn]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 row:first select from .bf.schemas where tname=tn;
 st:.bf.storage tn;
 ins:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(.bf.hdb;st;.bf.partition;tn;.bf.symFile);
 tipeMatch:$[(row[`tipe]~ins`tipes);1b;
  (0=ins`totalRows) and (count[row`tipe]=count ins`tipes);
   all (row[`tipe]=ins`tipes) or (row[`tipe]="S") and "*"=ins`tipes;
  0b];
 inSync:$[not ins`exists;1b;(ins`consistent) and (row[`column]~ins`cols) and tipeMatch];
 `tname`status`storage`inSync`registeredCols`registeredTipe`diskExists`diskParts`diskConsistent`diskCols`diskTipes`drift`totalRows!(
  tn;.bf.tstatus tn;st;inSync;row`column;row`tipe;ins`exists;ins`parts;ins`consistent;ins`cols;ins`tipes;ins`drift;ins`totalRows)
 }

d).bf.inspect
 Inspect a managed table's on-disk HDB layout vs its registered bf schema, reporting any cross-partition or schema drift
 q) .bf.inspect `trade

.bf.diffSchema:{[tn;schemaOrSample;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[10h=type tn;tn:`$tn];
 if[not (-11h=type tn) and tn in key .bf.t;'`.bf.unknown_table];
 o:$[99h=type opts;opts;()!()];
 cur:first select from .bf.schemas where tname=tn;
 curSt:.bf.storage tn;
 / preserve existing storage unless explicitly specified in schemaOrSample or opts
 isDict:$[99h=type schemaOrSample;not 98h=type key schemaOrSample;0b];
 hasExpStorage:(`storage in key o) or $[isDict;`storage in key schemaOrSample;0b];
 hasExpRattr:(`rattr in key o) or $[isDict;`rattr in key schemaOrSample;0b];
 hasExpHattr:(`hattr in key o) or $[isDict;`hattr in key schemaOrSample;0b];
 hasExpDefs:(`defaults in key o) or $[isDict;`defaults in key schemaOrSample;0b];
 infOpts:$[hasExpStorage;o;.dbmaint.mem.dset[o;`storage;curSt]];
 tgt:.bf.inferSchema[tn;schemaOrSample;infOpts];
 curC:cur`column; curT:cur`tipe; curR:cur`rattr; curH:cur`hattr;
 curDefs:$[tn in key .bf.defaults;.bf.defaults tn;()!()];
 newC:tgt`column; newT:tgt`tipe; newR:tgt`rattr; newH:tgt`hattr; newDefs:tgt`defaults;
 tgtSt:.bf.storageType tgt`storage;
 ops:enlist (::);
 / 1. Explicit renames first (validate source keys & handle swap cycles via temp names)
 ren:$[`renames in key o;$[99h=type o`renames;o`renames;()!()];()!()];
 if[0<count ren;
  rks:key ren;
  if[not all rks in curC;'`.bf.unknown_column];
  rvals:{$[10h=type x;`$x;x]} each value ren;
  / stage colliding targets (e.g. a->b, b->a) through unique temporary column names
  stagePairs:();
  i0:0;
  while[i0<count rks;
   oc:rks i0; nc:rvals i0;
   if[oc<>nc;
    if[nc in curC;
     tmpC:`$"bf_ren_tmp_",string i0;
     while[(tmpC in curC) or tmpC in rvals;tmpC:`$string[tmpC],"x"];
     ops,:enlist `op`oldCol`newCol!(`renameCol;oc;tmpC);
     idx:curC?oc; curC:@[curC;idx;:;tmpC];
     if[oc in key curDefs;dv:curDefs oc;curDefs:(enlist oc) _ curDefs;curDefs:.dbmaint.mem.dset[curDefs;tmpC;dv]];
     stagePairs,:enlist (tmpC;nc);
     ];
    if[not nc in curC;
     ops,:enlist `op`oldCol`newCol!(`renameCol;oc;nc);
     idx:curC?oc; curC:@[curC;idx;:;nc];
     if[oc in key curDefs;dv:curDefs oc;curDefs:(enlist oc) _ curDefs;curDefs:.dbmaint.mem.dset[curDefs;nc;dv]];
     ];
    ];
   i0+:1;
   ];
  i0:0;
  while[i0<count stagePairs;
   sp:stagePairs i0; tmpC:sp 0; nc:sp 1;
   ops,:enlist `op`oldCol`newCol!(`renameCol;tmpC;nc);
   idx:curC?tmpC; curC:@[curC;idx;:;nc];
   if[tmpC in key curDefs;dv:curDefs tmpC;curDefs:(enlist tmpC) _ curDefs;curDefs:.dbmaint.mem.dset[curDefs;nc;dv]];
   i0+:1;
   ];
  ];
 / 2. Dropped columns
 toDrop:curC except newC;
 ins:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(.bf.hdb;curSt;.bf.partition;tn;.bf.symFile);
 hasDisk:ins`exists;
 hasDrops:0<count toDrop;
 reqAllowDrop:hasDrops and (hasDisk or not `pending=.bf.tstatus tn);
 if[hasDrops;
  i0:0;
  while[i0<count toDrop;
   ops,:enlist `op`col!(`dropCol;toDrop i0);
   i0+:1;
   ];
  keepIdx:where not curC in toDrop;
  curC:curC keepIdx; curT:curT keepIdx; curR:curR keepIdx; curH:curH keepIdx;
  ];
 / 3. Added columns
 toAdd:newC except curC;
 if[0<count toAdd;
  i0:0;
  while[i0<count toAdd;
   ac:toAdd i0;
   nidx:newC?ac;
   opA:`op`col`tipe!(`addCol;ac;newT nidx);
   if[hasExpRattr;opA[`rattr]:newR nidx];
   if[hasExpHattr;opA[`hattr]:newH nidx];
   if[ac in key newDefs;opA[`default]:newDefs ac];
   ops,:enlist opA;
   curC,:ac; curT,:newT nidx; curR,:newR nidx; curH,:newH nidx;
   i0+:1;
   ];
  ];
 / 4. Type casts, attr changes, and default changes on common columns
 common:curC inter newC;
 i0:0;
 while[i0<count common;
  cc:common i0;
  cidx:curC?cc; nidx:newC?cc;
  if[(curT cidx)<>newT nidx;
   opC:`op`col`tipe!(`castCol;cc;newT nidx);
   if[`onError in key o;opC[`onError]:o`onError];
   ops,:enlist opC;
   curT:@[curT;cidx;:;newT nidx];
   ];
  if[(hasExpRattr and (curR cidx)<>newR nidx) or (hasExpHattr and (curH cidx)<>newH nidx);
   opAt:`op`col!(`setAttr;cc);
   if[hasExpRattr;opAt[`rattr]:newR nidx];
   if[hasExpHattr;opAt[`hattr]:newH nidx];
   ops,:enlist opAt;
   ];
  if[hasExpDefs;
   if[cc in key newDefs;
    if[(not cc in key curDefs) or not (curDefs cc)~newDefs cc;
     ops,:enlist `op`col`default!(`setDefault;cc;newDefs cc);
     ];
    ];
   if[(not cc in key newDefs) and cc in key curDefs;
    ops,:enlist `op`col`clear!(`setDefault;cc;1b);
    ];
   ];
  i0+:1;
  ];
 / 5. Reorder columns if order differs
 if[not curC~newC;
  ops,:enlist `op`cols!(`reorderCols;newC);
  ];
 / 6. Storage conversion if explicitly changed
 if[hasExpStorage and curSt<>tgtSt;
  opS:`op`storage!(`convertStorage;tgtSt);
  if[`keepPartCol in key o;opS[`keepPartCol]:o`keepPartCol];
  if[`partCol in key o;opS[`partCol]:o`partCol];
  if[`partVal in key o;opS[`partVal]:o`partVal];
  ops,:enlist opS;
  ];
 ops:1_ops;
 `tname`ops`hasDrops`requiresAllowDrop`hasDiskData`currentSchema`targetSchema!(tn;ops;hasDrops;reqAllowDrop;hasDisk;cur;tgt)
 }

d).bf.diffSchema
 Compare a managed table's current schema against a new schema dict or sample table and return the inferred op plan without mutating anything
 q) .bf.diffSchema[`trade;([]time:0#0Np;sym:`$();price:0#0f;size:0#0j;fee:0#0f);()!()]

.bf.redefine:{[tn;schemaOrSample;opts]
 if[0=count .bf.hdb;'`.bf.not_initialized];
 if[not .bf.allowAlter;'`.bf.alter_disabled];
 o:$[99h=type opts;opts;()!()];
 diff:.bf.diffSchema[tn;schemaOrSample;o];
 dryRun:$[`dryRun in key o;"b"$o`dryRun;0b];
 allowDrop:$[`allowDrop in key o;"b"$o`allowDrop;0b];
 if[(not dryRun) and diff[`requiresAllowDrop] and not allowDrop;'`.bf.drop_not_allowed];
 if[0=count diff`ops;
  :`tname`status`ops!(diff`tname;`unchanged;())
  ];
 .bf.alter[diff`tname;diff`ops;o]
 }

d).bf.redefine
 Declaratively evolve a managed table to match a new schema dict or sample table (infers addCol/castCol/reorderCols/setAttr/setDefault/renames; guards implicit drops via allowDrop:1b; supports dryRun:1b)
 q) .bf.redefine[`exp_ledger;newSample;enlist[`renames]!enlist enlist[`old_c]!enlist `new_c]

.bf.defaultEvolveOpts:{ `missingCols`extraCols`typeCoerce!`error`error`error }

.bf.parseEvolveOpts:{[o]
 isEv:$[99h=type o;$[`evolve in key o;"b"$o`evolve;0b];0b];
 base:$[isEv;`missingCols`extraCols`typeCoerce!`default`addCol`safeCast;.bf.defaultEvolveOpts[]];
 if[99h=type o;
  if[`missingCols in key o;base[`missingCols]:$[10h=type o`missingCols;`$o`missingCols;o`missingCols]];
  if[`extraCols in key o;base[`extraCols]:$[10h=type o`extraCols;`$o`extraCols;o`extraCols]];
  if[`typeCoerce in key o;base[`typeCoerce]:$[10h=type o`typeCoerce;`$o`typeCoerce;o`typeCoerce]];
  ];
 if[not base[`missingCols] in `error`default;'`.bf.invalid_evolve_opt];
 if[not base[`extraCols] in `error`drop`addCol;'`.bf.invalid_evolve_opt];
 if[not base[`typeCoerce] in `error`safeCast;'`.bf.invalid_evolve_opt];
 base
 }

.bf.normDataOpts:{[tn0;data;eOpts]
 cs:.bf.c tn0;
 if[99h=type data;if[98h=type key data;data:0!data]];
 tbl:$[98h=type data;data;
       99h=type data;$[0=count data;'`.bf.schema_mismatch;
         (0<=min type each value data) and 1=count distinct count each value data;flip data;
         enlist data];
       0h=type data;$[count[cs]=count data;((10b!(flip;enlist)) 0<=min type@'data) cs!data;'`.bf.schema_mismatch];
       '`.bf.schema_mismatch];
 / 1. Pre-validate missingCols & existing-column types BEFORE auto-adding extraCols (atomic push!)
 extras:cols[tbl] except cs;
 missing:cs except cols tbl;
 if[(0<count extras) and `error=eOpts`extraCols;'`.bf.schema_mismatch];
 if[(0<count missing) and `error=eOpts`missingCols;'`.bf.schema_mismatch];
 row0:first select from .bf.schemas where tname=tn0;
 / Validate/coerce existing columns in tbl before any schema/HDB mutation
 present:cs inter cols tbl;
 if[0<count present;
  d0:flip tbl;
  i0:0;
  while[i0<count present;
   col0:present i0;
   dstT:row0[`tipe] row0[`column]?col0;
   v:d0 col0;
   if[0<count v;
    srcT:.dbmaint.type.inferCol v;
    if[srcT<>dstT;
     if[`error=eOpts`typeCoerce;'`.bf.schema_mismatch];
     if[not .dbmaint.type.safeWiden[srcT;dstT];'`.bf.schema_mismatch];
     cr:.dbmaint.type.castCol[srcT;dstT;v;enlist[`onError]!enlist `fail];
     if[not cr`ok;'`.bf.schema_mismatch];
     d0[col0]:cr`vec;
     ];
    ];
   i0+:1;
   ];
  tbl:flip d0;
  ];
 / 2. Extra columns handling (safe now that existing cols are validated!)
 if[0<count extras;
  ec:eOpts`extraCols;
  if[ec=`drop;tbl:![tbl;();0b;extras]];
  if[ec=`addCol;
   if[not .bf.allowAlter;'`.bf.alter_disabled];
   addOps:{[tbl;c] `op`col`tipe!(`addCol;c;.dbmaint.type.inferCol tbl c)}[tbl;] each extras;
   .bf.alter[tn0;addOps;enlist[`allowOpenJob]!enlist 1b];
   cs:.bf.c tn0;
   ];
  ];
 / 3. Missing columns fill with defaults/nulls
 if[0<count missing;
  row:first select from .bf.schemas where tname=tn0;
  defs:$[tn0 in key .bf.defaults;.bf.defaults tn0;()!()];
  n:count tbl;
  d:flip tbl;
  i0:0;
  while[i0<count missing;
   col0:missing i0;
   tc:row[`tipe] row[`column]?col0;
   dv:$[col0 in key defs;defs col0;(::)];
   d:d,(enlist col0)!enlist .dbmaint.type.fillVec[tc;dv;n];
   i0+:1;
   ];
  tbl:flip d;
  ];
 if[not (all cs in cols tbl) and (count cs)=count cols tbl;'`.bf.schema_mismatch];
 cs#tbl
 }

.bf.normData:{[tname;data] .bf.normDataOpts[tname;data;.bf.defaultEvolveOpts[]] }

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
  .bf.delJobOpt r`jobId;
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
 eOpts:.bf.parseEvolveOpts o;
 if[0<count select from .bf.jobs where tname=tn, status=`open;'`.bf.table_locked];
 if[(mode=`newOnly) and not ()~key .bf.tablePath[pv;tn];'`.bf.partition_exists];
 delete from tn;
 .bf.seq+:1j;
 jid:.bf.seq;
 .bf.setJobOpt[jid;eOpts];
 .bf.insertJob (jid;tn;pv;pdirSym;mode;`open;0j;.z.w;.z.P;0np;allowEmpty;"");
 .bf.pruneJobs[];
 `jobId`tname`part`partDir`storage`mode`status!(jid;tn;pv;pdirSym;st;mode;`open)
 }

d).bf.register
 Register a new backfill job for (tname; part; opts) supporting `partition (`date/`month/`year/`int), `splay (part:`), and `flat (part:`) tables, plus opt-in push evolution (evolve:1b or missingCols/extraCols/typeCoerce)
 q) .bf.register[`trade;2025.01m;`replace]

.bf.push:{[jid;data]
 jid:.bf.normJobId jid;
 m:select from .bf.jobs where jobId=jid, status=`open;
 if[0=count m;'`.bf.unknown_or_closed_job];
 job:first m;
 eOpts:$[jid in key .bf.jobOpts;.bf.jobOpts jid;.bf.defaultEvolveOpts[]];
 tbl:.bf.normDataOpts[job`tname;data;eOpts];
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
  .bf.delJobOpt jid;
  update status:`failed, etime:.z.P, reason:enlist wr`err from `.bf.jobs where jobId=jid;
  .bt.stdOut0[`error;`bf] .bt.print["backfill write failed for job %0 (%1/%2): %3"] (jid;pdirSym;tn;wr`err);
  '`.bf.write_failed
  ];
 wcnt:wr`rows;
 delete from tn;
 .bf.delJobOpt jid;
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
 .bf.delJobOpt jid;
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
