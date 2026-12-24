
d)lib %btick2%/blib/tick/tick.q
 Core tick helpers for timestamping (.tick.addTime), dating (.tick.addDate), normalizing incoming row lists/dicts into tables (.tick.addCols), schema upsert, and in-memory schema-alter application.
 q) .import.require `tick

.import.require`dbmaint;

.tick.clock:`local

.tick.summary:{ `addTime`addDate`addCols`normClock`resolveClock`todayFor`today`eodScheduleAt`unwrapSchemas`unwrapAlters`upsertSchema`applyAlterTbl }

d).tick.summary
 Return the list of core tick helper functions
 q) .tick.summary[]

.tick.normClock:{[c]
 if[10h=type c;c:`$trim c];
 if[11h=type c;c:first c];
 $[(-11h=type c) and c in `local`utc;c;`local]
 }

d).tick.normClock
 Normalize a clock specification to `local or `utc (defaulting to `local)
 q) .tick.normClock `utc

.tick.resolveClock:{[proc0]
 if[not 99h=type proc0;:`local];
 aClk:@[{x[`arg;`tick;`clock]};proc0;`];
 if[10h=type aClk;if[0<count trim aClk;:.tick.normClock aClk]];
 if[-11h=type aClk;if[not null aClk;:.tick.normClock aClk]];
 if[`clock in key proc0;:.tick.normClock proc0`clock];
 `local
 }

d).tick.resolveClock
 Resolve partition/EOD clock (`local or `utc) from proc0.arg.tick.clock, falling back to env-level proc0.clock and `local
 q) .tick.resolveClock .self.proc

.tick.todayFor:{[clk] $[clk=`utc;.z.d;.z.D] }

d).tick.todayFor
 Return the current date for clock clk (`utc -> .z.d, `local -> .z.D)
 q) .tick.todayFor `utc

.tick.today:{[] .tick.todayFor .tick.clock }

d).tick.today
 Return the current date according to .tick.clock (`utc -> .z.d, `local -> .z.D)
 q) .tick.today[]

.tick.eodScheduleAt:{[dt;eodT;clk]
 target:("p"$dt)+"n"$eodT;
 $[clk=`utc;target+(.z.P-.z.p);target]
 }

d).tick.eodScheduleAt
 Convert an EOD (date; time) in clock clk (`local or `utc) to the local .z.P timestamp expected by .bt.tme
 q) .tick.eodScheduleAt[.z.d;23:59:59.999;`utc]

.tick.addTime0:()!()
.tick.addTime0[0h]:{[data] enlist[.z.p],data }
.tick.addTime0[98h]:{[data] `time xcols update time:.z.p from data }
.tick.addTime0[99h]:{[data] (distinct `time,key data)#@[;`time;:;.z.p] (.bt.md[`]{}),data }
.tick.addTime:{[data] .tick.addTime0[$[type[data] in 0 98 99h;type data;0h]] data }

d).tick.addTime
 Prepend or set the current timestamp (.z.p) on a list, table, or dictionary
 q) .tick.addTime ([]sym:`a`b;px:1 2f)

.tick.addDate0:()!()
.tick.addDate0[0h]:{[data] enlist[.z.d],data }
.tick.addDate0[98h]:{[data] `date xcols update date:.z.d from data }
.tick.addDate0[99h]:{[data] (distinct `date,key data)#@[data;`date;:;.z.d] }
.tick.addDate:{[data] .tick.addDate0[$[type[data] in 0 98 99h;type data;0h]] data }

d).tick.addDate
 Prepend or set the current date (.z.d) on a list, table, or dictionary
 q) .tick.addDate ([]sym:`a`b;px:1 2f)

.tick.addCols0:()!()
.tick.addCols0[0h]:{[tname;data] m:(10b!(flip;enlist)) 0<=min type@'data; m .tick.c[tname]!data }
.tick.addCols0[98h]:{[tname;data] data }
.tick.addCols0[99h]:{[tname;data] enlist data }
.tick.addCols:{[tname;data] .tick.addCols0[type data][tname;data] }

d).tick.addCols
 Normalize a list, dictionary, or table into a table keyed to .tick.c[tname] columns
 q) .tick.addCols[`trade;(1 2;3 4)]

.tick.unwrapSchemas:{[allData]
 if[98h=type allData;:allData];
 if[not 99h=type allData;:()];
 if[`payload in key allData;
  p:allData`payload;
  if[98h=type p;:p];
  if[99h=type p;:enlist p];
  if[0h=type p;:raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each p];
  :()
  ];
 if[`tname in key allData;:enlist allData];
 ()
 }

d).tick.unwrapSchemas
 Normalize a direct schema dict/table or bus tweet payload into a list/table of schema records
 q) .tick.unwrapSchemas `topic`payload!(`.tick.add.schema;enlist `env`tname!(`dev;`quote))

.tick.upsertSchema:{[tbl;r]
 keep:select from tbl where not (env=r`env) and tname=r`tname;
 row:cols[tbl]#r;
 if[0=count keep;:enlist row];
 flip cols[keep]!{[c;col;v]
  if[(0h=type col) or 98h=type col;:1_({x,enlist y}/[enlist (::);col]),enlist v];
  if[(neg type col)<>type v;:1_({x,enlist y}/[enlist (::);col]),enlist v];
  col,v
  }'[cols keep;value flip keep;value row]
 }

d).tick.upsertSchema
 Safely upsert a schema record dict into a .tick.schemas table even when storage/upd columns contain heterogeneous dicts
 q) .tick.upsertSchema[.tick.schemas;row]

.tick.unwrapAlters:{[allData]
 if[98h=type allData;:{x} each allData];
 if[not 99h=type allData;:()];
 if[`payload in key allData;
  p:allData`payload;
  if[98h=type p;:{x} each p];
  if[99h=type p;:enlist p];
  if[0h=type p;:raze {[x] $[98h=type x;{x} each x;99h=type x;enlist x;()]} each p];
  :()
  ];
 if[all `tname`schema`ops in key allData;:enlist allData];
 ()
 }

d).tick.unwrapAlters
 Normalize a direct alter event dict or bus .tick.alter.schema tweet payload into a list of alter event dicts
 q) .tick.unwrapAlters `topic`payload!(`.tick.alter.schema;enlist alterEvt)

.tick.applyAlterTbl:{[tbl;oldRow;ops;hasInt]
 opsList:.dbmaint.mem.normOps ops;
 memOps:opsList where not {k:x`op; if[10h=type k;k:`$k]; k=`convertStorage} each opsList;
 if[0=count memOps;:tbl];
 oldM:.dbmaint.mem.normMeta `column`tipe`rattr`hattr`defaults!(
  oldRow`column;oldRow`tipe;
  $[`rattr in key oldRow;oldRow`rattr;count[oldRow`column]#"*"];
  $[`hattr in key oldRow;oldRow`hattr;count[oldRow`column]#"*"];
  $[`defaults in key oldRow;oldRow`defaults;()!()]);
 if[hasInt and `int in cols tbl;
  intV:tbl`int;
  t0:![tbl;();0b;enlist `int];
  r:.dbmaint.mem.alter[t0;memOps;enlist[`meta]!enlist oldM];
  :flip (enlist[`int]!enlist intV),flip r`tbl
  ];
 r:.dbmaint.mem.alter[tbl;memOps;enlist[`meta]!enlist oldM];
 r`tbl
 }

d).tick.applyAlterTbl
 Apply schema-evolution ops in place to an in-memory table (optionally preserving a prepended replay `int column)
 q) .tick.applyAlterTbl[tbl;oldRow;ops;0b]
