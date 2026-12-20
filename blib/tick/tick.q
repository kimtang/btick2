
d)lib %btick2%/blib/tick/tick.q
 Core tick helpers for timestamping (.tick.addTime), dating (.tick.addDate), and normalizing incoming row lists/dicts into tables (.tick.addCols).
 q) .import.require `tick

.tick.summary:{ `addTime`addDate`addCols }

d).tick.summary
 Return the list of core tick helper functions
 q) .tick.summary[]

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
