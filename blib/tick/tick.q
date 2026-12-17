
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
