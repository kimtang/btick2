
d)lib %btick2%/qlib/tidyq/tidyq.q
 Reshape tables between long and wide formats via .tidyq.dcast (pivot) and .tidyq.melt (unpivot).
 q) .import.require `tidyq

.import.require`util;

.tidyq.summary:{ `dcast`melt }

d).tidyq.summary
 Return the list of public functions provided by tidyq
 q) .tidyq.summary[]

.tidyq.dcast1:{[k;p0;t0]
 a:((),`$.bt.print[p0`cls] t0)!value p0`afunc;
 k xkey ?[;();1b;(k!k),a] flip (cols[t0] except p0`acls)#t0
 }

.tidyq.dcast0:{[t;k;p0]
 (uj) over .tidyq.dcast1[k;p0;]@'p0[`acls] xasc 0!p0[`acls] xgroup t
 }

.tidyq.dcast:{[t;ids;formula]
 k:key .util.parsea ids;
 if[0=count t;:?[0!t;();0b;k!k]];
 p:(`cls`func!trim each "~~" vs) @'"||" vs formula;
 p:update acls:{`$s where 1=til[count s:"%" vs x] mod 2}@'cls from p;
 p:update afunc:.util.parsea@'func from p;
 (key?[t;();k!k;()]) lj (uj) over .tidyq.dcast0[t;k;]@'p
 }

d).tidyq.dcast
 Pivot a long table into a wide table keyed on ids using "col_%k1%_%k2% ~~ expr || ..." vector formulas
 q) .tidyq.dcast[tbl;"date,sym";"price_%side% ~~ price || size_%side% ~~ size"]

.tidyq.melt0:{[t;k;tcols;p0]
 matched:select from tcols where cls1 in p0`bcls;
 if[0=count matched;:()];
 lst:{[t;k;p0;tcols0]
  ![;();0b;.util.parsea p0`cls] ?[t;enlist(not null@;tcols0`cls);0b;] (k!k),((!) . 1#/:tcols0`cls1`cls),((),p0`acls)!1#/:1_tcols0`cls0
  }[t;k;p0]@'matched;
 nlst:first 1#0#lst 0;
 nkey:key[nlst] except k,p0`acls;
 nlst:@[nlst;nkey;:;count[nkey]#{}];
 1_0!?[;();{x!x} k,p0`acls;()] raze @[lst;0;{y,x};nlst]
 }

.tidyq.melt:{[t;ids;formula]
 k:key .util.parsea (),ids;
 if[0=count t;:0!t];
 t:0!t;
 p:(`cls`func!trim each "~~" vs) @'"||" vs formula;
 p:update acls:{`$s where 1=til[count s:"%" vs x] mod 2}@'func from p;
 p:update bcls:{`$first "_" vs x}@'func from p;
 tcols:([]cls:cols t);
 tcols:select from tcols where not cls in k;
 tcols:update cls0:`${"_" vs x}@'string cls from tcols;
 tcols:update cls1:cls0[;0] from tcols;
 parts:.tidyq.melt0[t;k;tcols;]@'p;
 parts:parts where 98h=type each parts;
 if[0=count parts;:?[t;();0b;k!k]];
 {[x;y] (k xkey x) uj (k:cols[x] inter cols[y]) xkey y} over parts
 }

d).tidyq.melt
 Unpivot a wide table back into long format using "val,dim1,dim2 ~~ prefix_%dim1%_%dim2% || ..." formulas
 q) .tidyq.melt[wide;"date,sym";"price,side ~~ price_%side% || size,side ~~ size_%side%"]
