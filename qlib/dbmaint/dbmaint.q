
d)lib %btick2%/qlib/dbmaint/dbmaint.q
 On-disk kdb+ HDB maintenance and Unix-like file helpers (partitioned, splayed, flat, and par.txt saves/sorts plus ls, touch, mkdir, cp, rm, head, tail).
 q) .import.require `dbmaint

.dbmaint.summary:{ `ls`touch`mkdir`rm`cp`head`tail`save`sortOnly }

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
 storage[`path]:.Q.dd[arg`dir;(data2 storage`partitionCol),arg`tblName];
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
 storage[`path]:.Q.dd[storage`dir;(data2 storage`partitionCol),arg`tblName];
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
 if[not 99h=type arg;:(`dir`tblName`symFile`gz!`:demo1`demoTbl`sym,enlist 17 1 0),.bt.md[`storage]`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time];
 if[not all `dir`tblName`storage in key arg;'`.dbmaint.save.missing_arg];
 if[not arg[`storage;`type] in `partition`splay`flat`par;'`.dbmaint.save.wrong_arg];
 arg:(`symFile`gz!(`sym;17 1 0)),arg;
 arg[`dir]:.dbmaint.carg arg`dir;
 .dbmaint[arg[`storage]`type][arg;storage:arg`storage;data]
 }

d).dbmaint.save
 Save table data to disk in `partition, `splay, `flat, or `par format with enumeration, sorting, `p# attribute, and compression
 q) .dbmaint.save[arg] data

.dbmaint.sortOnly:{[arg;data0]
 if[not 99h=type arg;:(`dir`tblName`symFile`gz!`:demo1`demoTbl`sym,enlist 17 1 0),.bt.md[`storage]`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time];
 if[not all `dir`tblName`storage in key arg;'`.dbmaint.sortOnly.missing_arg];
 if[not arg[`storage;`type] in `partition`splay`flat`par;'`.dbmaint.sortOnly.wrong_arg];
 arg:(`symFile`gz!(`sym;17 1 0)),arg;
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
 storage[`path]:.Q.dd[arg`dir;(data2 storage`partitionCol),arg`tblName];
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
 storage[`path]:.Q.dd[storage`dir;(data2 storage`partitionCol),arg`tblName];
 k:exec c from meta storage`path;
 k1:(storage[`partAttrCol`sortCol] except `) inter k;
 ind:exec ind from k1 xasc update ind:i from flip k1!{[arg;storage;k2] @[get;.Q.dd[storage`path;k2];()]}[arg;storage]@'k1;
 (p,arg`gz) set `p#(@[get;p:.Q.dd[storage`path;storage`partAttrCol];()]) ind;
 {[arg;storage;ind;k0] (p,arg`gz) set (@[get;p:.Q.dd[storage`path;k0];()]) ind }[arg;storage;ind]@'k except storage`partAttrCol
 }
