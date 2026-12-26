
d)lib %btick2%/qlib/dbmaint/dbmaint.q
 On-disk kdb+ HDB maintenance and Unix-like file helpers (partitioned, splayed, flat, and par.txt saves/sorts plus ls, touch, mkdir, cp, rm, head, tail).
 q) .import.require `dbmaint

.dbmaint.summary:{ `ls`touch`mkdir`rm`cp`head`tail`save`sortOnly`col`table`mem`defaultZd`hdb }

d).dbmaint.summary
 Return the list of public functions provided by dbmaint
 q) .dbmaint.summary[]

.dbmaint.carg:{[arg]
 if[10h=abs type arg;arg:`$.self.normPath arg];
 if[11h=type arg;arg:`$"/" sv {(),x}@'string arg];
 if[-11h=type arg;arg:`$.self.normPath string arg];
 if[not ":"=first string arg;arg:hsym arg];
 arg
 }

.dbmaint.ls0:{[arg;n]
 arg:.dbmaint.carg arg;
 allFiles:$[null n;.os.tree;.os.treen[n]] arg;
 allFiles:update mode:`folder from allFiles where child in parent;
 allFiles:update mode:`file from allFiles where null mode,{x ~ key x}@'fullPath;
 allFiles:update mode:`folder from allFiles where null mode;
 allFiles
 }

.dbmaint.ls:{[arg] .dbmaint.ls0[arg] 0ni }

d).dbmaint.ls
 Recursively list files and folders under arg with a mode (`file|`folder) column
 q) .dbmaint.ls "dontcare/abc"
 q) .dbmaint.ls `:dontcare/abc

.dbmaint.touch:{[arg]
 arg:.dbmaint.carg arg;
 arg 0: ()
 }

d).dbmaint.touch
 Create an empty file (and parent directories) at arg
 q) .dbmaint.touch "dontcare/abc.txt"

.dbmaint.mkdir:{[arg]
 arg:.dbmaint.carg arg;
 (f:.Q.dd[arg;`dontcare]) set 1;
 hdel f;
 arg
 }

d).dbmaint.mkdir
 Create a directory (and parent directories) at arg
 q) .dbmaint.mkdir "dontcare/abc"

.dbmaint.rm:{[arg]
 arg:.dbmaint.carg arg;
 if[()~key arg;:()];
 allFiles:.os.tree arg;
 files:select from allFiles where not child in parent;
 files:select from files where {x ~ key x}@'fullPath;
 hdel @'files`fullPath;
 folders:select from allFiles where not fullPath in files`fullPath;
 hdel @'exec fullPath from `child xdesc folders;
 allFiles
 }

d).dbmaint.rm
 Recursively remove a file or directory tree (no-op if arg does not exist)
 q) .dbmaint.rm "dontcare/abc"

.dbmaint.head0:{[arg;n]
 arg:.dbmaint.carg arg;
 if[(n<=0) or not arg~key arg;:()];
 mcnt:hcount arg;
 if[0=mcnt;:()];
 x:{[arg;x] @[;2;,;a+where("x"$"\n")=r] @[;1;+;count r] @[x;0;,;] r:read1 (arg;a:x 1;100000) }[arg]/[{[n;mcnt;x]not (mcnt<=count x 0) or n<=-1+count x 2 }[n;mcnt];(();0;0#0)];
 lines:"\n" vs ssr["c"$x 0;"\r";""];
 (n & count lines)#lines
 }

d).dbmaint.head0
 Read the first n lines of file arg
 q) .dbmaint.head0["dontcare.txt";5]

.dbmaint.head:{[arg] .dbmaint.head0[arg;10] }

d).dbmaint.head
 Read the first 10 lines of file arg
 q) .dbmaint.head "dontcare.txt"

.dbmaint.tail0:{[arg;n]
 arg:.dbmaint.carg arg;
 if[(n<=0) or not arg~key arg;:()];
 mcnt:hcount arg;
 if[0=mcnt;:()];
 x:{[arg;x] @[;2;{y,x};a+where("x"$"\n")=r] @[;1;:;a] @[x;0;{y,x};] r:read1 (arg;a:max 0,x[1] - 100000;d:min x[1],100000) }[arg]/[{[n;mcnt;x]not (mcnt<=count x 0) or n<=-1+count x 2 }[n;mcnt];(();mcnt;0#0)];
 lines:"\n" vs ssr["c"$x 0;"\r";""];
 if[(0<count lines) and ""~last lines;lines:-1_lines];
 (neg n & count lines)#lines
 }

d).dbmaint.tail0
 Read the last n lines of file arg
 q) .dbmaint.tail0["dontcare.txt";5]

.dbmaint.tail:{[arg] .dbmaint.tail0[arg;10] }

d).dbmaint.tail
 Read the last 10 lines of file arg
 q) .dbmaint.tail "dontcare.txt"

.dbmaint.cp:{[from0;to0]
 from0:.dbmaint.carg from0;
 to0:.dbmaint.carg to0;
 to0 1: read1 from0
 }

d).dbmaint.cp
 Copy file from0 to to0
 q) .dbmaint.cp["src.txt";"dst.txt"]

.dbmaint.partition:{[arg;storage;data]
 storage:(`mode`partAttrCol`sortCol!```),storage;
 data:.Q.ens[arg`dir;data;arg`symFile];
 data1:0!(storage`partitionCol) xgroup data;
 if[`partitionColDefault in key storage;.dbmaint.partition1[arg;storage]flip 0#data];
 raze .dbmaint.partition0[arg;storage]@'data1
 }

.dbmaint.partition0:{[arg;storage;data2]
 storage[`path]:.Q.dd[arg`dir;(.dbmaint.part.fmtDir data2 storage`partitionCol),arg`tblName];
 if[`replace=storage`mode;.dbmaint.rm storage`path];
 k:key data3:(storage`partitionCol)_data2;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 if[0<count k1; ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;data2;k2] @[get;.Q.dd[storage`path;k2];()],data2 k2}[arg;storage;data2]@'k1];
 if[0=count k1; ind:til @[{count get x};.Q.dd[storage`path;k 0];0] + count data2 k 0];
 if[storage[`partAttrCol] in k; (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()],data3[storage`partAttrCol]) ind;];
 .Q.dd[storage`path;`.d] set k;
 .Q.dd[storage`path;`.d],{[arg;storage;ind;data2;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()],data2 k0) ind }[arg;storage;ind;data2]@'k except storage`partAttrCol
 }

.dbmaint.partition1:{[arg;storage;data2]
 storage[`path]:.Q.dd[arg`dir;(storage`partitionColDefault),arg`tblName];
 if[not ()~key storage`path;:()];
 k:exec c from data3:{([]c:key x;v:value x)}(storage`partitionCol)_data2;
 data3:update path:.Q.dd'[storage`path;c] from data3;
 data3:data3,enlist `c`v`path!(`.d;k;.Q.dd[storage`path;`.d]);
 select path set'v from data3
 }

.dbmaint.splay:{[arg;storage;data]
 storage:(`mode`partitionCol`partAttrCol`sortCol!````),storage;
 data:.Q.ens[arg`dir;data;arg`symFile];
 if[not null storage`partitionCol;
  data1:0!(storage`partitionCol) xgroup data;
  if[`partitionColDefault in key storage;.dbmaint.splay1[arg;storage]flip 0#data];
  ];
 if[null storage`partitionCol;data1:enlist flip data;];
 raze .dbmaint.splay0[arg;storage]@'data1
 }

.dbmaint.splay0:{[arg;storage;data2]
 if[null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg`tblName;];
 if[not null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg[`tblName],data2 storage`partitionCol;];
 if[`replace=storage`mode;.dbmaint.rm storage`path];
 k:key data3:(storage`partitionCol)_data2;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 if[0<count k1; ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;data2;k2] @[get;.Q.dd[storage`path;k2];()],data2 k2}[arg;storage;data2]@'k1];
 if[0=count k1; ind:til @[{count get x};.Q.dd[storage`path;k 0];0] + count data2 k 0];
 if[storage[`partAttrCol] in k; (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()],data3[storage`partAttrCol]) ind;];
 .Q.dd[storage`path;`.d] set k;
 .Q.dd[storage`path;`.d],{[arg;storage;ind;data2;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()],data2 k0) ind }[arg;storage;ind;data2]@'k except storage`partAttrCol
 }

.dbmaint.splay1:{[arg;storage;data2]
 storage[`path]:.Q.dd[arg`dir;arg[`tblName],storage`partitionColDefault];
 if[not ()~key storage`path;:()];
 k:exec c from data3:{([]c:key x;v:value x)}(storage`partitionCol)_data2;
 data3:update path:.Q.dd'[storage`path;c] from data3;
 data3:data3,enlist `c`v`path!(`.d;k;.Q.dd[storage`path;`.d]);
 select path set'v from data3
 }

.dbmaint.flat:{[arg;storage;data]
 storage:(`mode`partitionCol`partAttrCol`sortCol!````),storage;
 data:.Q.ens[arg`dir;data;arg`symFile];
 if[not null storage`partitionCol;
  data1:0!(storage`partitionCol) xgroup data;
  if[`partitionColDefault in key storage;.dbmaint.flat1[arg;storage]flip 0#data];
  ];
 if[null storage`partitionCol;data1:enlist flip data;];
 raze .dbmaint.flat0[arg;storage]@'data1
 }

.dbmaint.flat0:{[arg;storage;data2]
 if[null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg`tblName;];
 if[not null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg[`tblName],data2 storage`partitionCol;];
 if[`replace=storage`mode;.dbmaint.rm storage`path];
 k:key data3:(storage`partitionCol)_data2;
 data4:flip data3;
 if[not ()~key storage`path; data4:data4,get storage`path];
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 if[0<count k1; data4:k1 xasc data4];
 if[storage[`partAttrCol] in k; data4:![data4;();0b;(1#storage`partAttrCol)!enlist (`p#;storage`partAttrCol)]];
 (storage[`path],arg`gz) set data4
 }

.dbmaint.flat1:{[arg;storage;data2]
 storage[`path]:.Q.dd[arg`dir;arg[`tblName],storage`partitionColDefault];
 if[not ()~key storage`path;:()];
 k:exec c from data3:{([]c:key x;v:value x)}(storage`partitionCol)_data2;
 data3:update path:.Q.dd'[storage`path;c] from data3;
 data3:data3,enlist `c`v`path!(`.d;k;.Q.dd[storage`path;`.d]);
 select path set'v from data3
 }

.dbmaint.par:{[arg;storage;data]
 storage:(`mode`partAttrCol`sortCol!```),storage;
 data:.Q.ens[arg`dir;data;arg`symFile];
 data1:0!(storage`partitionCol) xgroup data;
 if[`partitionColDefault in key storage;.dbmaint.par1[arg;storage]flip 0#data];
 raze .dbmaint.par0[arg;storage]@'data1
 }

.dbmaint.par0:{[arg;storage;data2]
 if[not ":"=first string storage`dir; storage[`dir]:hsym storage`dir];
 storage[`path]:.Q.dd[storage`dir;(.dbmaint.part.fmtDir data2 storage`partitionCol),arg`tblName];
 if[`replace=storage`mode;.dbmaint.rm storage`path];
 k:key data3:(storage`partitionCol)_data2;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 if[0<count k1; ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;data2;k2] @[get;.Q.dd[storage`path;k2];()],data2 k2}[arg;storage;data2]@'k1];
 if[0=count k1; ind:til @[{count get x};.Q.dd[storage`path;k 0];0] + count data2 k 0];
 if[storage[`partAttrCol] in k; (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()],data3[storage`partAttrCol]) ind;];
 .Q.dd[storage`path;`.d] set k;
 r0:.Q.dd[storage`path;`.d],{[arg;storage;ind;data2;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()],data2 k0) ind }[arg;storage;ind;data2]@'k except storage`partAttrCol;
 if[not p~key p:.Q.dd[arg`dir;`par.txt];p 0:();];
 if[not (`$s:1_string storage`dir) in `$r:read0 p;p 0: r,enlist s];
 r0
 }

.dbmaint.par1:{[arg;storage;data2]
 if[not ":"=first string storage`dir; storage[`dir]:hsym storage`dir];
 storage[`path]:.Q.dd[storage`dir;(storage`partitionColDefault),arg`tblName];
 if[not ()~key storage`path;:()];
 k:exec c from data3:{([]c:key x;v:value x)}(storage`partitionCol)_data2;
 data3:update path:.Q.dd'[storage`path;c] from data3;
 data3:data3,enlist `c`v`path!(`.d;k;.Q.dd[storage`path;`.d]);
 select path set'v from data3
 }

.dbmaint.save:{[arg;data]
 if[not 99h=type arg;:(`dir`tblName`symFile`gz!`:demo1`demoTbl`sym,enlist .dbmaint.defaultZd[]),.bt.md[`storage]`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time];
 if[not all `dir`tblName`storage in key arg;'`.dbmaint.save.missing_arg];
 if[not arg[`storage;`type] in `partition`splay`flat`par;'`.dbmaint.save.wrong_arg];
 arg:(`symFile`gz!(`sym;.dbmaint.defaultZd[])),arg;
 arg[`dir]:.dbmaint.carg arg`dir;
 .dbmaint[arg[`storage]`type][arg;storage:arg`storage;data]
 }

d).dbmaint.save
 Save table data to disk in `partition, `splay, `flat, or `par format with enumeration, sorting, `p# attribute, and compression
 q) .dbmaint.save[arg] data

.dbmaint.sortOnly:{[arg;data0]
 if[not 99h=type arg;:(`dir`tblName`symFile`gz!`:demo1`demoTbl`sym,enlist .dbmaint.defaultZd[]),.bt.md[`storage]`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time];
 if[not all `dir`tblName`storage in key arg;'`.dbmaint.sortOnly.missing_arg];
 if[not arg[`storage;`type] in `partition`splay`flat`par;'`.dbmaint.sortOnly.wrong_arg];
 arg:(`symFile`gz!(`sym;.dbmaint.defaultZd[])),arg;
 arg[`dir]:.dbmaint.carg arg`dir;
 .dbmaint.sort[arg[`storage]`type][arg;storage:arg`storage;data0]
 }

d).dbmaint.sortOnly
 Re-sort and re-apply `p# attribute to existing on-disk partitions/tables for `partition, `splay, `flat, or `par storage
 q) .dbmaint.sortOnly[arg] ([]date:enlist 2025.01.01)

.dbmaint.sort.partition:{[arg;storage;data0]
 if[any not `partitionCol`partAttrCol in key storage;'`.dbmaint.sort.partition];
 data1:distinct ?[data0;();1b;(1#storage`partitionCol)!(1#storage`partitionCol)];
 raze .dbmaint.sort.partition0[arg;storage]@'data1
 }

.dbmaint.sort.partition0:{[arg;storage;data2]
 storage[`path]:.Q.dd[arg`dir;(.dbmaint.part.fmtDir data2 storage`partitionCol),arg`tblName];
 k:exec c from meta storage`path;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;k2] @[get;.Q.dd[storage`path;k2];()]}[arg;storage]@'k1;
 (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()]) ind;
 {[arg;storage;ind;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()]) ind }[arg;storage;ind]@'k except storage`partAttrCol
 }

