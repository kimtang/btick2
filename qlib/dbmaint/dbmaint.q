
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

.dbmaint.part.today:{[ptype]
 if[not .dbmaint.part.valid ptype;'`.dbmaint.part.invalid_type];
 $[ptype=`date;.z.D;ptype=`month;"m"$.z.D;ptype=`year;"j"$`year$.z.D;0nj]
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
   (0h=type v) and 0<count v;{$[(20h<=type x) and type[x]<77h;y `long$x;x til count x]}[;symVec] each v;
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
 symPath set get symFile;
 .dbmaint.part.archiveSym[arg;pdirSym;symFile];
 if[$[`runChk in key arg;arg`runChk;1b];@[{.Q.chk x};hdbDir;{()}]];
 count tbl
 }

d).dbmaint.part.write
 Write (replace or append) a generic HDB partition (`date/`month/`year/`int) with enumeration, hattr sorting, compression, optional archive, and .Q.chk
 q) .dbmaint.part.write[arg;tbl]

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
