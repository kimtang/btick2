
.d.rspace:{[x] ltrim x}

.d.getPath:{[x]
 v:$[-11h=type x;get x;x];
 while[104h=type v;v:first get v];
 if[not 100h=type v;:`];
 g:get v;
 if[not 4h=type g 0;:`];
 `$first -3#g
 }

.d.es:{[doc]
 line0:trim first "\n" vs ssr[doc;"\r";""];
 k:`$first " " vs line0;
 if[k in key .doc.e0;:.doc.e0[k][`]doc];
 fullPath:@[.d.getPath;k;{`}];
 :.doc.e0[`fnc][fullPath;doc]
 }

.d.e:{[doc] @[.d.es;doc;{'`$x}] }

.d.es1:{[fullPath;doc]
 line0:trim first "\n" vs ssr[doc;"\r";""];
 k:`$first " " vs line0;
 if[k in key .doc.e0;:.doc.e0[k][fullPath;doc]];
 :.doc.e0[`fnc][fullPath;doc]
 }

.d.e1:{[fullPath;doc]
 .[.d.es1;(fullPath;doc);{'`$x}]
 }

.doc.r:{[x] ltrim x}

.doc.roots:{[] $[`roots in key `.import;get `.import.roots;`qlib`blib]}

.doc.parsePath:{[fullPath]
 if[-11h=type fullPath;fullPath:string fullPath];
 if[not 10h=type fullPath;:`repo`root`lib`file!````];
 p:.self.normPath ssr[fullPath;"\r";""];
 if[(0<count p) and ":"=first p;p:1_p];
 if[0=count p;:`repo`root`lib`file!````];
 con:$[`con in key `.import.repository;get `.import.repository.con;(1#`btick2)!enlist .self.btick2];
 con:.self.normPath each con;
 roots:.doc.roots[];
 m:{[p;r] seg:"/",string[r],"/"; s:seg vs p; $[1<count s;(1b;r;first s;seg sv 1_s);(0b;`;"";"")]}[p]@'roots;
 hit:first where m[;0];
 if[null hit;:`repo`root`lib`file!````];
 r:m[hit;1];
 prefix:.self.normPath m[hit;2];
 rest:m[hit;3];
 repo:first where con~\:prefix;
 s:"/" vs rest;
 lib:$[0<count s;`$first s;`];
 file:$[1<count s;`$"/" sv 1_s;`];
 `repo`root`lib`file!(repo;r;lib;file)
 }

.doc.conLib:4!flip`repo`root`lib`file`description`example!()
.doc.conFunc:5!flip`repo`root`lib`file`fnc`description`example`body!()

.doc.e0:()!()
.doc.e0[`txt]:{[fullPath;doc]}

.doc.e0[`lib]:{[fullPath;doc]
 x:"\n" vs ssr[doc;"\r";""];
 tok:{x where 0<count each x} " " vs trim x 0;
 path:$[1<count tok;ssr[tok 1;"\\";"/"];""];
 spath:"/" vs path;
 m:$[4<=count spath;
  `repo`root`lib`file!(`$ssr[;"%";""] spath 0;`$spath 1;`$spath 2;`$"/" sv 3_spath);
  .doc.parsePath fullPath];
 body:.doc.r each 1_x;
 ind:body like "?)*";
 example:"\n" sv body where ind;
 description:"\n" sv body where not ind;
 `.doc.conLib upsert m,`description`example!(description;example);
 }

.doc.e0[`fnc]:{[fullPath;doc]
 m:.doc.parsePath fullPath;
 x:"\n" vs ssr[doc;"\r";""];
 fnc:`$trim x 0;
 body:.doc.r each 1_x;
 ind:body like "?)*";
 example:"\n" sv body where ind;
 description:"\n" sv body where not ind;
 `.doc.conFunc upsert m,`fnc`description`example`body!(fnc;description;example;@[{get x};fnc;{:()}]);
 }

d)lib %btick2%/qlib/doc/doc.q
 Library to register and query inline d) documentation for modules and functions across qlib and blib roots.
 Loaded during bootstrap right after self.q.
 q) .doc.summary[]

.doc.summary:{
 if[max x~/:(`;::);:.doc.conLib];
 if[x~`lib;:.doc.conLib];
 if[x~`fnc;:.doc.conFunc];
 if[-11h=type x;
  if[x in .doc.roots[];:select from .doc.conLib where root=x];
  r:0!select from .doc.conFunc where (lib = x) or fnc = x;
  :$[1=count r;r 0;r]
  ];
 if[10h=type x;r:0!select from .doc.conFunc where (lib like x) or fnc like x;:$[1=count r;r 0;r] ];
 if[11h=type x;:.doc.summary@'x ];
 s:0!select from .doc.conFunc where body~\:x;
 if[0<count s;:s 0];
 .doc.conFunc
 }

d).doc.summary
 Query registered library or function documentation by mode (`lib, `fnc, `qlib, `blib), symbol, wildcard string, symbol list, or function value
 q) .doc.summary[]
 q) .doc.summary `lib
 q) .doc.summary `fnc
 q) .doc.summary `qlib
 q) .doc.summary `doc
 q) .doc.summary ".doc.*"
 q) .doc.summary .doc.summary

.doc.example:{
 r:.doc.summary x;
 if[not 99h=type r;:r];
 if[not 11h=type key r;:r];
 r`example
 }

d).doc.example
 Return the example block string for a single documented function, or the summary table if multiple entries match
 q) .doc.example `.doc.summary
 q) .doc.example .doc.summary
 q) .doc.example `doc