.dbmaint.sort.splay:{[arg;storage;data0]
 if[not `partAttrCol in key storage;'`.dbmaint.sort.splay.missing_arg];
 storage:(`partitionCol`sortCol!``),storage;
 if[not null storage`partitionCol;data1:distinct ?[data0;();1b;(1#storage`partitionCol)!(1#storage`partitionCol)];];
 if[null storage`partitionCol;data1:enlist `;];
 raze .dbmaint.sort.splay0[arg;storage]@'data1
 }

.dbmaint.sort.splay0:{[arg;storage;data2]
 if[null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg`tblName;];
 if[not null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg[`tblName],data2 storage`partitionCol;];
 k:exec c from meta storage`path;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;k2] @[get;.Q.dd[storage`path;k2];()]}[arg;storage]@'k1;
 (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()]) ind;
 {[arg;storage;ind;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()]) ind }[arg;storage;ind]@'k except storage`partAttrCol
 }

.dbmaint.sort.flat:{[arg;storage;data0]
 if[not `partAttrCol in key storage;'`.dbmaint.sort.flat.missing_arg];
 storage:(`partitionCol`partAttrCol`sortCol!```),storage;
 if[not null storage`partitionCol;data1:distinct ?[data0;();1b;(1#storage`partitionCol)!(1#storage`partitionCol)];];
 if[null storage`partitionCol;data1:enlist `;];
 raze .dbmaint.sort.flat0[arg;storage]@'data1
 }

.dbmaint.sort.flat0:{[arg;storage;data2]
 if[null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg`tblName;];
 if[not null storage`partitionCol;storage[`path]:.Q.dd[arg`dir] arg[`tblName],data2 storage`partitionCol;];
 k:exec c from meta data4:get storage`path;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 data4:k1 xasc data4;
 if[storage[`partAttrCol] in k; data4:![data4;();0b;(1#storage`partAttrCol)!enlist (`p#;storage`partAttrCol)]];
 (storage[`path],arg`gz) set data4
 }

.dbmaint.sort.par:{[arg;storage;data0]
 storage:((1#`partAttrCol)!1#`),storage;
 data1:distinct ?[data0;();1b;(1#storage`partitionCol)!(1#storage`partitionCol)];
 raze .dbmaint.sort.par0[arg;storage]@'data1
 }

.dbmaint.sort.par0:{[arg;storage;data2]
 if[not ":"=first string storage`dir; storage[`dir]:hsym storage`dir];
 storage[`path]:.Q.dd[storage`dir;(.dbmaint.part.fmtDir data2 storage`partitionCol),arg`tblName];
 k:exec c from meta storage`path;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;k2] @[get;.Q.dd[storage`path;k2];()]}[arg;storage]@'k1;
 (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()]) ind;
 {[arg;storage;ind;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()]) ind }[arg;storage;ind]@'k except storage`partAttrCol
 }

.dbmaint.part.types:`date`month`year`int

.dbmaint.part.fmtDir:{[v] $[-13h=type v;`$7#string v;v] }

.dbmaint.part.valid:{[ptype] (-11h=type ptype) and ptype in .dbmaint.part.types }

d).dbmaint.part.valid
 Check whether ptype is a supported kdb+ HDB partition domain (`date, `month, `year, or `int)
 q) .dbmaint.part.valid `month

.dbmaint.part.cast:{[ptype;val]
 if[not .dbmaint.part.valid ptype;'`.dbmaint.part.invalid_type];
 t:type val;
 if[ptype=`date;
  if[(not -14h=t) or null val;'`.dbmaint.part.invalid_value];
  :val
  ];
 if[ptype=`month;
  r:$[-13h=t;val;-14h=t;"m"$val;'`.dbmaint.part.invalid_value];
  if[null r;'`.dbmaint.part.invalid_value];
  :r
  ];
 if[ptype=`year;
  r:$[t in -7 -6 -5h;"j"$val;-14h=t;"j"$`year$val;-13h=t;"j"$`year$"d"$val;'`.dbmaint.part.invalid_value];
  if[(null r) or (r<1000j) or r>9999j;'`.dbmaint.part.invalid_value];
  :r
  ];
 if[not t in -7 -6 -5h;'`.dbmaint.part.invalid_value];
 r:"j"$val;
 if[null r;'`.dbmaint.part.invalid_value];
 r
 }

d).dbmaint.part.cast
 Coerce and validate val into the native kdb+ partition scalar type for ptype (`date/-14h, `month/-13h, `year/-7h, `int/-7h)
 q) .dbmaint.part.cast[`month;2026.12.19]

.dbmaint.part.dirName:{[ptype;val]
 v:.dbmaint.part.cast[ptype;val];
 $[ptype=`month;`$7#string v;`$string v]
 }

d).dbmaint.part.dirName
 Format a partition value into its exact on-disk kdb+ HDB directory name (`2026.12.19, `2026.12, `2026, `42)
 q) .dbmaint.part.dirName[`month;2026.12m]

.dbmaint.part.todayFor:{[ptype;clk]
 if[not .dbmaint.part.valid ptype;'`.dbmaint.part.invalid_type];
 d:$[clk=`utc;.z.d;.z.D];
 $[ptype=`date;d;ptype=`month;"m"$d;ptype=`year;"j"$`year$d;0nj]
 }

d).dbmaint.part.todayFor
 Return the current calendar partition value for ptype using clock clk (`local -> .z.D, `utc -> .z.d, or 0nj for `int)
 q) .dbmaint.part.todayFor[`date;`utc]

.dbmaint.part.today:{[ptype]
 .dbmaint.part.todayFor[ptype;`local]
 }

d).dbmaint.part.today
 Return the current calendar partition value for ptype (or 0nj for `int)
 q) .dbmaint.part.today `month

.dbmaint.part.path:{[hdbDir;ptype;val;tname]
 .Q.dd[.dbmaint.carg hdbDir;(.dbmaint.part.dirName[ptype;val];tname)]
 }

d).dbmaint.part.path
 Build the on-disk hsym path :<hdbDir>/<dirName>/<tname> for a generic partition domain
 q) .dbmaint.part.path[":data/hdb";`month;2026.12m;`trade]

.dbmaint.part.readCol:{[symVec;p]
 v:get p;
 $[(20h<=type v) and type[v]<77h;symVec `long$v;
   ((0h=type v) or (77h<=type v) and type[v]<98h) and 0<count v;{$[(20h<=type x) and type[x]<77h;y `long$x;x til count x]}[;symVec] each v;
   v til count v]
 }

.dbmaint.part.read:{[hdbDir;ptype;val;tname;cs;symVec]
 pdir:.dbmaint.part.path[hdbDir;ptype;val;tname];
 flip cs!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symVec;pdir] each cs
 }

d).dbmaint.part.read
 Read an on-disk HDB partition into memory (un-enumerating s/S columns and copying out of mmap for safe Windows rewrites)
 q) .dbmaint.part.read[":data/hdb";`month;2026.12m;`trade;`time`sym`price;`AAPL`GOOG]

.dbmaint.part.sortIdx:{[tbl;s]
 pCols:exec column from s where hattr="p";
 sCols:exec column from s where hattr in "sS";
 $[0=count tbl;til 0;
   1=count pCols;[a:tbl first pCols; b:$[1=count sCols;tbl first sCols;a]; exec ind from `a`b xasc update ind:i from ([]a;b)];
   1=count sCols;iasc tbl first sCols;
   til count tbl]
 }

.dbmaint.part.isPartDir:{[ptype;k]
 s:string k;
 if[ptype=`date;:not null "D"$s];
 if[ptype=`month;:(7=count s) and ("."=s 4) and not null "D"$s,".01"];
 if[ptype=`year;y:"J"$s;:(4=count s) and (not null y) and (y>=1000j) and y<=9999j];
 if[ptype=`int;:not null "J"$s];
 0b
 }

.dbmaint.part.enumVal:{[symFile;tp;d]
 if[tp="s";
  if[(20h<=type d) and type[d]<77h;d:value d];
  :symFile?d
  ];
 if[tp="S";
  :{[sf;x] sf?$[(20h<=type x) and type[x]<77h;value x;x]}[symFile]@'d
  ];
 d
 }

.dbmaint.part.archiveSym:{[arg;tag;symFile]
 if[`archiveDir in key arg;
  if[0<count arg`archiveDir;
   (.Q.dd[.dbmaint.carg arg`archiveDir;(tag;symFile)]) set get symFile;
   ];
  ];
 }

.dbmaint.part.write:{[arg;tbl]
 hdbDir:.dbmaint.carg arg`hdbDir;
 ptype:$[`ptype in key arg;arg`ptype;`date];
 pdirSym:.dbmaint.part.dirName[ptype;arg`part];
 tn:arg`tname;
 cs:arg`cols;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 mode:$[`mode in key arg;arg`mode;`replace];
 pdir:.Q.dd[hdbDir;(pdirSym;tn)];
 symPath:.Q.dd[hdbDir;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[(mode=`append) and not ()~key pdir;
  existing:.dbmaint.part.read[hdbDir;ptype;arg`part;tn;cs;symVec];
  tbl:existing,tbl;
  ];
 if[(mode=`replace) and not ()~key pdir;
  k0:key pdir;
  if[11h=type k0;
   stale:k0 except cs,`.d;
   if[0<count stale;{.dbmaint.rm .Q.dd[x;y]}[pdir;] each stale];
   ];
  ];
 symFile set symVec;
 s:select tname:tn,column:cs from ([]i:til count cs);
 s:s lj arg`tipe;
 s:s lj arg`hattr;
 iorder:.dbmaint.part.sortIdx[tbl;s];
 {[hdbDir;pdirSym;tn;tbl;iorder;symFile;gz;o]
  dest:.Q.dd[hdbDir;(pdirSym;tn;o`column)];
  d:.dbmaint.part.enumVal[symFile;o`tipe;(tbl o`column) iorder];
  if[(o[`hattr] in "pg") and 0<count d;d:(`$o`hattr)#d];
  (dest,gz) set d;
  }[hdbDir;pdirSym;tn;tbl;iorder;symFile;gz]@'s;
 .Q.dd[hdbDir;(pdirSym;tn;`.d)] set cs;
 .dbmaint.io.retry[{[p;v] p set v}[symPath;];get symFile];
 .dbmaint.part.archiveSym[arg;pdirSym;symFile];
 if[$[`runChk in key arg;arg`runChk;1b];@[{.Q.chk x};hdbDir;{()}]];
 count tbl
 }

d).dbmaint.part.write
 Write (replace or append) a generic HDB partition (`date/`month/`year/`int) with enumeration, hattr sorting, compression, optional archive, and .Q.chk
 q) .dbmaint.part.write[arg;tbl]

.dbmaint.part.sortKeyVec:{[srcSym;p]
 v:get p;
 if[(20h<=type v) and type[v]<77h;
  u:asc distinct srcSym;
  rk:"i"$u?srcSym;
  :rk `long$v
  ];
 v
 }

.dbmaint.part.sortIdxSplay:{[srcDir;srcSym;s;nRows]
 if[0=nRows;:0#0j];
 pCols:exec column from s where hattr="p";
 sCols:exec column from s where hattr in "sS";
 if[(1=count pCols) and (1=count sCols) and not (first pCols)=first sCols;
  b:.dbmaint.part.sortKeyVec[srcSym;.Q.dd[srcDir;first sCols]];
  ib:iasc b;
  b:(); .Q.gc[];
  a:.dbmaint.part.sortKeyVec[srcSym;.Q.dd[srcDir;first pCols]];
  a2:a ib;
  a:(); .Q.gc[];
  ia:iasc a2;
  a2:(); .Q.gc[];
  iorder:ib ia;
  ib:(); ia:(); .Q.gc[];
  :iorder
  ];
 if[1=count pCols;
  a:.dbmaint.part.sortKeyVec[srcSym;.Q.dd[srcDir;first pCols]];
  iorder:iasc a;
  a:(); .Q.gc[];
  :iorder
  ];
 if[1=count sCols;
  b:.dbmaint.part.sortKeyVec[srcSym;.Q.dd[srcDir;first sCols]];
  iorder:iasc b;
  b:(); .Q.gc[];
  :iorder
  ];
 0#0j
 }

.dbmaint.part.writeFromSplay:{[arg;srcDir;srcSym]
 hdbDir:.dbmaint.carg arg`hdbDir;
 ptype:$[`ptype in key arg;arg`ptype;`date];
 pdirSym:.dbmaint.part.dirName[ptype;arg`part];
 tn:arg`tname;
 cs:arg`cols;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 mode:$[`mode in key arg;arg`mode;`replace];
 pdir:.Q.dd[hdbDir;(pdirSym;tn)];
 srcDir:.dbmaint.carg srcDir;
 / Append mode requires merging with existing partition; fall back to in-memory part.write
 if[(mode=`append) and not ()~key pdir;
  tbl:flip cs!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[srcSym;srcDir] each cs;
  :.dbmaint.part.write[arg;tbl]
  ];
 symPath:.Q.dd[hdbDir;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[(mode=`replace) and not ()~key pdir;
  k0:key pdir;
  if[11h=type k0;
   stale:k0 except cs,`.d;
   if[0<count stale;{.dbmaint.rm .Q.dd[x;y]}[pdir;] each stale];
   ];
  ];
 symFile set symVec;
 s:select tname:tn,column:cs from ([]i:til count cs);
 s:s lj arg`tipe;
 s:s lj arg`hattr;
 nRows:$[0=count cs;0j;[c0:get .Q.dd[srcDir;first cs]; n:count c0; c0:(); .Q.gc[]; n]];
 iorder:.dbmaint.part.sortIdxSplay[srcDir;srcSym;s;nRows];
 needIdx:(0<nRows) and 0<count iorder;
 ctx:`srcDir`srcSym`hdbDir`pdirSym`tn`needIdx`symFile`gz!(srcDir;srcSym;hdbDir;pdirSym;tn;needIdx;symFile;gz);
 {[ctx;iorder;o]
  dest:.Q.dd[ctx`hdbDir;(ctx`pdirSym;ctx`tn;o`column)];
  v:get .Q.dd[ctx`srcDir;o`column];
  if[ctx`needIdx;v:v iorder];
  if[(20h<=type v) and type[v]<77h;v:(ctx`srcSym) `long$v];
  if[((0h=type v) or (77h<=type v) and type[v]<98h) and 0<count v;v:{$[(20h<=type x) and type[x]<77h;y `long$x;x]}[;ctx`srcSym] each v];
  d:.dbmaint.part.enumVal[ctx`symFile;o`tipe;v];
  v:();
  if[(o[`hattr] in "pg") and 0<count d;d:(`$o`hattr)#d];
  (dest,ctx`gz) set d;
  d:();
  .Q.gc[];
  }[ctx;iorder;]@'s;
 iorder:();
 .Q.dd[hdbDir;(pdirSym;tn;`.d)] set cs;
 .dbmaint.io.retry[{[p;v] p set v}[symPath;];get symFile];
 .dbmaint.part.archiveSym[arg;pdirSym;symFile];
 if[$[`runChk in key arg;arg`runChk;1b];@[{.Q.chk x};hdbDir;{()}]];
 .Q.gc[];
 nRows
 }

d).dbmaint.part.writeFromSplay
 Stream-write an HDB partition directly from an on-disk staging splay column-by-column (low-RAM 2-pass stable iasc + per-column .Q.gc[])
 q) .dbmaint.part.writeFromSplay[arg;`:staging/2026.12.23/md_bbo;stSym]

.dbmaint.part.listChunks:{[stageDateDir;tname]
 sd:.dbmaint.carg stageDateDir;
 k:key sd;
 if[not 11h=type k;:0#`];
 nums:"J"$string k;
 keep:where (not null nums) and nums>=0j;
 if[0=count keep;:0#`];
 ord:iasc nums keep;
 cands:k keep ord;
 if[null tname;:cands];
 cands where {[sd;tn;c] p:.Q.dd[sd;(c;tn)]; (11h=type key p) and `.d in key p}[sd;tname;] each cands
 }

d).dbmaint.part.listChunks
 List numerically sorted integer chunk directory names under stageDateDir (optionally filtered to chunks containing tname/.d)
 q) .dbmaint.part.listChunks[`:staging/2026.12.24;`trade]

.dbmaint.part.readChunksCol:{[srcSym;srcDirs;col]
 if[0=count srcDirs;:()];
 vecs:{[symV;d;c] .dbmaint.part.readCol[symV;.Q.dd[d;c]]}[srcSym;;col] each srcDirs;
 if[1=count vecs;:first vecs];
 ne:vecs where 0<count each vecs;
 if[0=count ne;:first vecs];
 (,/) ne
 }

.dbmaint.part.readChunks:{[srcDirs;cs;srcSym]
 dirs:$[-11h=type srcDirs;enlist .dbmaint.carg srcDirs;10h=type srcDirs;enlist .dbmaint.carg srcDirs;.dbmaint.carg each srcDirs];
 dirs:dirs where {[d] (11h=type key d) and `.d in key d} each dirs;
 if[0=count dirs;:()];
 flip cs!{.dbmaint.part.readChunksCol[x;y;z]}[srcSym;dirs;] each cs
 }

d).dbmaint.part.readChunks
 Read and concatenate a table across a list of immutable chunk splay directories (un-enumerating against srcSym)
 q) .dbmaint.part.readChunks[(`:staging/2026.12.24/0/trade;`:staging/2026.12.24/1/trade);`time`sym`price;stSym]

.dbmaint.part.sortKeyChunks:{[srcSym;srcDirs;col]
 vecs:{[symV;d;c] .dbmaint.part.sortKeyVec[symV;.Q.dd[d;c]]}[srcSym;;col] each srcDirs;
 if[1=count vecs;:first vecs];
 ne:vecs where 0<count each vecs;
 if[0=count ne;:first vecs];
 (,/) ne
 }

.dbmaint.part.sortIdxChunks:{[srcDirs;srcSym;s;nRows]
 if[0=nRows;:0#0j];
 pCols:exec column from s where hattr="p";
 sCols:exec column from s where hattr in "sS";
 if[(1=count pCols) and (1=count sCols) and not (first pCols)=first sCols;
  b:.dbmaint.part.sortKeyChunks[srcSym;srcDirs;first sCols];
  ib:iasc b;
  b:(); .Q.gc[];
  a:.dbmaint.part.sortKeyChunks[srcSym;srcDirs;first pCols];
  a2:a ib;
  a:(); .Q.gc[];
  ia:iasc a2;
  a2:(); .Q.gc[];
  iorder:ib ia;
  ib:(); ia:(); .Q.gc[];
  :iorder
  ];
 if[1=count pCols;
  a:.dbmaint.part.sortKeyChunks[srcSym;srcDirs;first pCols];
  iorder:iasc a;
  a:(); .Q.gc[];
  :iorder
  ];
 if[1=count sCols;
  b:.dbmaint.part.sortKeyChunks[srcSym;srcDirs;first sCols];
  iorder:iasc b;
  b:(); .Q.gc[];
  :iorder
  ];
 0#0j
 }

.dbmaint.part.writeFromChunks:{[arg;srcDirs;srcSym]
 dirs:$[-11h=type srcDirs;enlist .dbmaint.carg srcDirs;10h=type srcDirs;enlist .dbmaint.carg srcDirs;.dbmaint.carg each srcDirs];
 dirs:dirs where {[d] (11h=type key d) and `.d in key d} each dirs;
 if[0=count dirs;:0j];
 if[1=count dirs;:.dbmaint.part.writeFromSplay[arg;first dirs;srcSym]];
 hdbDir:.dbmaint.carg arg`hdbDir;
 ptype:$[`ptype in key arg;arg`ptype;`date];
 pdirSym:.dbmaint.part.dirName[ptype;arg`part];
 tn:arg`tname;
 cs:arg`cols;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 mode:$[`mode in key arg;arg`mode;`replace];
 pdir:.Q.dd[hdbDir;(pdirSym;tn)];
 if[(mode=`append) and not ()~key pdir;
  tbl:.dbmaint.part.readChunks[dirs;cs;srcSym];
  :.dbmaint.part.write[arg;tbl]
  ];
 symPath:.Q.dd[hdbDir;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[(mode=`replace) and not ()~key pdir;
  k0:key pdir;
  if[11h=type k0;
   stale:k0 except cs,`.d;
   if[0<count stale;{.dbmaint.rm .Q.dd[x;y]}[pdir;] each stale];
   ];
  ];
 symFile set symVec;
 s:select tname:tn,column:cs from ([]i:til count cs);
 s:s lj arg`tipe;
 s:s lj arg`hattr;
 nRows:$[0=count cs;0j;sum {[d;c] c0:get .Q.dd[d;c]; n:count c0; c0:(); n}[;first cs] each dirs];
 .Q.gc[];
 iorder:.dbmaint.part.sortIdxChunks[dirs;srcSym;s;nRows];
 needIdx:(0<nRows) and 0<count iorder;
 ctx:`dirs`srcSym`hdbDir`pdirSym`tn`needIdx`symFile`gz!(dirs;srcSym;hdbDir;pdirSym;tn;needIdx;symFile;gz);
 {[ctx;iorder;o]
  dest:.Q.dd[ctx`hdbDir;(ctx`pdirSym;ctx`tn;o`column)];
  v:.dbmaint.part.readChunksCol[ctx`srcSym;ctx`dirs;o`column];
  if[ctx`needIdx;v:v iorder];
  d:.dbmaint.part.enumVal[ctx`symFile;o`tipe;v];
  v:();
  if[(o[`hattr] in "pg") and 0<count d;d:(`$o`hattr)#d];
  (dest,ctx`gz) set d;
  d:();
  .Q.gc[];
  }[ctx;iorder;]@'s;
 iorder:();
 .Q.dd[hdbDir;(pdirSym;tn;`.d)] set cs;
 .dbmaint.io.retry[{[p;v] p set v}[symPath;];get symFile];
 .dbmaint.part.archiveSym[arg;pdirSym;symFile];
 if[$[`runChk in key arg;arg`runChk;1b];@[{.Q.chk x};hdbDir;{()}]];
 .Q.gc[];
 nRows
 }

d).dbmaint.part.writeFromChunks
 Stream-write an HDB partition directly from multiple immutable staging chunk splays column-by-column (low-RAM 2-pass stable iasc + per-column .Q.gc[])
 q) .dbmaint.part.writeFromChunks[arg;(`:staging/2026.12.24/0/md_bbo;`:staging/2026.12.24/1/md_bbo);stSym]

.dbmaint.table.splayWrite:{[arg;tbl]
 hdbDir:.dbmaint.carg arg`hdbDir;
 tn:arg`tname;
 cs:arg`cols;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 mode:$[`mode in key arg;arg`mode;`replace];
 tdir:.Q.dd[hdbDir;tn];
 symPath:.Q.dd[hdbDir;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[(mode=`append) and 11h=type key tdir;
  existing:flip cs!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symVec;tdir] each cs;
  tbl:existing,tbl;
  ];
 if[(mode=`replace) and not ()~key tdir;
  k0:key tdir;
  $[11h=type k0;
   [stale:k0 except cs,`.d; if[0<count stale;{.dbmaint.rm .Q.dd[x;y]}[tdir;] each stale]];
   .dbmaint.rm tdir];
  ];
 symFile set symVec;
 s:select tname:tn,column:cs from ([]i:til count cs);
 s:s lj arg`tipe;
 s:s lj arg`hattr;
 iorder:.dbmaint.part.sortIdx[tbl;s];
 {[tdir;tbl;iorder;symFile;gz;o]
  dest:.Q.dd[tdir;o`column];
  d:.dbmaint.part.enumVal[symFile;o`tipe;(tbl o`column) iorder];
  if[(o[`hattr] in "pg") and 0<count d;d:(`$o`hattr)#d];
  (dest,gz) set d;
  }[tdir;tbl;iorder;symFile;gz]@'s;
 .Q.dd[tdir;`.d] set cs;
 symPath set get symFile;
 .dbmaint.part.archiveSym[arg;.dbmaint.part.dirName[`date;.z.D];symFile];
 count tbl
 }

d).dbmaint.table.splayWrite
 Write (replace or append) an unpartitioned splayed table directly under <hdbDir>/<tname>/ with enumeration, hattr sorting, compression, and optional sym archive
 q) .dbmaint.table.splayWrite[arg;tbl]

.dbmaint.table.flatRead:{[tpath;cs;symVec]
 raw:get tpath;
 if[99h=type raw;if[98h=type key raw;raw:0!raw]];
 flip cs!{[symVec;v]
  $[(20h<=type v) and type[v]<77h;symVec `long$v;
    (0h=type v) and 0<count v;{$[(20h<=type x) and type[x]<77h;y `long$x;x til count x]}[;symVec] each v;
    v til count v]
  }[symVec;] each raw cs
 }

.dbmaint.table.flatWrite:{[arg;tbl]
 hdbDir:.dbmaint.carg arg`hdbDir;
 tn:arg`tname;
 cs:arg`cols;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 mode:$[`mode in key arg;arg`mode;`replace];
 tpath:.Q.dd[hdbDir;tn];
 symPath:.Q.dd[hdbDir;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[(mode=`append) and tpath~key tpath;
  existing:.dbmaint.table.flatRead[tpath;cs;symVec];
  tbl:existing,tbl;
  ];
 if[(mode=`replace) and 11h=type key tpath;
  .dbmaint.rm tpath;
  ];
 symFile set symVec;
 s:select tname:tn,column:cs from ([]i:til count cs);
 s:s lj arg`tipe;
 s:s lj arg`hattr;
 iorder:.dbmaint.part.sortIdx[tbl;s];
 colVals:{[tbl;iorder;symFile;o]
  d:.dbmaint.part.enumVal[symFile;o`tipe;(tbl o`column) iorder];
  if[(o[`hattr] in "pg") and 0<count d;d:(`$o`hattr)#d];
  d
  }[tbl;iorder;symFile]@'s;
 out:flip cs!colVals;
 (tpath,gz) set out;
 symPath set get symFile;
 .dbmaint.part.archiveSym[arg;.dbmaint.part.dirName[`date;.z.D];symFile];
 count out
 }

d).dbmaint.table.flatWrite
 Write (replace or append) an unpartitioned flat table file directly at <hdbDir>/<tname> with enumeration, hattr sorting, compression, and optional sym archive
 q) .dbmaint.table.flatWrite[arg;tbl]

.dbmaint.table.write:{[arg;tbl]
 st:$[`storage in key arg;arg`storage;`partition];
 if[st=`partition;:.dbmaint.part.write[arg;tbl]];
 if[st=`splay;:.dbmaint.table.splayWrite[arg;tbl]];
 if[st=`flat;:.dbmaint.table.flatWrite[arg;tbl]];
 '`.dbmaint.invalid_storage
 }

d).dbmaint.table.write
 Unified HDB table writer dispatching to .dbmaint.part.write (`partition), .dbmaint.table.splayWrite (`splay), or .dbmaint.table.flatWrite (`flat)
 q) .dbmaint.table.write[arg;tbl]

.dbmaint.table.rm:{[hdbDir;storage;ptype;tname]
 hd:.dbmaint.carg hdbDir;
 if[()~key hd;:0#`];
 if[storage in `splay`flat;
  tp:.Q.dd[hd;tname];
  if[()~key tp;:0#`];
  .dbmaint.rm tp;
  :enlist tp
  ];
 if[storage=`partition;
  ks:key hd;
  if[not 11h=type ks;:0#`];
  isPart:{[hd;pt;k]
   p:.Q.dd[hd;k];
   ck:key p;
   (11h=type ck) and (not `.d in ck) and .dbmaint.part.isPartDir[pt;k]
   }[hd;ptype;] each ks;
  pdirs:ks where isPart;
  if[0=count pdirs;:0#`];
  targets:.Q.dd[hd;] each flip (pdirs;count[pdirs]#tname);
  hits:targets where not ()~/:key each targets;
  .dbmaint.rm each hits;
  :hits
  ];
 '`.dbmaint.invalid_storage
 }

d).dbmaint.table.rm
 Remove on-disk HDB artifacts for a single table across `partition (all partition dirs), `splay (<hdb>/<tname>/), or `flat (<hdb>/<tname>)
 q) .dbmaint.table.rm[":data/hdb";`splay;`date;`experiment_ledger]

/ ============================================================================
/ Schema Evolution Engine: .dbmaint.type.*, .dbmaint.mem.*, .dbmaint.table.*, .dbmaint.col.*
/ ============================================================================

.dbmaint.io.sleepMs:{[ms]
 t0:.z.P;
 d:"n"$1000000j*ms;
 while[(.z.P-t0)<d;];
 }

.dbmaint.io.retry:{[fn;arg]
 delays:20 50 100 200j;
 i0:0;
 res:`ok`v`err!(0b;::;"");
 while[(not res`ok) and i0<=count delays;
  res:@[{`ok`v`err!(1b;x y;"")}[fn];arg;{[e] `ok`v`err!(0b;::;e)}];
  if[(not res`ok) and i0<count delays;.dbmaint.io.sleepMs delays i0];
  i0+:1;
  ];
 if[not res`ok;'`$res`err];
 res`v
 }

.dbmaint.io.cpTree:{[src;dst]
 src:.dbmaint.carg src;
 dst:.dbmaint.carg dst;
 if[()~key src;:0#`];
 if[src~key src;
  .dbmaint.io.retry[{[s;d] d 1: read1 s}[src;];dst];
  :enlist dst
  ];
 allF:.os.tree src;
 files:select from allF where not child in parent;
 files:select from files where {x~key x}@'fullPath;
 sp:1_string src;
 dp:1_string dst;
 {[sp;dp;f]
  fs:1_string f;
  rel:(count sp)_fs;
  t:hsym `$dp,rel;
  .dbmaint.io.retry[{[s;d] d 1: read1 s}[f;];t];
  t
  }[sp;dp;] each files`fullPath
 }

.dbmaint.io.rmRetry:{[p]
 p:.dbmaint.carg p;
 if[()~key p;:()];
 .dbmaint.io.retry[.dbmaint.rm;p]
 }

.dbmaint.io.cleanBak:{[hd;bakDir]
 .dbmaint.io.rmRetry bakDir;
 bakRoot:.Q.dd[hd;`.dbmaint_bak];
 if[0=count key bakRoot;.dbmaint.io.rmRetry bakRoot];
 }

.dbmaint.type.valid:"bgxhijefcspmdznuvt*S"

.dbmaint.type.validIdent:{[sym0]
 if[(not -11h=type sym0) or null sym0;:0b];
 s:string sym0;
 if[(0=count s) or not (first s) in .Q.a,.Q.A;:0b];
 (all s in .Q.a,.Q.A,.Q.n,"_") and not sym0 in .Q.res
 }

.dbmaint.type.charAtom:{[x]
 if[-10h=type x;:x];
 if[10h=type x;:$[0<count x;first x;"*"]];
 if[-11h=type x;:$[null x;"*";first string x]];
 first string x
 }

.dbmaint.type.nullVal:{[tc]
 tc:.dbmaint.type.charAtom tc;
 if[tc="*";:""];
 if[tc="S";:`$()];
 first tc$()
 }

d).dbmaint.type.nullVal
 Return the typed kdb+ null/empty atom (or "" for *, `$() for S) for a single-char tipe code
 q) .dbmaint.type.nullVal "f"

.dbmaint.type.emptyVec:{[tc]
 if[-10h<>type tc;tc:first string tc];
 $[tc in "*S";();tc$()]
 }

.dbmaint.type.isNull:{[tc;vec]
 if[0=count vec;:0#0b];
 if[tc in "*S";:0=count each vec];
 if[tc in "bx";:(count vec)#0b];
 null vec
 }

.dbmaint.type.inferCol:{[v]
 t:type v;
 if[(20h<=t) and t<77h;:"s"];
 if[0h=t;
  if[0=count v;:"*"];
  ts:type each v;
  isSymL:(ts=11h) or (20h<=ts) and ts<77h;
  isEmp:(ts=0h) and 0=count each v;
  if[(any isSymL) and all isSymL or isEmp;:"S"];
  :"*"
  ];
 if[(t>0h) and t<20h;:.Q.t t];
 if[(t<0h) and t>-20h;:.Q.t abs t];
 "*"
 }

d).dbmaint.type.inferCol
 Infer the single-char schema tipe code for a kdb+ column vector
 q) .dbmaint.type.inferCol 1.0 2.0

.dbmaint.type.unenum:{[symVec;v]
 t:type v;
 if[(20h<=t) and t<77h;
  :$[0<count symVec;symVec `long$v;value v]
  ];
 if[(0h=t) and 0<count v;
  :{[symV;x] $[(20h<=type x) and type[x]<77h;$[0<count symV;symV `long$x;value x];x]}[symVec;] each v
  ];
 v
 }

.dbmaint.type.castAtom:{[tc;v]
 tc:.dbmaint.type.charAtom tc;
 if[(::)~v;:.dbmaint.type.nullVal tc];
 if[tc="*";
  if[10h=type v;:v];
  if[-10h=type v;:enlist v];
  if[11h=type v;:"," sv string v];
  :string v
  ];
 if[tc="S";
  if[11h=type v;:v];
  if[-11h=type v;:enlist v];
  if[10h=type v;:$[0=count v;`$();`$"," vs v]];
  if[(0h=type v) and 0=count v;:`$()];
  if[0h=type v;:`$v];
  :enlist `$string v
  ];
 if[tc="s";
  if[-11h=type v;:v];
  if[10h=type v;:`$v];
  if[-10h=type v;:`$enlist v];
  if[0<=type v;'`.dbmaint.cast_failed];
  :`$string v
  ];
 if[tc="c";
  if[-10h=type v;:v];
  if[10h=type v;:$[0=count v;" ";1=count v;first v;'`.dbmaint.cast_failed]];
  if[0<=type v;'`.dbmaint.cast_failed];
  :first string v
  ];
 if[tc="b";
  if[-1h=type v;:v];
  if[-10h=type v;v:enlist v];
  if[10h=type v;
   lv:lower trim v;
   tSet:(enlist "1";"true";"1b";enlist "t";enlist "y");
   fSet:(enlist "0";"false";"0b";enlist "f";enlist "n";"");
   if[any lv~/:tSet;:1b];
   if[any lv~/:fSet;:0b];
   '`.dbmaint.cast_failed
   ];
  if[-11h=type v;:.dbmaint.type.castAtom["b";string v]];
  if[0<=type v;'`.dbmaint.cast_failed];
  :"b"$v
  ];
 if[-10h=type v;v:enlist v];
 if[10h=type v;
  if[0=count trim v;:.dbmaint.type.nullVal tc];
  if[tc="x";
   t0:lower trim v;
   if[(2<count t0) or not all t0 in "0123456789abcdef";'`.dbmaint.cast_failed];
   :first "X"$t0
   ];
  r:(upper tc)$v;
  if[null r;'`.dbmaint.cast_failed];
  :r
  ];
 if[-11h=type v;
  if[null v;:.dbmaint.type.nullVal tc];
  :.dbmaint.type.castAtom[tc;string v]
  ];
 if[0<=type v;'`.dbmaint.cast_failed];
 r:@[{x$y}[tc];v;{`fail}];
 if[`fail~r;'`.dbmaint.cast_failed];
 if[(not null v) and (not tc in "bx") and null r;'`.dbmaint.cast_failed];
 r
 }

.dbmaint.type.fillVec:{[tc;dv;n]
 if[-10h<>type tc;tc:first string tc];
 if[0=n;:.dbmaint.type.emptyVec tc];
 v:$[(::)~dv;.dbmaint.type.nullVal tc;.dbmaint.type.castAtom[tc;dv]];
 if[tc in "*S";:n#enlist v];
 n#v
 }

.dbmaint.type.safeWiden:{[srcTipe;dstTipe]
 if[srcTipe=dstTipe;:1b];
 if[(srcTipe="b") and dstTipe in "xhijef";:1b];
 if[(srcTipe="x") and dstTipe in "hijef";:1b];
 if[(srcTipe="h") and dstTipe in "ijef";:1b];
 if[(srcTipe="i") and dstTipe in "jef";:1b];
 if[(srcTipe="j") and dstTipe in "f";:1b];
 if[(srcTipe="e") and dstTipe in "f";:1b];
 if[(srcTipe="d") and dstTipe in "pz";:1b];
 if[(srcTipe="u") and dstTipe in "vt";:1b];
 if[(srcTipe="v") and dstTipe in "t";:1b];
 if[(srcTipe="c") and dstTipe="*";:1b];
 0b
 }

d).dbmaint.type.safeWiden
 Return 1b if casting from srcTipe to dstTipe is a lossless kdb+ scalar widening
 q) .dbmaint.type.safeWiden["i";"j"]

.dbmaint.type.castCol:{[srcTipe;dstTipe;vec;opts]
 o:$[99h=type opts;opts;()!()];
 onErr:$[`onError in key o;o`onError;`fail];
 if[10h=type onErr;onErr:`$onErr];
 if[not onErr in `fail`null`default;'`.dbmaint.invalid_onError];
 hasDef:`default in key o;
 defVal:$[hasDef;o`default;(::)];
 hasFn:$[`fn in key o;type[o`fn] in 100 104h;0b];
 n:count vec;
 / 1. optional custom transform function first
 if[hasFn;
  fres:@[{`ok`v`err!(1b;x y;"")}[o`fn];vec;{[e] `ok`v`err!(0b;::;e)}];
  if[not fres`ok;:`ok`vec`coerced`err!(0b;();0j;fres`err)];
  vec:fres`v;
  if[n<>count vec;:`ok`vec`coerced`err!(0b;();0j;"fn_length_mismatch")];
  srcTipe:.dbmaint.type.inferCol vec;
  ];
 if[0=n;:`ok`vec`coerced`err!(1b;.dbmaint.type.emptyVec dstTipe;0j;"")];
 / un-enumerate if needed
 vec:.dbmaint.type.unenum[`$();vec];
 / 2. same type fast-path
 if[srcTipe=dstTipe;
  out:$[dstTipe="*";{$[10h=type x;x;-10h=type x;enlist x;string x]} each vec;
        dstTipe="S";{$[11h=type x;x;-11h=type x;enlist x;0=count x;`$();`$x]} each vec;
        vec];
  :`ok`vec`coerced`err!(1b;out;0j;"")
  ];
 / 3. target '*' (string list)
 if[dstTipe="*";
  out:$[srcTipe="S";{"," sv string x} each vec;
        srcTipe="c";enlist each vec;
        srcTipe="*";vec;
        string each vec];
  :`ok`vec`coerced`err!(1b;out;0j;"")
  ];
 / 4. target 'S' (nested symbol list)
 if[dstTipe="S";
  out:$[srcTipe="s";enlist each vec;
        srcTipe="*";{$[0=count x;`$();`$"," vs x]} each vec;
        {enlist `$string x} each vec];
  :`ok`vec`coerced`err!(1b;out;0j;"")
  ];
 / 5. target 's' (symbol)
 if[dstTipe="s";
  out:$[srcTipe="*";`$vec;
        srcTipe="c";`$enlist each vec;
        srcTipe="S";`$"," sv/:string each vec;
        `$string vec];
  :`ok`vec`coerced`err!(1b;out;0j;"")
  ];
 / 6. source '*' or 's' -> scalar dstTipe
 if[srcTipe in "*s";
  sv0:$[srcTipe="s";string vec;{$[-10h=type x;enlist x;x]} each vec];
  if[dstTipe="c";
   bad:1<count each sv0;
   if[(any bad) and onErr=`fail;:`ok`vec`coerced`err!(0b;();sum bad;"string_too_long_for_char")];
   out:{$[0=count x;" ";first x]} each sv0;
   if[(any bad) and onErr=`null;out:@[out;where bad;:;" "]];
   if[(any bad) and onErr=`default;
    dv:.dbmaint.type.castAtom["c";defVal];
    out:@[out;where bad;:;dv];
    ];
   :`ok`vec`coerced`err!(1b;out;sum bad;"")
   ];
  if[dstTipe="b";
   lvs:{lower trim x} each sv0;
   tSet:(enlist "1";"true";"1b";enlist "t";enlist "y");
   fSet:(enlist "0";"false";"0b";enlist "f";enlist "n";"");
   isT:{any x~/:y}[;tSet] each lvs;
   isF:{any x~/:y}[;fSet] each lvs;
   bad:not isT or isF;
   if[(any bad) and onErr=`fail;:`ok`vec`coerced`err!(0b;();sum bad;"invalid_bool_string")];
   out:isT;
   if[(any bad) and onErr=`default;
    dv:.dbmaint.type.castAtom["b";defVal];
    out:@[out;where bad;:;dv];
    ];
   :`ok`vec`coerced`err!(1b;out;sum bad;"")
   ];
  if[dstTipe="x";
   t0:lower trim each sv0;
   isEmp:0=count each t0;
   okHex:{(2>=count x) and all x in "0123456789abcdef"} each t0;
   bad:(not isEmp) and not okHex;
   if[(any bad) and onErr=`fail;:`ok`vec`coerced`err!(0b;();sum bad;"invalid_byte_string")];
   out:{[s] if[0=count s;:0x00]; first "X"$s} each t0;
   if[(any bad) and onErr=`null;out:@[out;where bad;:;0x00]];
   if[(any bad) and onErr=`default;out:@[out;where bad;:;.dbmaint.type.castAtom["x";defVal]]];
   :`ok`vec`coerced`err!(1b;out;sum bad;"")
   ];
  wasEmp:0=count each trim each sv0;
  parsed:(upper dstTipe)$sv0;
  bad:(not wasEmp) and null parsed;
  if[(any bad) and onErr=`fail;:`ok`vec`coerced`err!(0b;();sum bad;"string_parse_failed")];
  out:parsed;
  if[(any bad) and onErr=`default;
   dv:.dbmaint.type.castAtom[dstTipe;defVal];
   out:@[out;where bad;:;dv];
   ];
  :`ok`vec`coerced`err!(1b;out;sum bad;"")
  ];
 / 7. source 'S' -> non-string/non-sym scalar (not directly castable without fn)
 if[srcTipe="S";
  if[onErr=`fail;:`ok`vec`coerced`err!(0b;();n;"cannot_cast_S_to_scalar")];
  dv:$[onErr=`default;.dbmaint.type.castAtom[dstTipe;defVal];.dbmaint.type.nullVal dstTipe];
  :`ok`vec`coerced`err!(1b;n#dv;n;"")
  ];
 / 8. scalar -> scalar standard kdb+ cast with overflow/narrowing & newly-null detection
 srcNull:.dbmaint.type.isNull[srcTipe;vec];
 cres:@[{`ok`v`err!(1b;x$y;"")}[dstTipe];vec;{[e] `ok`v`err!(0b;::;e)}];
 if[not cres`ok;
  if[onErr=`fail;:`ok`vec`coerced`err!(0b;();n;cres`err)];
  dv:$[onErr=`default;.dbmaint.type.castAtom[dstTipe;defVal];.dbmaint.type.nullVal dstTipe];
  :`ok`vec`coerced`err!(1b;n#dv;n;"")
  ];
 out:cres`v;
 dstNull:.dbmaint.type.isNull[dstTipe;out];
 bad:(not srcNull) and dstNull;
 / detect narrowing integer overflow (e.g. long/float -> short/int)
 if[(srcTipe in "ijef") and dstTipe="h";
  rng:(not srcNull) and ((vec<-32766) or vec>32766);
  bad:bad or rng;
  ];
 if[(srcTipe in "jef") and dstTipe="i";
  rng:(not srcNull) and ((vec<-2147483646) or vec>2147483646);
  bad:bad or rng;
  ];
 if[(srcTipe in "ef") and dstTipe="j";
  rng:(not srcNull) and ((vec<-9.2e18) or vec>9.2e18);
  bad:bad or rng;
  ];
 if[(any bad) and onErr=`fail;:`ok`vec`coerced`err!(0b;();sum bad;"scalar_cast_overflow_or_null")];
 if[any bad;
  dv:$[onErr=`default;.dbmaint.type.castAtom[dstTipe;defVal];.dbmaint.type.nullVal dstTipe];
  out:@[out;where bad;:;dv];
  ];
 `ok`vec`coerced`err!(1b;out;sum bad;"")
 }

d).dbmaint.type.castCol
 Smart kdb+ column caster supporting standard $, string parsing, sym un-enum, custom fn, and onError (`fail/`null/`default)
 q) .dbmaint.type.castCol["*";"f";("1.5";"2.5");()!()]

/ --- Shared schema-state & in-memory table op-applier ---

.dbmaint.mem.normOps:{[ops]
 if[99h=type ops;:enlist ops];
 if[98h=type ops;:{x} each ops];
 if[0h=type ops;:ops];
 '`.dbmaint.invalid_ops
 }

.dbmaint.mem.emptyMeta:{
 `column`tipe`rattr`hattr`defaults`storage`ptype!(`$();"";"";"";()!();`partition;`date)
 }

.dbmaint.mem.normMeta:{[m]
 d:.dbmaint.mem.emptyMeta[],$[99h=type m;m;()!()];
 if[10h=type d`column;d[`column]:`$"," vs d`column];
 if[-11h=type d`column;d[`column]:enlist d`column];
 if[-10h=type d`tipe;d[`tipe]:enlist d`tipe];
 if[(0=count d`rattr) and 0<count d`column;d[`rattr]:count[d`column]#"*"];
 if[-10h=type d`rattr;d[`rattr]:enlist d`rattr];
 if[(0=count d`hattr) and 0<count d`column;d[`hattr]:count[d`column]#"*"];
 if[-10h=type d`hattr;d[`hattr]:enlist d`hattr];
 if[not 99h=type d`defaults;d[`defaults]:()!()];
 if[99h=type d`storage;if[`type in key d`storage;d[`storage]:d[`storage]`type]];
 if[10h=type d`storage;d[`storage]:`$d`storage];
 if[10h=type d`ptype;d[`ptype]:`$d`ptype];
 d
 }

.dbmaint.mem.insertPos:{[cs;op]
 n:count cs;
 if[`after in key op;
  a:op`after; if[10h=type a;a:`$a];
  idx:cs?a;
  if[idx>=n;'`.dbmaint.unknown_column];
  :idx+1
  ];
 if[`before in key op;
  b:op`before; if[10h=type b;b:`$b];
  idx:cs?b;
  if[idx>=n;'`.dbmaint.unknown_column];
  :idx
  ];
 n
 }

.dbmaint.mem.insertAt:{[lst;idx;v] (idx#lst),(enlist v),idx _ lst }
.dbmaint.mem.insertCharAt:{[str;idx;ch] (idx#str),(enlist ch),idx _ str }

.dbmaint.mem.applyOpMeta:{[m;op]
 if[not 99h=type op;'`.dbmaint.invalid_op];
 if[not `op in key op;'`.dbmaint.invalid_op];
 kind:op`op;
 if[10h=type kind;kind:`$kind];
 cs:m`column; tp:m`tipe; ra:m`rattr; ha:m`hattr; defs:m`defaults; st:m`storage; pt:m`ptype;
 if[kind=`addCol;
  if[not all `col`tipe in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  if[not .dbmaint.type.validIdent c;'`.dbmaint.invalid_column_name];
  if[c in cs;'`.dbmaint.column_exists];
  if[(st=`partition) and c=pt;'`.dbmaint.reserved_partition_column];
  t:op`tipe; if[10h=type t;t:first t]; if[-11h=type t;t:first string t];
  if[not (-10h=type t) and t in .dbmaint.type.valid;'`.dbmaint.invalid_tipe];
  r0:$[`rattr in key op;.dbmaint.type.charAtom op`rattr;"*"];
  h0:$[`hattr in key op;.dbmaint.type.charAtom op`hattr;"*"];
  if[not r0 in "*sgpu";'`.dbmaint.invalid_attr];
  if[not h0 in "*spgSu";'`.dbmaint.invalid_attr];
  pos:.dbmaint.mem.insertPos[cs;op];
  cs:.dbmaint.mem.insertAt[cs;pos;c];
  tp:.dbmaint.mem.insertCharAt[tp;pos;t];
  ra:.dbmaint.mem.insertCharAt[ra;pos;r0];
  ha:.dbmaint.mem.insertCharAt[ha;pos;h0];
  if[`default in key op;
   if[not (::)~op`default;
    dv:.dbmaint.type.castAtom[t;op`default];
    defs:.dbmaint.mem.dset[defs;c;dv];
    ];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`dropCol;
  if[not `col in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  if[1=count cs;'`.dbmaint.cannot_drop_last_column];
  keep:(til count cs) except idx;
  if[c in key defs;defs:(enlist c) _ defs];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs keep;tp keep;ra keep;ha keep;defs;st;pt)
  ];
 if[kind=`renameCol;
  if[not all `oldCol`newCol in key op;'`.dbmaint.invalid_op];
  oc:op`oldCol; if[10h=type oc;oc:`$oc];
  nc:op`newCol; if[10h=type nc;nc:`$nc];
  idx:cs?oc;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  if[not .dbmaint.type.validIdent nc;'`.dbmaint.invalid_column_name];
  if[nc=oc;:m];
  if[nc in cs;'`.dbmaint.column_exists];
  if[(st=`partition) and nc=pt;'`.dbmaint.reserved_partition_column];
  cs:@[cs;idx;:;nc];
  if[oc in key defs;
   dv:defs oc;
   defs:(enlist oc) _ defs;
   defs:.dbmaint.mem.dset[defs;nc;dv];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`castCol;
  if[not all `col`tipe in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  nt:op`tipe; if[10h=type nt;nt:first nt]; if[-11h=type nt;nt:first string nt];
  if[not (-10h=type nt) and nt in .dbmaint.type.valid;'`.dbmaint.invalid_tipe];
  tp:@[tp;idx;:;nt];
  if[`default in key op;
   if[not (::)~op`default;
    defs:.dbmaint.mem.dset[defs;c;.dbmaint.type.castAtom[nt;op`default]];
    ];
   ];
  if[(not `default in key op) and c in key defs;
   rc:@[{`ok`v!(1b;.dbmaint.type.castAtom[x;y])}[nt;];defs c;{`ok`v!(0b;::)}];
   defs:$[rc`ok;.dbmaint.mem.dset[defs;c;rc`v];(enlist c) _ defs];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`setDefault;
  if[not `col in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  clr:$[`clear in key op;"b"$op`clear;0b];
  isNullDef:$[`default in key op;(::)~op`default;0b];
  if[clr or isNullDef;
   if[c in key defs;defs:(enlist c) _ defs];
   :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
   ];
  if[not `default in key op;'`.dbmaint.invalid_op];
  dv:.dbmaint.type.castAtom[tp idx;op`default];
  defs:.dbmaint.mem.dset[defs;c;dv];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`setAttr;
  if[not `col in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  if[`rattr in key op;
   r0:.dbmaint.type.charAtom op`rattr;
   if[not r0 in "*sgpu";'`.dbmaint.invalid_attr];
   ra:@[ra;idx;:;r0];
   ];
  if[`hattr in key op;
   h0:.dbmaint.type.charAtom op`hattr;
   if[not h0 in "*spgSu";'`.dbmaint.invalid_attr];
   ha:@[ha;idx;:;h0];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`reorderCols;
  if[not `cols in key op;'`.dbmaint.invalid_op];
  nc:op`cols;
  if[10h=type nc;nc:`$"," vs nc];
  if[0h=type nc;nc:`$nc];
  if[(not 11h=type nc) or ((count nc)<>count cs) or not (all nc in cs) and (count nc)=count distinct nc;'`.dbmaint.invalid_reorder];
  perm:cs?nc;
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(nc;tp perm;ra perm;ha perm;defs;st;pt)
  ];
 if[kind=`fnCol;
  if[not all `col`fn in key op;'`.dbmaint.invalid_op];
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  if[idx>=count cs;'`.dbmaint.unknown_column];
  if[not type[op`fn] in 100 104h;'`.dbmaint.invalid_op];
  if[`tipe in key op;
   nt:op`tipe; if[10h=type nt;nt:first nt]; if[-11h=type nt;nt:first string nt];
   if[not (-10h=type nt) and nt in .dbmaint.type.valid;'`.dbmaint.invalid_tipe];
   tp:@[tp;idx;:;nt];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`copyCol;
  if[not all `srcCol`dstCol in key op;'`.dbmaint.invalid_op];
  sc:op`srcCol; if[10h=type sc;sc:`$sc];
  dc:op`dstCol; if[10h=type dc;dc:`$dc];
  sidx:cs?sc;
  if[sidx>=count cs;'`.dbmaint.unknown_column];
  if[not .dbmaint.type.validIdent dc;'`.dbmaint.invalid_column_name];
  if[dc in cs;'`.dbmaint.column_exists];
  if[(st=`partition) and dc=pt;'`.dbmaint.reserved_partition_column];
  r0:$[`rattr in key op;.dbmaint.type.charAtom op`rattr;ra sidx];
  h0:$[`hattr in key op;.dbmaint.type.charAtom op`hattr;"*"];
  if[not r0 in "*sgpu";'`.dbmaint.invalid_attr];
  if[not h0 in "*spgSu";'`.dbmaint.invalid_attr];
  pos:.dbmaint.mem.insertPos[cs;op];
  cs:.dbmaint.mem.insertAt[cs;pos;dc];
  tp:.dbmaint.mem.insertCharAt[tp;pos;tp sidx];
  ra:.dbmaint.mem.insertCharAt[ra;pos;r0];
  ha:.dbmaint.mem.insertCharAt[ha;pos;h0];
  if[`default in key op;
   if[not (::)~op`default;
    defs:.dbmaint.mem.dset[defs;dc;.dbmaint.type.castAtom[tp pos;op`default]];
    ];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;st;pt)
  ];
 if[kind=`convertStorage;
  if[not `storage in key op;'`.dbmaint.invalid_op];
  nst:op`storage; if[10h=type nst;nst:`$nst];
  if[not (-11h=type nst) and nst in `partition`splay`flat;'`.dbmaint.invalid_storage];
  if[(st=`partition) and nst in `splay`flat;
   kp:$[`keepPartCol in key op;"b"$op`keepPartCol;1b];
   if[kp and not pt in cs;
    ptT:$[pt=`date;"d";pt=`month;"m";"j"];
    cs:pt,cs; tp:ptT,tp; ra:"*",ra; ha:"*",ha;
    ];
   ];
  if[(st in `splay`flat) and nst=`partition;
   if[pt in cs;
    idx:cs?pt;
    if[1=count cs;'`.dbmaint.cannot_drop_last_column];
    keep:(til count cs) except idx;
    cs:cs keep; tp:tp keep; ra:ra keep; ha:ha keep;
    if[pt in key defs;defs:(enlist pt) _ defs];
    ];
   ];
  :`column`tipe`rattr`hattr`defaults`storage`ptype!(cs;tp;ra;ha;defs;nst;pt)
  ];
 '`.dbmaint.unknown_op
 }

.dbmaint.mem.dmerge:{[d1;d2]
 a:$[(99h=type d1) and 0<count d1;d1;()!()];
 b:$[(99h=type d2) and 0<count d2;d2;()!()];
 ` _ (((1#`)!enlist (::)),a),b
 }

.dbmaint.mem.dset:{[d;k;v] .dbmaint.mem.dmerge[d;(enlist k)!enlist v] }

.dbmaint.mem.applyOpTbl:{[tbl;m;op;opts]
 o:$[99h=type opts;opts;()!()];
 mNew:.dbmaint.mem.applyOpMeta[m;op];
 kind:op`op; if[10h=type kind;kind:`$kind];
 n:count tbl;
 cs:m`column; tp:m`tipe; defs:m`defaults;
 coerced:0j;
 if[kind=`addCol;
  c:op`col; if[10h=type c;c:`$c];
  t:mNew[`tipe] mNew[`column]?c;
  dv:$[`default in key op;op`default;(::)];
  colVec:.dbmaint.type.fillVec[t;dv;n];
  d:flip tbl;
  d:d,(enlist c)!enlist colVec;
  tbl:mNew[`column] xcols flip d;
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`dropCol;
  c:op`col; if[10h=type c;c:`$c];
  tbl:![tbl;();0b;enlist c];
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`renameCol;
  oc:op`oldCol; if[10h=type oc;oc:`$oc];
  nc:op`newCol; if[10h=type nc;nc:`$nc];
  if[oc=nc;:`tbl`meta`coerced!(tbl;mNew;0j)];
  d:flip tbl;
  ks:key d;
  ks:@[ks;ks?oc;:;nc];
  tbl:flip ks!value d;
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`castCol;
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  srcT:tp idx;
  dstT:mNew[`tipe] idx;
  cOpts:.dbmaint.mem.dmerge[o;op];
  if[(not `default in key cOpts) and c in key mNew`defaults;
   cOpts:.dbmaint.mem.dset[cOpts;`default;mNew[`defaults] c];
   ];
  cr:.dbmaint.type.castCol[srcT;dstT;tbl c;cOpts];
  if[not cr`ok;'`.dbmaint.cast_failed];
  coerced:cr`coerced;
  d:flip tbl;
  d[c]:cr`vec;
  tbl:flip d;
  :`tbl`meta`coerced!(tbl;mNew;coerced)
  ];
 if[kind=`setDefault;
  c:op`col; if[10h=type c;c:`$c];
  fillN:$[`fillNulls in key op;"b"$op`fillNulls;0b];
  if[fillN and (0<n) and c in key mNew`defaults;
   idx:mNew[`column]?c;
   tc:mNew[`tipe] idx;
   dv:mNew[`defaults] c;
   v:tbl c;
   nm:.dbmaint.type.isNull[tc;v];
   if[any nm;
    d:flip tbl;
    d[c]:$[tc in "*S";@[v;where nm;:;count[where nm]#enlist dv];@[v;where nm;:;dv]];
    tbl:flip d;
    coerced:sum nm;
    ];
   ];
  :`tbl`meta`coerced!(tbl;mNew;coerced)
  ];
 if[kind=`setAttr;
  c:op`col; if[10h=type c;c:`$c];
  / apply in-memory rattr safely (trap `s#/`p#/`u# if live rows are unsorted/non-unique)
  if[`rattr in key op;
   r0:.dbmaint.type.charAtom op`rattr;
   d:flip tbl;
   d[c]:$[r0="*";`#d c;r0 in "gspu";@[{(`$x)#y}[r0];d c;d c];d c];
   tbl:flip d;
   ];
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`reorderCols;
  tbl:mNew[`column] xcols tbl;
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`fnCol;
  c:op`col; if[10h=type c;c:`$c];
  idx:cs?c;
  dstT:mNew[`tipe] idx;
  cOpts:.dbmaint.mem.dmerge[o;op];
  cr:.dbmaint.type.castCol[tp idx;dstT;tbl c;cOpts];
  if[not cr`ok;'`.dbmaint.cast_failed];
  coerced:cr`coerced;
  d:flip tbl;
  d[c]:cr`vec;
  tbl:flip d;
  :`tbl`meta`coerced!(tbl;mNew;coerced)
  ];
 if[kind=`copyCol;
  sc:op`srcCol; if[10h=type sc;sc:`$sc];
  dc:op`dstCol; if[10h=type dc;dc:`$dc];
  d:flip tbl;
  v:d sc;
  / detach copy so mutating dstCol never aliases srcCol
  v:$[0=count v;v;v til count v];
  d:d,(enlist dc)!enlist v;
  tbl:mNew[`column] xcols flip d;
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 if[kind=`convertStorage;
  :`tbl`meta`coerced!(tbl;mNew;0j)
  ];
 '`.dbmaint.unknown_op
 }

.dbmaint.mem.alter:{[tbl;ops;opts]
 o:$[99h=type opts;opts;()!()];
 opsList:.dbmaint.mem.normOps ops;
 m:$[`meta in key o;.dbmaint.mem.normMeta o`meta;
   [mt:0!meta tbl;
    tp:{$[x="S";"S";x in " C",(.Q.A except "S");"*";x]} each mt`t;
    .dbmaint.mem.normMeta `column`tipe!(mt`c;tp)]];
 curTbl:tbl;
 curMeta:m;
 totalCoerced:0j;
 i0:0;
 while[i0<count opsList;
  step:.dbmaint.mem.applyOpTbl[curTbl;curMeta;opsList i0;o];
  curTbl:step`tbl;
  curMeta:step`meta;
  totalCoerced+:step`coerced;
  i0+:1;
  ];
 `tbl`meta`coerced!(curTbl;curMeta;totalCoerced)
 }

d).dbmaint.mem.alter
 Apply an ordered list of schema-evolution ops to an in-memory kdb+ table and schema metadata dict, returning `tbl`meta`coerced
 q) .dbmaint.mem.alter[([]a:1 2j);enlist `op`col`tipe`default!(`addCol;`b;"f";0.5);()!()]

/ --- On-disk HDB table inspection, backup/rollback, alter, convertStorage, and col.* helpers ---

.dbmaint.table.partDirs:{[hdbDir;ptype;tname]
 hd:.dbmaint.carg hdbDir;
 if[()~key hd;:0#`];
 ks:key hd;
 if[not 11h=type ks;:0#`];
 isPart:{[hd;pt;k]
  p:.Q.dd[hd;k];
  ck:key p;
  (11h=type ck) and (not `.d in ck) and .dbmaint.part.isPartDir[pt;k]
  }[hd;ptype;] each ks;
 pdirs:asc ks where isPart;
 if[0=count pdirs;:0#`];
 pdirs where {not ()~key .Q.dd[x;(y;z)]}[hd;;tname] each pdirs
 }

.dbmaint.table.dirToPart:{[ptype;pdirSym]
 s:string pdirSym;
 if[ptype=`date;:"D"$s];
 if[ptype=`month;:"M"$s];
 "J"$s
 }

.dbmaint.table.inspect:{[arg]
 hd:.dbmaint.carg arg`hdbDir;
 st:$[`storage in key arg;arg`storage;`partition];
 if[10h=type st;st:`$st];
 pt:$[`ptype in key arg;arg`ptype;`date];
 tn:arg`tname;
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 symPath:.Q.dd[hd;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 if[st=`flat;
  tp:.Q.dd[hd;tn];
  if[not tp~key tp;:`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(0b;`flat;0#`;1b;`$();"";flip`part`cols`tipes!(`$();();());0j)];
  raw:get tp;
  if[99h=type raw;if[98h=type key raw;raw:0!raw]];
  cs:cols raw;
  tps:{.dbmaint.type.inferCol x} each value flip raw;
  :`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(1b;`flat;enlist tn;1b;cs;tps;flip`part`cols`tipes!(`$();();());count raw)
  ];
 if[st=`splay;
  td:.Q.dd[hd;tn];
  if[not (11h=type key td) and `.d in key td;:`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(0b;`splay;0#`;1b;`$();"";flip`part`cols`tipes!(`$();();());0j)];
  cs:get .Q.dd[td;`.d];
  tps:{.dbmaint.type.inferCol .dbmaint.part.readCol[x;.Q.dd[y;z]]}[symVec;td;] each cs;
  cnt:$[0=count cs;0j;count get .Q.dd[td;first cs]];
  :`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(1b;`splay;enlist tn;1b;cs;tps;flip`part`cols`tipes!(`$();();());cnt)
  ];
 if[st=`partition;
  pdirs:.dbmaint.table.partDirs[hd;pt;tn];
  if[0=count pdirs;:`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(0b;`partition;0#`;1b;`$();"";flip`part`cols`tipes!(`$();();());0j)];
  info:{[hd;tn;symV;pd]
   td:.Q.dd[hd;(pd;tn)];
   cs:get .Q.dd[td;`.d];
   tps:{.dbmaint.type.inferCol .dbmaint.part.readCol[x;.Q.dd[y;z]]}[symV;td;] each cs;
   cnt:$[0=count cs;0j;count get .Q.dd[td;first cs]];
   `part`cols`tipes`rows!(pd;cs;tps;cnt)
   }[hd;tn;symVec;] each pdirs;
  nonEmp:info where 0<info`rows;
  refRow:first $[0<count nonEmp;nonEmp;info];
  refC:refRow`cols;
  refT:refRow`tipes;
  driftRows:info where {[rc;rt;r]
   if[not rc~r`cols;:1b];
   if[rt~r`tipes;:0b];
   / 0-row partitions store both '*' and 'S' as empty general list (); treat '*' as compatible with 'S' on 0-row parts
   if[0=r`rows;:not all (rt=r`tipes) or (rt="S") and "*"=r`tipes];
   1b
   }[refC;refT;] each info;
  drift:$[0=count driftRows;flip`part`cols`tipes!(`$();();());flip`part`cols`tipes!(driftRows`part;driftRows`cols;driftRows`tipes)];
  :`exists`storage`parts`consistent`cols`tipes`drift`totalRows!(1b;`partition;pdirs;0=count driftRows;refC;refT;drift;sum info`rows)
  ];
 '`.dbmaint.invalid_storage
 }

d).dbmaint.table.inspect
 Inspect on-disk HDB table schema across `partition, `splay, or `flat and report cross-partition drift and row counts
 q) .dbmaint.table.inspect `hdbDir`storage`ptype`tname!(":data/hdb";`partition;`date;`trade)

.dbmaint.table.isStructuralOp:{[op]
 k:op`op; if[10h=type k;k:`$k];
 k in `addCol`dropCol`renameCol`castCol`reorderCols`copyCol`convertStorage
 }

.dbmaint.table.needsFullRewrite:{[ops;mBefore;mAfter]
 if[any {[op]
  k:op`op; if[10h=type k;k:`$k];
  if[k in `setAttr`convertStorage;:1b];
  if[(k in `addCol`copyCol) and `hattr in key op;
   :.dbmaint.type.charAtom[op`hattr] in "psSgu"
   ];
  0b
  } each ops;:1b];
 / if any op touches a hattr sort column (p/s/S/g) via cast/fn/fill/drop/rename
 pCols:mBefore[`column] where mBefore[`hattr] in "psSgu";
 if[0=count pCols;:0b];
 any {[pCols;op]
  k:op`op; if[10h=type k;k:`$k];
  if[k in `castCol`fnCol`setDefault`dropCol;
   c:op`col; if[10h=type c;c:`$c];
   :c in pCols
   ];
  if[k=`renameCol;
   oc:op`oldCol; if[10h=type oc;oc:`$oc];
   :oc in pCols
   ];
  0b
  }[pCols;] each ops
 }

.dbmaint.table.applyFastSplay:{[tdir;symFile;gz;mBefore;mAfter;ops;opts]
 / Fast O(touched columns) migration on an existing splayed dir (or partition table dir)
 / Only called when no sort/hattr rewrite is required; returns coerced row count
 dCols:get .Q.dd[tdir;`.d];
 symVec:get symFile;
 n:$[0=count dCols;0j;count get .Q.dd[tdir;first dCols]];
 curM:mBefore;
 totalCoerced:0j;
 i0:0;
 while[i0<count ops;
  op:ops i0;
  k:op`op; if[10h=type k;k:`$k];
  nextM:.dbmaint.mem.applyOpMeta[curM;op];
  if[k=`addCol;
   c:op`col; if[10h=type c;c:`$c];
   t:nextM[`tipe] nextM[`column]?c;
   h0:nextM[`hattr] nextM[`column]?c;
   dv:$[`default in key op;op`default;(::)];
   v:.dbmaint.type.fillVec[t;dv;n];
   d:.dbmaint.part.enumVal[symFile;t;v];
   if[(h0 in "pg") and 0<count d;d:(`$h0)#d];
   .dbmaint.io.retry[{[p;g;val] (p,g) set val}[.Q.dd[tdir;c];gz;];d];
   .dbmaint.io.retry[{[p;cs] p set cs}[.Q.dd[tdir;`.d];];nextM`column];
   ];
  if[k=`dropCol;
   c:op`col; if[10h=type c;c:`$c];
   .dbmaint.io.retry[{[p;cs] p set cs}[.Q.dd[tdir;`.d];];nextM`column];
   .dbmaint.io.rmRetry .Q.dd[tdir;c];
   ];
  if[k=`renameCol;
   oc:op`oldCol; if[10h=type oc;oc:`$oc];
   nc:op`newCol; if[10h=type nc;nc:`$nc];
   if[oc<>nc;
    .dbmaint.io.retry[{[s;d] d 1: read1 s}[.Q.dd[tdir;oc];];.Q.dd[tdir;nc]];
    .dbmaint.io.retry[{[p;cs] p set cs}[.Q.dd[tdir;`.d];];nextM`column];
    .dbmaint.io.rmRetry .Q.dd[tdir;oc];
    ];
   ];
  if[k=`reorderCols;
   .dbmaint.io.retry[{[p;cs] p set cs}[.Q.dd[tdir;`.d];];nextM`column];
   ];
  if[k=`copyCol;
   sc:op`srcCol; if[10h=type sc;sc:`$sc];
   dc:op`dstCol; if[10h=type dc;dc:`$dc];
   sidx:curM[`column]?sc;
   h0:nextM[`hattr] nextM[`column]?dc;
   $[h0=curM[`hattr] sidx;
    .dbmaint.io.retry[{[s;d] d 1: read1 s}[.Q.dd[tdir;sc];];.Q.dd[tdir;dc]];
    [rawV:.dbmaint.part.readCol[get symFile;.Q.dd[tdir;sc]];
     d:.dbmaint.part.enumVal[symFile;curM[`tipe] sidx;rawV];
     if[(h0 in "pgu") and 0<count d;d:(`$h0)#d];
     .dbmaint.io.retry[{[p;g;val] (p,g) set val}[.Q.dd[tdir;dc];gz;];d]]];
   .dbmaint.io.retry[{[p;cs] p set cs}[.Q.dd[tdir;`.d];];nextM`column];
   ];
  if[k in `castCol`fnCol;
   c:op`col; if[10h=type c;c:`$c];
   idx:curM[`column]?c;
   srcT:curM[`tipe] idx;
   dstT:nextM[`tipe] idx;
   h0:nextM[`hattr] idx;
   rawV:.dbmaint.part.readCol[get symFile;.Q.dd[tdir;c]];
   cOpts:.dbmaint.mem.dmerge[opts;op];
   if[(not `default in key cOpts) and c in key nextM`defaults;
    cOpts:.dbmaint.mem.dset[cOpts;`default;nextM[`defaults] c];
    ];
   cr:.dbmaint.type.castCol[srcT;dstT;rawV;cOpts];
   if[not cr`ok;'`.dbmaint.cast_failed];
   totalCoerced+:cr`coerced;
   d:.dbmaint.part.enumVal[symFile;dstT;cr`vec];
   if[(h0 in "pg") and 0<count d;d:(`$h0)#d];
   .dbmaint.io.retry[{[p;g;val] (p,g) set val}[.Q.dd[tdir;c];gz;];d];
   ];
  if[k=`setDefault;
   c:op`col; if[10h=type c;c:`$c];
   fillN:$[`fillNulls in key op;"b"$op`fillNulls;0b];
   if[fillN and (0<n) and c in key nextM`defaults;
    idx:nextM[`column]?c;
    tc:nextM[`tipe] idx;
    h0:nextM[`hattr] idx;
    dv:nextM[`defaults] c;
    rawV:.dbmaint.part.readCol[get symFile;.Q.dd[tdir;c]];
    nm:.dbmaint.type.isNull[tc;rawV];
    if[any nm;
     newV:$[tc in "*S";@[rawV;where nm;:;count[where nm]#enlist dv];@[rawV;where nm;:;dv]];
     d:.dbmaint.part.enumVal[symFile;tc;newV];
     if[(h0 in "pg") and 0<count d;d:(`$h0)#d];
     .dbmaint.io.retry[{[p;g;val] (p,g) set val}[.Q.dd[tdir;c];gz;];d];
     totalCoerced+:sum nm;
     ];
    ];
   ];
  curM:nextM;
  i0+:1;
  ];
 `rows`coerced!(n;totalCoerced)
 }

.dbmaint.table.convertStorage:{[arg;targetStorage;opts]
 o:$[99h=type opts;opts;()!()];
 hd:.dbmaint.carg arg`hdbDir;
 tn:arg`tname;
 curSt:$[`storage in key arg;arg`storage;`partition];
 if[10h=type curSt;curSt:`$curSt];
 tgtSt:$[10h=type targetStorage;`$targetStorage;targetStorage];
 if[not (-11h=type tgtSt) and tgtSt in `partition`splay`flat;'`.dbmaint.invalid_storage];
 pt:$[`ptype in key arg;arg`ptype;`date];
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 dryRun:$[`dryRun in key o;"b"$o`dryRun;0b];
 keepBak:$[`keepBackup in key o;"b"$o`keepBackup;0b];
 keepPartCol:$[`keepPartCol in key o;"b"$o`keepPartCol;1b];
 mIn:.dbmaint.mem.normMeta `column`tipe`rattr`hattr`defaults`storage`ptype!(
  arg`cols;
  $[`tipeStr in key arg;arg`tipeStr;exec tipe from arg`tipe where tname=tn];
  $[`rattrStr in key arg;arg`rattrStr;count[arg`cols]#"*"];
  $[`hattrStr in key arg;arg`hattrStr;exec hattr from arg`hattr where tname=tn];
  $[`defaults in key arg;arg`defaults;()!()];
  curSt;pt);
 opC:`op`storage`keepPartCol!(`convertStorage;tgtSt;keepPartCol);
 mOut:.dbmaint.mem.applyOpMeta[mIn;opC];
 if[curSt=tgtSt;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;dryRun;curSt;tgtSt;mIn;mOut;0#`;0j;0j;"")
  ];
 symPath:.Q.dd[hd;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 / Discover existing on-disk data
 ins:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(hd;curSt;pt;tn;symFile);
 if[not ins`exists;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;dryRun;curSt;tgtSt;mIn;mOut;0#`;0j;0j;"")
  ];
 / Phase 1: Read & validate full dataset before mutating disk
 tbl:();
 partsOut:0#`;
 if[curSt=`partition;
  pdirs:ins`parts;
  tbl:raze {[hd;pt;tn;cs;symV;kp;pd]
   pv:.dbmaint.table.dirToPart[pt;pd];
   t0:.dbmaint.part.read[hd;pt;pv;tn;cs;symV];
   if[kp;
    d:flip t0;
    d:((enlist pt)!enlist count[t0]#pv),d;
    :flip d
    ];
   t0
   }[hd;pt;tn;mIn`column;symVec;keepPartCol;] each pdirs;
  partsOut:enlist tn;
  ];
 if[curSt=`splay;
  tdir:.Q.dd[hd;tn];
  tbl:flip mIn[`column]!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symVec;tdir;] each mIn`column;
  ];
 if[curSt=`flat;
  tbl:.dbmaint.table.flatRead[.Q.dd[hd;tn];mIn`column;symVec];
  ];
 / If target is partition, derive per-row partition scalars
 partGroups:()!();
 if[tgtSt=`partition;
  nRows:count tbl;
  pvals:$[`partCol in key o;
   [pc:o`partCol; if[10h=type pc;pc:`$pc];
    if[not pc in cols tbl;'`.dbmaint.unknown_column];
    rawP:tbl pc;
    / support timestamp -> date before casting to date/month/year
    if[12h=type rawP;rawP:"d"$rawP];
    if[15h=type rawP;rawP:"d"$rawP];
    {.dbmaint.part.cast[x;y]}[pt;] each rawP];
   `partVal in key o;
   nRows#.dbmaint.part.cast[pt;o`partVal];
   pt in cols tbl;
   {.dbmaint.part.cast[x;y]}[pt;] each tbl pt;
   '`.dbmaint.part_source_required];
  / drop partition column from table if named after ptype
  if[pt in cols tbl;tbl:![tbl;();0b;enlist pt]];
  uParts:asc distinct pvals;
  partsOut:{.dbmaint.part.dirName[x;y]}[pt;] each uParts;
  partGroups:uParts!{[tbl;pvals;pv] tbl where pvals=pv}[tbl;pvals;] each uParts;
  ];
 if[tgtSt in `splay`flat;partsOut:enlist tn];
 if[dryRun;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;1b;curSt;tgtSt;mIn;mOut;partsOut;count tbl;0j;"")
  ];
 / Phase 2: Backup existing on-disk artifacts, apply conversion, rollback on any error
 migTag:"conv_",string[tn],"_",string[.z.i],"_",string "j"$.z.P;
 bakDir:.Q.dd[hd;(`.dbmaint_bak;`$migTag)];
 if[symPath~key symPath;.dbmaint.io.cpTree[symPath;.Q.dd[bakDir;symFile]]];
 if[curSt=`partition;
  {[hd;bd;tn;pd] .dbmaint.io.cpTree[.Q.dd[hd;(pd;tn)];.Q.dd[bd;(pd;tn)]]}[hd;bakDir;tn;] each ins`parts;
  ];
 if[curSt in `splay`flat;
  .dbmaint.io.cpTree[.Q.dd[hd;tn];.Q.dd[bakDir;tn]];
  ];
 tipeOut:2!([]tname:count[mOut`column]#tn;column:mOut`column;tipe:mOut`tipe);
 hattrOut:2!([]tname:count[mOut`column]#tn;column:mOut`column;hattr:mOut`hattr);
 wCtx:`hd`curSt`tgtSt`pt`tn`mOut`tipeOut`hattrOut`symFile`gz`arc`tbl`partGroups`parts!(hd;curSt;tgtSt;pt;tn;mOut;tipeOut;hattrOut;symFile;gz;$[`archiveDir in key arg;arg`archiveDir;""];tbl;partGroups;ins`parts);
 wRes:@[{[ctx]
  hd:ctx`hd; curSt:ctx`curSt; tgtSt:ctx`tgtSt; pt:ctx`pt; tn:ctx`tn;
  mOut:ctx`mOut; tipeOut:ctx`tipeOut; hattrOut:ctx`hattrOut;
  symFile:ctx`symFile; gz:ctx`gz; arc:ctx`arc;
  if[tgtSt in `splay`flat;
   if[curSt in `splay`flat;.dbmaint.io.rmRetry .Q.dd[hd;tn]];
   wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(tgtSt;1_string hd;pt;`;tn;mOut`column;tipeOut;hattrOut;symFile;gz;`replace;arc;0b);
   .dbmaint.table.write[wArg;ctx`tbl];
   if[curSt=`partition;
    {.dbmaint.io.rmRetry .Q.dd[x;(y;z)]}[hd;;tn] each ctx`parts;
    @[{.Q.chk x};hd;{()}];
    ];
   ];
  if[tgtSt=`partition;
   pg:ctx`partGroups;
   {[ctx;pv;ptbl]
    wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(`partition;1_string ctx`hd;ctx`pt;pv;ctx`tn;ctx[`mOut]`column;ctx`tipeOut;ctx`hattrOut;ctx`symFile;ctx`gz;`replace;ctx`arc;0b);
    .dbmaint.part.write[wArg;ptbl];
    }[ctx]'[key pg;value pg];
   .dbmaint.io.rmRetry .Q.dd[hd;tn];
   @[{.Q.chk x};hd;{()}];
   ];
  `ok`err!(1b;"")
  };wCtx;{[e] `ok`err!(0b;e)}];
 if[not wRes`ok;
  / Rollback from backup
  if[tgtSt=`partition;
   {[hd;tn;pd] .dbmaint.io.rmRetry .Q.dd[hd;(pd;tn)]}[hd;tn;] each partsOut;
   ];
  if[tgtSt in `splay`flat;.dbmaint.io.rmRetry .Q.dd[hd;tn]];
  if[curSt=`partition;
   {[hd;bd;tn;pd] .dbmaint.io.rmRetry .Q.dd[hd;(pd;tn)]; .dbmaint.io.cpTree[.Q.dd[bd;(pd;tn)];.Q.dd[hd;(pd;tn)]]}[hd;bakDir;tn;] each ins`parts;
   ];
  if[curSt in `splay`flat;
   .dbmaint.io.cpTree[.Q.dd[bakDir;tn];.Q.dd[hd;tn]];
   ];
  if[not ()~key .Q.dd[bakDir;symFile];.dbmaint.io.cpTree[.Q.dd[bakDir;symFile];symPath]];
  .dbmaint.io.cleanBak[hd;bakDir];
  '`.dbmaint.migration_failed
  ];
 bakOut:$[keepBak;1_string bakDir;[.dbmaint.io.cleanBak[hd;bakDir];""]];
 `ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;0b;curSt;tgtSt;mIn;mOut;partsOut;count tbl;0j;bakOut)
 }

d).dbmaint.table.convertStorage
 Convert an on-disk HDB table between `flat, `splay, and `partition layouts with pre-flight validation and automatic rollback
 q) .dbmaint.table.convertStorage[arg;`splay;enlist[`keepPartCol]!enlist 1b]

.dbmaint.table.alter:{[arg;ops;opts]
 o:$[99h=type opts;opts;()!()];
 opsList:.dbmaint.mem.normOps ops;
 if[0=count opsList;'`.dbmaint.empty_ops];
 hd:.dbmaint.carg arg`hdbDir;
 tn:arg`tname;
 st:$[`storage in key arg;arg`storage;`partition];
 if[10h=type st;st:`$st];
 pt:$[`ptype in key arg;arg`ptype;`date];
 symFile:$[`symFile in key arg;arg`symFile;`sym];
 gz:$[`gz in key arg;arg`gz;17 1 0];
 dryRun:$[`dryRun in key o;"b"$o`dryRun;0b];
 keepBak:$[`keepBackup in key o;"b"$o`keepBackup;0b];
 hasPartsFilter:(`parts in key o) and not (::)~o`parts;
 / Guard: structural DDL cannot use partial `parts filter on partitioned tables
 if[hasPartsFilter and (st=`partition) and any .dbmaint.table.isStructuralOp each opsList;
  '`.dbmaint.partial_structural_alter
  ];
 / Separate convertStorage if present (validate & execute atomically with rollback!)
 hasConv:any {k:x`op; if[10h=type k;k:`$k]; k=`convertStorage} each opsList;
 if[hasConv and 1<count opsList;
  preOps:opsList where not {k:x`op; if[10h=type k;k:`$k]; k=`convertStorage} each opsList;
  convOps:opsList where {k:x`op; if[10h=type k;k:`$k]; k=`convertStorage} each opsList;
  if[1<count convOps;'`.dbmaint.multiple_convert_storage];
  cOp:first convOps;
  / Pre-flight dryRun of preOps first + validate convertStorage target & partCol/partVal BEFORE touching disk
  rDry:.dbmaint.table.alter[arg;preOps;.dbmaint.mem.dset[o;`dryRun;1b]];
  mMid:rDry`schemaAfter;
  cOptsAll:.dbmaint.mem.dmerge[o;cOp];
  mFinal:.dbmaint.mem.applyOpMeta[mMid;cOp];
  tgtSt:mFinal`storage;
  if[(st in `splay`flat) and (tgtSt=`partition) and 0<rDry`rowsAffected;
   if[`partCol in key cOptsAll;
    pc:cOptsAll`partCol; if[10h=type pc;pc:`$pc];
    if[not pc in mMid`column;'`.dbmaint.unknown_column];
    ];
   if[(not `partCol in key cOptsAll) and (not `partVal in key cOptsAll) and not pt in mMid`column;
    '`.dbmaint.part_source_required
    ];
   if[`partVal in key cOptsAll;.dbmaint.part.cast[pt;cOptsAll`partVal]];
   ];
  if[dryRun;
   :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(
     1b;1b;st;tgtSt;rDry`schemaBefore;mFinal;rDry`partsAffected;rDry`rowsAffected;rDry`coercedRows;"")
   ];
  / Live apply: keep r1's backup until r2 succeeds; roll back r1 if r2 fails!
  r1:.dbmaint.table.alter[arg;preOps;.dbmaint.mem.dset[o;`keepBackup;1b]];
  m1:r1`schemaAfter;
  arg2:arg,`cols`tipeStr`rattrStr`hattrStr`defaults!(m1`column;m1`tipe;m1`rattr;m1`hattr;m1`defaults);
  r2Try:@[{`ok`r`err!(1b;.dbmaint.table.convertStorage . x;"")};(arg2;cOp`storage;cOptsAll);{[e] `ok`r`err!(0b;()!();e)}];
  if[not r2Try`ok;
   if[0<count r1`backupDir;
    bd1:hsym `$r1`backupDir;
    symPath0:.Q.dd[hd;symFile];
    if[st=`partition;
     {[hd;bd;tn;pd] .dbmaint.io.rmRetry .Q.dd[hd;(pd;tn)]; .dbmaint.io.cpTree[.Q.dd[bd;(pd;tn)];.Q.dd[hd;(pd;tn)]]}[hd;bd1;tn;] each r1`partsAffected;
     ];
    if[st in `splay`flat;
     .dbmaint.io.rmRetry .Q.dd[hd;tn];
     .dbmaint.io.cpTree[.Q.dd[bd1;tn];.Q.dd[hd;tn]];
     ];
    if[not ()~key .Q.dd[bd1;symFile];.dbmaint.io.cpTree[.Q.dd[bd1;symFile];symPath0]];
    .dbmaint.io.cleanBak[hd;bd1];
    ];
   '`$r2Try`err
   ];
  if[(not keepBak) and 0<count r1`backupDir;.dbmaint.io.cleanBak[hd;hsym `$r1`backupDir]];
  r2:r2Try`r;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(
    1b;0b;r1`storageBefore;r2`storageAfter;r1`schemaBefore;r2`schemaAfter;r2`partsAffected;r2`rowsAffected;r1[`coercedRows]+r2`coercedRows;r2`backupDir)
  ];
 if[hasConv;
  cOp:first opsList;
  :.dbmaint.table.convertStorage[arg;cOp`storage;.dbmaint.mem.dmerge[o;cOp]]
  ];
 / Build initial metadata from arg (or inspect disk if cols omitted)
 symPath:.Q.dd[hd;symFile];
 symVec:$[symPath~key symPath;get symPath;`$()];
 ins:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(hd;st;pt;tn;symFile);
 cs0:$[`cols in key arg;arg`cols;ins`cols];
 tp0:$[`tipeStr in key arg;arg`tipeStr;
       `tipe in key arg;exec tipe from arg`tipe where tname=tn;
       ins`tipes];
 ra0:$[`rattrStr in key arg;arg`rattrStr;count[cs0]#"*"];
 ha0:$[`hattrStr in key arg;arg`hattrStr;
       `hattr in key arg;exec hattr from arg`hattr where tname=tn;
       count[cs0]#"*"];
 defs0:$[`defaults in key arg;arg`defaults;()!()];
 mBefore:.dbmaint.mem.normMeta `column`tipe`rattr`hattr`defaults`storage`ptype!(cs0;tp0;ra0;ha0;defs0;st;pt);
 / Phase 1A: Validate ops sequentially against schema metadata
 mAfter:mBefore;
 i0:0;
 while[i0<count opsList;
  mAfter:.dbmaint.mem.applyOpMeta[mAfter;opsList i0];
  i0+:1;
  ];
 / Determine target partitions/units
 targetParts:$[not ins`exists;0#`;
   st in `splay`flat;enlist tn;
   hasPartsFilter;[
    fp:$[11h=type o`parts;o`parts;
         -11h=type o`parts;enlist o`parts;
         {.dbmaint.part.dirName[x;y]}[pt;] each (),o`parts];
    ins[`parts] inter fp];
   ins`parts];
 / If no on-disk data exists yet, return metadata-only success
 if[0=count targetParts;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;dryRun;st;st;mBefore;mAfter;0#`;0j;0j;"")
  ];
 / Phase 1B: Pre-flight simulate ops on EVERY target partition/table before touching disk
 totalRows:0j;
 totalCoerced:0j;
 flatResult:();
 if[st=`flat;
  ftbl:.dbmaint.table.flatRead[.Q.dd[hd;tn];mBefore`column;symVec];
  fr:.dbmaint.mem.alter[ftbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
  flatResult:fr`tbl;
  totalRows:count ftbl;
  totalCoerced:fr`coerced;
  ];
 if[st=`splay;
  tdir:.Q.dd[hd;tn];
  stbl:flip mBefore[`column]!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symVec;tdir;] each mBefore`column;
  sr:.dbmaint.mem.alter[stbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
  totalRows:count stbl;
  totalCoerced:sr`coerced;
  ];
 if[st=`partition;
  pIdx:0;
  while[pIdx<count targetParts;
   pd:targetParts pIdx;
   pv:.dbmaint.table.dirToPart[pt;pd];
   ptbl:.dbmaint.part.read[hd;pt;pv;tn;mBefore`column;symVec];
   pr:.dbmaint.mem.alter[ptbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
   totalRows+:count ptbl;
   totalCoerced+:pr`coerced;
   pIdx+:1;
   ];
  ];
 if[dryRun;
  :`ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;1b;st;st;mBefore;mAfter;targetParts;totalRows;totalCoerced;"")
  ];
 / Phase 2: Backup affected files, apply migration, rollback on any error
 migTag:"alt_",string[tn],"_",string[.z.i],"_",string "j"$.z.P;
 bakDir:.Q.dd[hd;(`.dbmaint_bak;`$migTag)];
 if[symPath~key symPath;.dbmaint.io.cpTree[symPath;.Q.dd[bakDir;symFile]]];
 if[st=`partition;
  {[hd;bd;tn;pd] .dbmaint.io.cpTree[.Q.dd[hd;(pd;tn)];.Q.dd[bd;(pd;tn)]]}[hd;bakDir;tn;] each targetParts;
  ];
 if[st in `splay`flat;
  .dbmaint.io.cpTree[.Q.dd[hd;tn];.Q.dd[bakDir;tn]];
  ];
 fullRewrite:.dbmaint.table.needsFullRewrite[opsList;mBefore;mAfter];
 tipeAfter:2!([]tname:count[mAfter`column]#tn;column:mAfter`column;tipe:mAfter`tipe);
 hattrAfter:2!([]tname:count[mAfter`column]#tn;column:mAfter`column;hattr:mAfter`hattr);
 arc:$[`archiveDir in key arg;arg`archiveDir;""];
 symFile set symVec;
 aCtx:`hd`st`pt`tn`mBefore`mAfter`tipeAfter`hattrAfter`symFile`symPath`gz`arc`opsList`o`targetParts`fullRewrite`flatResult!(hd;st;pt;tn;mBefore;mAfter;tipeAfter;hattrAfter;symFile;symPath;gz;arc;opsList;o;targetParts;fullRewrite;flatResult);
 wRes:@[{[ctx]
  hd:ctx`hd; st:ctx`st; pt:ctx`pt; tn:ctx`tn;
  mBefore:ctx`mBefore; mAfter:ctx`mAfter; tipeAfter:ctx`tipeAfter; hattrAfter:ctx`hattrAfter;
  symFile:ctx`symFile; symPath:ctx`symPath; gz:ctx`gz; arc:ctx`arc;
  opsList:ctx`opsList; o:ctx`o; targetParts:ctx`targetParts; fullRewrite:ctx`fullRewrite;
  if[st=`flat;
   wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(`flat;1_string hd;pt;`;tn;mAfter`column;tipeAfter;hattrAfter;symFile;gz;`replace;arc;0b);
   .dbmaint.table.flatWrite[wArg;ctx`flatResult];
   :`ok`err!(1b;"")
   ];
  if[st=`splay;
   tdir:.Q.dd[hd;tn];
   $[fullRewrite;
    [symV:get symFile;
     stbl:flip mBefore[`column]!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[symV;tdir;] each mBefore`column;
     sr:.dbmaint.mem.alter[stbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
     wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(`splay;1_string hd;pt;`;tn;mAfter`column;tipeAfter;hattrAfter;symFile;gz;`replace;arc;0b);
     .dbmaint.table.splayWrite[wArg;sr`tbl]];
    [.dbmaint.table.applyFastSplay[tdir;symFile;gz;mBefore;mAfter;opsList;o];
     if[0<count get symFile;symPath set get symFile];
     .dbmaint.part.archiveSym[enlist[`archiveDir]!enlist arc;.dbmaint.part.dirName[`date;.z.D];symFile]]];
   :`ok`err!(1b;"")
   ];
  / partitioned
  pIdx:0;
  while[pIdx<count targetParts;
   pd:targetParts pIdx;
   pv:.dbmaint.table.dirToPart[pt;pd];
   tdir:.Q.dd[hd;(pd;tn)];
   $[fullRewrite;
    [symV:get symFile;
     ptbl:.dbmaint.part.read[hd;pt;pv;tn;mBefore`column;symV];
     pr:.dbmaint.mem.alter[ptbl;opsList;.dbmaint.mem.dset[o;`meta;mBefore]];
     wArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir`runChk!(`partition;1_string hd;pt;pv;tn;mAfter`column;tipeAfter;hattrAfter;symFile;gz;`replace;arc;0b);
     .dbmaint.part.write[wArg;pr`tbl]];
    [.dbmaint.table.applyFastSplay[tdir;symFile;gz;mBefore;mAfter;opsList;o];
     if[0<count get symFile;symPath set get symFile]]];
   pIdx+:1;
   ];
  if[not fullRewrite;
   if[0<count get symFile;
    .dbmaint.part.archiveSym[enlist[`archiveDir]!enlist arc;last targetParts;symFile];
    ];
   ];
  @[{.Q.chk x};hd;{()}];
  `ok`err!(1b;"")
  };aCtx;{[e] `ok`err!(0b;e)}];
 if[not wRes`ok;
  / Rollback from backup
  if[st=`partition;
   {[hd;bd;tn;pd] .dbmaint.io.rmRetry .Q.dd[hd;(pd;tn)]; .dbmaint.io.cpTree[.Q.dd[bd;(pd;tn)];.Q.dd[hd;(pd;tn)]]}[hd;bakDir;tn;] each targetParts;
   ];
  if[st in `splay`flat;
   .dbmaint.io.rmRetry .Q.dd[hd;tn];
   .dbmaint.io.cpTree[.Q.dd[bakDir;tn];.Q.dd[hd;tn]];
   ];
  if[not ()~key .Q.dd[bakDir;symFile];.dbmaint.io.cpTree[.Q.dd[bakDir;symFile];symPath]];
  .dbmaint.io.cleanBak[hd;bakDir];
  '`.dbmaint.migration_failed
  ];
 bakOut:$[keepBak;1_string bakDir;[.dbmaint.io.cleanBak[hd;bakDir];""]];
 `ok`dryRun`storageBefore`storageAfter`schemaBefore`schemaAfter`partsAffected`rowsAffected`coercedRows`backupDir!(1b;0b;st;st;mBefore;mAfter;targetParts;totalRows;totalCoerced;bakOut)
 }

d).dbmaint.table.alter
 Execute an atomic batch of schema-evolution ops across `partition, `splay, or `flat HDB tables with pre-flight validation, staging backup/rollback, and optional dryRun
 q) .dbmaint.table.alter[arg;enlist `op`col`tipe`default!(`addCol;`fee;"f";0.001);()!()]

/ --- Ergonomic single-op .dbmaint.col.* wrappers ---

.dbmaint.col.add:{[arg;col;tipe;defaultVal]
 op:`op`col`tipe`default!(`addCol;col;tipe;defaultVal);
 .dbmaint.table.alter[arg;enlist op;()!()]
 }

d).dbmaint.col.add
 Add a new column with type and default fill value across all partitions (or splay/flat table)
 q) .dbmaint.col.add[arg;`fee;"f";0.001]

.dbmaint.col.drop:{[arg;col]
 .dbmaint.table.alter[arg;enlist `op`col!(`dropCol;col);()!()]
 }

d).dbmaint.col.drop
 Drop a column across all partitions (or splay/flat table)
 q) .dbmaint.col.drop[arg;`obsolete]

.dbmaint.col.rename:{[arg;oldCol;newCol]
 .dbmaint.table.alter[arg;enlist `op`oldCol`newCol!(`renameCol;oldCol;newCol);()!()]
 }

d).dbmaint.col.rename
 Rename a column across all partitions (or splay/flat table)
 q) .dbmaint.col.rename[arg;`px;`price]

.dbmaint.col.cast:{[arg;col;newTipe;opts]
 o:$[99h=type opts;opts;()!()];
 op:(`op`col`tipe!(`castCol;col;newTipe)),o;
 .dbmaint.table.alter[arg;enlist op;o]
 }

d).dbmaint.col.cast
 Cast a column to newTipe across all partitions (or splay/flat table), supporting fn, onError (`fail/`null/`default), and default
 q) .dbmaint.col.cast[arg;`size;"j";()!()]

.dbmaint.col.fn:{[arg;col;fn;opts]
 o:$[99h=type opts;opts;()!()];
 op:(`op`col`fn!(`fnCol;col;fn)),o;
 .dbmaint.table.alter[arg;enlist op;o]
 }

d).dbmaint.col.fn
 Apply a column transform function across partitions (or splay/flat table), optionally changing column type via `tipe in opts
 q) .dbmaint.col.fn[arg;`price;{x*100};()!()]

.dbmaint.col.copy:{[arg;srcCol;dstCol]
 .dbmaint.table.alter[arg;enlist `op`srcCol`dstCol!(`copyCol;srcCol;dstCol);()!()]
 }

d).dbmaint.col.copy
 Duplicate an existing column to dstCol across all partitions (or splay/flat table)
 q) .dbmaint.col.copy[arg;`price;`raw_price]

.dbmaint.col.fill:{[arg;col;val]
 .dbmaint.table.alter[arg;enlist `op`col`default`fillNulls!(`setDefault;col;val;1b);()!()]
 }

d).dbmaint.col.fill
 Fill null/empty entries in a column with val across all partitions (or splay/flat table)
 q) .dbmaint.col.fill[arg;`fee;0.0]

.dbmaint.col.setAttr:{[arg;col;hattr]
 .dbmaint.table.alter[arg;enlist `op`col`hattr!(`setAttr;col;hattr);()!()]
 }

d).dbmaint.col.setAttr
 Set or clear the on-disk hattr (*, s, p, g, S, u) on a column and re-sort if needed
 q) .dbmaint.col.setAttr[arg;`sym;"p"]

.dbmaint.col.reorder:{[arg;newCols]
 .dbmaint.table.alter[arg;enlist `op`cols!(`reorderCols;newCols);()!()]
 }

d).dbmaint.col.reorder
 Reorder columns across all partitions (or splay/flat table)
 q) .dbmaint.col.reorder[arg;`time`sym`price`size]

/ --- Native compression defaults & atomic HDB recompression ---

.dbmaint.cachedZd:0#0j

.dbmaint.parseZd:{[x;def]
 v:$[10h=type x;"J"$(" " vs ssr[trim x;",";" "]) except enlist"";
     (type x) in 6 7 8 9h;"j"$x;
     0h=type x;"j"$raze x;
     0#0j];
 if[(3<>count v) or any null v;:def];
 if[(v[0]<12j) or (v[0]>20j) or (v[1]<0j) or (v[1]>5j) or v[2]<0j;:def];
 v
 }

d).dbmaint.parseZd
 Parse a 3-element kdb+ compression parameter triple (logicalBlockSize, algorithm, zipLevel) with fallback to def
 q) .dbmaint.parseZd["17 5 1";17 1 0]

.dbmaint.defaultZd:{[]
 if[3=count .dbmaint.cachedZd;:.dbmaint.cachedZd];
 p:hsym `$.self.normPath[.self.userTmp],"/dbmaint_zd_probe_",string[.z.i],"_",string "j"$.z.P;
 ok:@[{[p]
   (p,17 5 1) set til 256;
   st:-21!p;
   @[hdel;p;{}];
   (99h=type st) and 5i=st`algorithm
   };p;{[p;e] @[hdel;p;{}]; 0b}[p]];
 .dbmaint.cachedZd:$[ok;17 5 1;17 1 0];
 .dbmaint.cachedZd
 }

d).dbmaint.defaultZd
 Auto-detect optimal built-in kdb+ compression triple: returns 17 5 1 (zstd level 1) when supported by this kdb+ binary, else falls back to 17 1 0 (qipc)
 q) .dbmaint.defaultZd[]

.dbmaint.io.physBytes:{[p]
 p:.dbmaint.carg p;
 info:@[-21!;p;{()}];
 if[99h=type info;if[`compressedLength in key info;:"j"$info`compressedLength]];
 "j"$@[hcount;p;0j]
 }

d).dbmaint.io.physBytes
 Return actual physical bytes on disk for file p (compressedLength from -21! if kdb+-compressed, else hcount)
 q) .dbmaint.io.physBytes `:data/hdb/2026.12.24/trade/time

.dbmaint.io.moveFile:{[src;dst]
 s:1_string .dbmaint.carg src;
 d:1_string .dbmaint.carg dst;
 cmd:$["w"~.self.os;
  .bt.print["cmd /c move /Y \"%0\" \"%1\" >nul"] (ssr[s;"/";"\\"];ssr[d;"/";"\\"]);
  .bt.print["mv -f '%0' '%1'"] (ssr[s;"'";"'\\''"];ssr[d;"'";"'\\''"])];
 .dbmaint.io.retry[{system x; 1b};cmd]
 }

.dbmaint.hdb.recompress:{[hdbDir;opts]
 empty:flip`date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(`date$();`$();`$();`$();0#0f;0#0f;0#0f;0#0b;());
 hd:.dbmaint.carg hdbDir;
 if[()~key hd;:empty];
 o:$[99h=type opts;opts;()!()];
 getO:{[d;k;def] $[k in key d;d k;def]};
 zd:.dbmaint.parseZd[getO[o;`zd;.dbmaint.defaultZd[]];.dbmaint.defaultZd[]];
 dryRun:"b"$getO[o;`dryRun;0b];
 minB:"j"$getO[o;`minBytes;4096j];
 onlySm:"b"$getO[o;`onlySmaller;1b];
 fDates:(),getO[o;`dates;0#0Nd];
 fDates:fDates where not null fDates;
 fTbls:(),getO[o;`tables;0#`];
 fTbls:fTbls where not null fTbls;
 ks:key hd;
 if[not 11h=type ks;:empty];
 dParts:ks where .dbmaint.part.isPartDir[`date;] each ks;
 dVals:"D"$string dParts;
 if[0<count fDates;
  keep:dVals in fDates;
  dParts:dParts where keep;
  dVals:dVals where keep;
  ];
 if[0=count dParts;:empty];
 ctx:`hd`zd`dryRun`minB`onlySm`fTbls!(hd;zd;dryRun;minB;onlySm;fTbls);
 rows:raze {[ctx;dp;dv]
  pDir:.Q.dd[ctx`hd;dp];
  tKs:key pDir;
  if[not 11h=type tKs;:()];
  tKs:tKs where {[pDir;tk] p:.Q.dd[pDir;tk]; (11h=type key p) and `.d in key p}[pDir;] each tKs;
  if[0<count ctx`fTbls;tKs:tKs inter ctx`fTbls];
  raze {[ctx;dv;pDir;tn]
   tDir:.Q.dd[pDir;tn];
   cKs:(key tDir) except `.d;
   cKs:cKs where not any (string cKs) like/: ("*.recomp.tmp";"*.recomp.tmp#";"*#");
   raze {[ctx;dv;tn;tDir;ck]
    fp:.Q.dd[tDir;ck];
    if[not fp~key fp;:()];
    fpH:.Q.dd[tDir;`$string[ck],"#"];
    hasH:fpH~key fpH;
    st:@[-21!;fp;{()}];
    isComp:$[99h=type st;`compressedLength in key st;0b];
    origPhys:$[isComp;"j"$st`compressedLength;"j"$@[hcount;fp;0j]];
    origUncomp:$[isComp;"j"$st`uncompressedLength;origPhys];
    stH:$[hasH;@[-21!;fpH;{()}];()];
    isCompH:$[hasH and 99h=type stH;`compressedLength in key stH;0b];
    origPhysH:$[not hasH;0j;isCompH;"j"$stH`compressedLength;"j"$@[hcount;fpH;0j]];
    origUncompH:$[not hasH;0j;isCompH;"j"$stH`uncompressedLength;origPhysH];
    origTot:origPhys + origPhysH;
    if[origTot < ctx`minB;
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`skip_small;origTot%1048576f;origTot%1048576f;0f;1b;"below minBytes")
     ];
    zd:ctx`zd;
    sameMain:$[isComp;(st[`algorithm]="i"$zd 1) and (st[`zipLevel]="i"$zd 2) and (st[`logicalBlockSize]="i"$zd 0);0b];
    sameH:$[not hasH;1b;isCompH;(stH[`algorithm]="i"$zd 1) and (stH[`zipLevel]="i"$zd 2) and (stH[`logicalBlockSize]="i"$zd 0);0b];
    if[sameMain and sameH;
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`skip_same;origTot%1048576f;origTot%1048576f;0f;1b;"already target zd")
     ];
    if[ctx`dryRun;
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`dry_recompress;origTot%1048576f;origTot%1048576f;0f;1b;.bt.print["would recompress to %0"] enlist " " sv string zd)
     ];
    tmpF:.Q.dd[tDir;`$string[ck],".recomp.tmp"];
    tmpH:.Q.dd[tDir;`$string[ck],".recomp.tmp#"];
    cln:{[a;b] if[a~key a;@[hdel;a;{}]]; if[b~key b;@[hdel;b;{}]]};
    cln[tmpF;tmpH];
    cRes:@[{-19!(x;y;"i"$z 0;"i"$z 1;"i"$z 2); `ok`err!(1b;"")}[fp;tmpF;];zd;{[e] `ok`err!(0b;e)}];
    if[not cRes`ok;
     cln[tmpF;tmpH];
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`error;origTot%1048576f;origTot%1048576f;0f;0b;.bt.print["-19! failed: %0"] enlist cRes`err)
     ];
    stNew:@[-21!;tmpF;{()}];
    newComp:$[99h=type stNew;`compressedLength in key stNew;0b];
    newPhys:$[newComp;"j"$stNew`compressedLength;"j"$@[hcount;tmpF;0j]];
    newUncomp:$[newComp;"j"$stNew`uncompressedLength;newPhys];
    hasTmpH:tmpH~key tmpH;
    stNewH:$[hasTmpH;@[-21!;tmpH;{()}];()];
    newCompH:$[hasTmpH and 99h=type stNewH;`compressedLength in key stNewH;0b];
    newPhysH:$[not hasTmpH;0j;newCompH;"j"$stNewH`compressedLength;"j"$@[hcount;tmpH;0j]];
    newUncompH:$[not hasTmpH;0j;newCompH;"j"$stNewH`uncompressedLength;newPhysH];
    newTot:newPhys + newPhysH;
    hMismatch:hasH and ((not hasTmpH) or (not newUncompH=origUncompH));
    if[(not newUncomp=origUncomp) or hMismatch or ((zd[1]>0j) and not newComp);
     cln[tmpF;tmpH];
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`error;origTot%1048576f;origTot%1048576f;0f;0b;"verification mismatch")
     ];
    if[(ctx`onlySm) and newTot >= origTot;
     cln[tmpF;tmpH];
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`skip_larger;origTot%1048576f;origTot%1048576f;0f;1b;"compressed size not smaller")
     ];
    mvOk:@[{.dbmaint.io.moveFile[x;y]; 1b}[tmpF;];fp;{0b}];
    if[mvOk and hasH and hasTmpH;
     mvOk:@[{.dbmaint.io.moveFile[x;y]; 1b}[tmpH;];fpH;{0b}];
     ];
    if[not mvOk;
     cln[tmpF;tmpH];
     :enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`error;origTot%1048576f;origTot%1048576f;0f;0b;"swap failed (file locked?)")
     ];
    enlist `date`tname`col`action`beforeMB`afterMB`freedMB`ok`detail!(dv;tn;ck;`recompress;origTot%1048576f;newTot%1048576f;(origTot-newTot)%1048576f;1b;.bt.print["zd=%0"] enlist " " sv string zd)
    }[ctx;dv;tn;tDir;] each cKs
   }[ctx;dv;pDir;] each tKs
  }[ctx]'[dParts;dVals];
 if[0=count rows;:empty];
 rows
 }

d).dbmaint.hdb.recompress
 Atomically recompress date-partitioned HDB columns in-place using native -19! (streaming, constant RAM, preserving attributes & enums) with verification and dryRun support
 q) .dbmaint.hdb.recompress[":data/hdb";`dates`zd`dryRun!(enlist 2026.12.24;17 5 1;1b)]
