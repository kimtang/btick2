d)lib %btick2%/qlib/import/import.q
 Library to resolve and import modules across repositories and module roots (qlib and blib) into kdb+.
 q) .import.summary[] / Automatically loaded on startup

.import.repository.con:(1#`btick2)!enlist .self.btick2

if[()~key `.import.roots;.import.roots:`qlib`blib];

.import.module0.con:enlist`arg`path`ltime0`ftime`dtime`cmd`error!({};"**";0np;0np;0nn;"**";`)

.import.findMod:{[repos;lib]
 repos:((),repos) inter key .import.repository.con;
 if[0=count repos;:`repository`root!``];
 pairs:raze {[r] (enlist r),/:.import.roots}@'repos;
 hits:pairs where {[lib;p]
  base:.import.repository.con p 0;
  if[0=count base;:0b];
  lib in key hsym `$.bt.print["%base%/%root%"] `base`root!(base;p 1)
  }[lib]@'pairs;
 if[0=count hits;:`repository`root!``];
 r0:hits[0;0];
 sameRepo:hits where hits[;0]=r0;
 if[1<count sameRepo;
  .bt.stdOut0[`warn;`import] .bt.print["module '%lib%' exists in multiple roots of repo '%repo%' (%roots%); using '%chosen%'"] `lib`repo`roots`chosen!(lib;r0;"," sv string sameRepo[;1];hits[0;1]);
  ];
 `repository`root!(hits[0;0];hits[0;1])
 }

d).import.findMod
 Locate the first (repository;root) containing a module directory across the given repositories and .import.roots
 q) .import.findMod[key .import.repository.con;`os]

.import.checkCollisions:{[]
 rows:raze {[repo]
  base:.import.repository.con repo;
  raze {[repo;base;rt]
   mods:key hsym `$.bt.print["%base%/%rt%"] `base`rt!(base;rt);
   mods:mods where not mods like ".*";
   if[0=count mods;:flip`repo`root`lib!(`$();`$();`$())];
   ([]repo:count[mods]#repo; root:count[mods]#rt; lib:mods)
   }[repo;base]@'.import.roots
  }@'key .import.repository.con;
 if[0=count rows;:flip`repo`lib`roots!(`$();`$();())];
 select roots:root by repo,lib from rows where 1<(count;i) fby ([]repo;lib)
 }

d).import.checkCollisions
 Return a table of any module names that exist in more than one root (e.g. both qlib and blib) within the same repository
 q) .import.checkCollisions[]

.import.cpath0:()!()
.import.cpath0[`dict]:{
 repo:x`repository;
 if[not repo in key .import.repository.con;
  '`$.bt.print["import_repo_not_found:%0"] repo
  ];
 rt:$[`root in key x; x`root; $[null r:(.import.findMod[repo;x`module])`root; first .import.roots; r]];
 x0:x,`repository`root!(.import.repository.con repo;rt);
 :.bt.print["%repository%/%root%/%module%/%file%"] x0
 }

.import.cpath0[`symbol]:{
 cnt:count x0:` vs x;
 k:key .import.repository.con;
 if[1=cnt;
  m:.import.findMod[k;x];
  if[null m`repository;'`$.bt.print["import_module_not_found:%0"] x];
  x:m,`module`file!(x;.bt.print["%0.q"]x)
  ];
 if[(2=cnt) and x0[0] in k;
  m:.import.findMod[x0 0;x0 1];
  if[null m`repository;'`$.bt.print["import_module_not_found:%0"] x];
  x:`repository`root`module`file!(x0 0;m`root;x0 1;.bt.print["%1.q"]x0)
  ];
 if[(2=cnt) and not x0[0] in k;
  m:.import.findMod[k;x0 0];
  if[null m`repository;'`$.bt.print["import_module_not_found:%0"] x0 0];
  x:m,`module`file!(x0 0;.bt.print["%1.q"]x0)
  ];
 if[(3<=cnt) and x0[0] in k;
  if[x0[1] in .import.roots;
   f:$[3=cnt;.bt.print["%0.q"]x0 2;.bt.print["%0.q"] enlist "/" sv string 3_x0];
   x:`repository`root`module`file!(x0 0;x0 1;x0 2;f)
   ];
  if[not x0[1] in .import.roots;
   m:.import.findMod[x0 0;x0 1];
   if[null m`repository;'`$.bt.print["import_module_not_found:%0"] x0 1];
   x:`repository`root`module`file!(x0 0;m`root;x0 1;.bt.print["%0.q"] enlist "/" sv string 2_x0)
   ];
  ];
 if[(3<=cnt) and not x0[0] in k;
  m:.import.findMod[k;x0 0];
  if[null m`repository;'`$.bt.print["import_module_not_found:%0"] x0 0];
  x:m,`module`file!(x0 0;.bt.print["%0.q"] enlist "/" sv string 1_x0)
  ];
 :.import.cpath0[`dict] x
 }

.import.cpath0[`character]:{
 :.bt.print[x] .import.repository.con
 }

.import.cpath:{
 if[max x~/:(`;::;"";" ");:.import.repository.con];
 if[not abs[type x] in 99 11 10h;'`import_invalid_arg];
 t:(99 11 10h!`dict`symbol`character) abs type x;
 :.import.cpath0[t] x
 }

d).import.cpath
 Resolve a module symbol, dict, or template path string into a concrete .q file path across all configured repositories and roots (qlib, blib)
 q) .import.cpath `self
 q) .import.cpath "%btick2%/qlib/self/self.q"
 q) .import.cpath `repository`module`file!(`btick2;`os;"os.q")
 q) .import.cpath `btick2.import
 q) .import.cpath `btick2.qlib.qtx.pool
 q) .import.cpath `qtx.pool

.import.loadFile:{[x]
 loaded:"b"$count select from .import.module0.con where path~\:x`path,null error;
 if[loaded and not x`reload;:()];
 x:update dtime:ftime - ltime0 from x,(``ftime!(`;.z.P)),@[{`result`error!(system x;`)};x`cmd;{`result`error!(();`$x)}];
 `.import.module0.con insert x:cols[.import.module0.con]#x;
 x
 }

.import.module1:{[x]
 p:@[{`path`error!(.import.cpath x;`)};x`arg;{`path`error!("";`$x)}];
 if[not null p`error;
  r:`arg`path`ltime0`ftime`dtime`cmd`error!(x;"";.z.P;.z.P;0nn;"";p`error);
  `.import.module0.con insert r;
  :r
  ];
 cmd:.bt.print["l %path%"] .bt.md[`path]path:p`path;
 result:(`arg`path`ltime0`ftime`cmd`error!(x;path;.z.P;0np;cmd;`)),x;
 :.import.loadFile result
 }

.import.module2:{[x]
 :.import.module1 `reload`arg!(1b;x)
 }

.import.module:{[x]
 if[max x~/:(`;::);:1_.import.module0.con];
 if[99h=type x;:.import.module2 x];
 if[10h=type x;x:enlist x];
 :.import.module2@'x
 }

d).import.module
 Load (always reloading) one or more modules by symbol, dict, or path template; call with [] to inspect load history
 q) .import.module[]
 q) .import.module `os
 q) .import.module `btick2.os
 q) .import.module `repository`module`file!(`btick2;`os;"os.q")
 q) .import.module "%btick2%/qlib/self/self.q"

.import.require2:{[x]
 :.import.module1 `reload`arg!(0b;x)
 }

.import.require:{[x]
 if[max x~/:(`;::);:1_.import.module0.con];
 if[99h=type x;:.import.require2 x];
 if[10h=type x;x:enlist x];
 :.import.require2@'x
 }

d).import.require
 Load one or more modules idempotently (skipping files already loaded without error); call with [] to inspect load history
 q) .import.require[]
 q) .import.require `os`util
 q) .import.require `repository`module`file!(`btick2;`os;"os.q")

.import.require`os`util`json;

.import.summary:{
 if[max x~/:(`;::);x:key .import.repository.con];
 if[11h=type x;:raze .import.summary@'x];
 if[not x in key .import.repository.con;:0#.doc.conLib];
 base:.import.repository.con x;
 {[base;rt]
  rpath:`$.bt.print[":%base%/%rt%"] `base`rt!(base;rt);
  if[()~key rpath;:()];
  allFolder:.os.treen[3]rpath;
  dignore:`,raze{`$ssr[string x;".dignore";]@/: ssr[;"\r";""] each read0 x}@'exec fullPath from allFolder where fullPath like "*.dignore";
  allFiles:.os.treeIgnore[dignore]rpath;
  {[fullPath]
   src:ssr[;"\r";""] each read0 fullPath;
   a:"d)"~/:2#/:src;
   if[not any a;:()];
   b:enlist[" "]~/:1#/:src;
   b:{x[;0]!x}value group sums neg[b] + 1 + a;
   {[fp;blk] .[.d.e1;(fp;blk);{[fp;e] .bt.stdOut0[`warn;`import] .bt.print["doc parse error in %0: %1"] (fp;e)}[fp]]}[fullPath]@'{"\n" sv @[x;0;{ssr[x;"d)";""]}]}@'src b where a;
   }@'exec fullPath from allFiles where fullPath like "*.q";
  }[base]@'.import.roots;
 :`repo`root`lib xasc select from .doc.conLib where repo=x
 }

d).import.summary
 Scan .q files across all roots (qlib, blib) in one or more repositories, parse d) blocks, and return documented libraries
 q) .import.summary[]
 q) .import.summary `btick2

if[()~key `.import.json;.import.json:`default];

.import.getConfig:{
 if[max x~/:(`;::);x:.import.json];
 s:$[10h=type x;x;string x];
 if[(any s in "/\\:") or s like "*.json";
  p:.self.normPath s;
  if[(0<count p) and ":"=first p;p:1_p];
  base:last "/" vs p;
  nm:`$$[base like "*.json";-5_base;base];
  :`name`path!(nm;hsym `$p)
  ];
 `name`path!(`$s;`$.bt.print[":%home%/%cfg%.json"] ((1#`cfg)!1#`$s),.self)
 }

d).import.getConfig
 Resolve a config name (under .self.home) or direct JSON file path into `name`path
 q) .import.getConfig[]
 q) .import.getConfig `custom
 q) .import.getConfig "./myproj.json"

.import.cfgDir:{[p]
 s:.self.normPath $[10h=type p;p;string p];
 if[(0<count s) and ":"=first s;s:1_s];
 isAbs:$[(2<=count s) and ":"=s 1;1b;(0<count s) and "/"=first s;1b;0b];
 if[not isAbs;s:.import.collapsePath .self.getCwd[],"/",s];
 "/" sv -1_"/" vs s
 }

.import.collapsePath:{[s]
 s:.self.normPath s;
 leadSlash:(0<count s) and "/"=first s;
 parts:"/" vs s;
 parts:parts where not parts~\:enlist ".";
 out:{[acc;seg]
  if[seg~"";:acc];
  if[seg~"..";
   if[0<count acc;
    la:last acc;
    if[(not la~"..") and not (2=count la) and ":"=la 1;:-1_acc];
    ];
   ];
  acc,enlist seg
  }/[();parts];
 res:"/" sv out;
 if[(2=count res) and ":"=res 1;res,:"/"];
 $[leadSlash;"/",res;res]
 }

.import.resolveRel:{[baseDir;p]
 if[-10h=type p;p:enlist p];
 d:$[0<count baseDir;.self,.bt.md[`configDir] baseDir;.self];
 s:.self.normPath .bt.print[p] d;
 if[0=count s;:s];
 isAbs:$[(2<=count s) and ":"=s 1;1b;(0<count s) and "/"=first s;1b;(0<count s) and ":"=first s;1b;0b];
 if[isAbs or 0=count baseDir;:s];
 if[s~enlist ".";:baseDir];
 .import.collapsePath baseDir,"/",s
 }

.import.readPath:{[x]
 empty:flip`name`path!(`$();`$());
 if[not x ~ key x;:empty];
 config:@[{.j.k "c"$read1 x};x;{[p;e] .bt.stdOut0[`warn;`import] .bt.print["invalid json in %0: %1"] (p;e); ()!()}[x]];
 if[(not 99h=type config) or not `dependsOn in key config;:empty];
 dependsOn:config`dependsOn;
 if[(not 99h=type dependsOn) or not `config in key dependsOn;:empty];
 config0:dependsOn`config;
 if[(not 99h=type config0) or 0=count config0;:empty];
 baseDir:.import.cfgDir x;
 tbl:flip`name`path!(key config0;{[v] $[99h=type v;v`path;v]}@'value config0);
 tbl:update path:{[baseDir;name;p]
  if[-10h=type p;p:enlist p];
  if[(10h=type p) and p like "home";:`$.bt.print[":%home%/%name%.json"] .self,.bt.md[`name]name];
  if[10h=type p;:hsym `$.import.resolveRel[baseDir;p]];
  if[-11h=type p;:hsym p];
  `
  }[baseDir]'[name;path] from tbl;
 select from tbl where not null path
 }

.import.pconfig:{[config]
 if[(not 99h=type config) or 0=count config;:()!()];
 tmp:.util.ctable config;
 .util.cdict {[x] if[not (l:last x`sym) in `$'upper[t],t:.Q.t except" ";:x]; x[`sym]: -1_x`sym; x[`v]: (string[l]0)$x`v;x }@'tmp
 }

d).import.pconfig
 Convert a nested config dictionary whose leaf keys end in kdb+ type chars into typed values
 q) .import.pconfig `a`b!(enlist[`J]!enlist "42";enlist[`S]!enlist "ok")

.import.extRepoAt:{[cfg;cfgPath]
 empty:flip`name`path!(`$();());
 if[(not 99h=type cfg) or not `dependsOn in key cfg;:empty];
 dep:cfg`dependsOn;
 if[(not 99h=type dep) or not `repository in key dep;:empty];
 r:dep`repository;
 if[(not 99h=type r) or 0=count r;:empty];
 baseDir:$[max cfgPath~/:(`;::;"");"";.import.cfgDir cfgPath];
 ([]name:key r; path:{[baseDir;x] p:$[99h=type x;x`path;x]; $[10h=abs type p;.import.resolveRel[baseDir;p];p]}[baseDir;]@'value r)
 }

.import.extRepo:{[cfg] .import.extRepoAt[cfg;`] }

.import.init:{
 default:`$.bt.print[":%btick2%/qlib/repository/template/config/default.json"] .self;
 conf:.import.getConfig[];
 if[(not conf[`path] ~ key conf`path) and default ~ key default;conf[`path] 1: read1 default];
 allConfigs:{
  r:raze .import.readPath@'x`path;
  if[0=count r;:x];
  x,update priority:i+1+max x`priority from select from r where not path in x`path
  } over update priority:i from enlist conf;
 allConfigs:select from allConfigs where {x ~ key x}@'path;
 if[0=count allConfigs;
  .import.allConfig:allConfigs;
  .import.repository.con:(1#`btick2)!enlist .self.btick2;
  .import.config:()!();
  :()
  ];
 allConfigs:update cfg:{[p] @[{.json.k .j.k "c"$read1 x};p;{[p;e] .bt.stdOut0[`error;`import] .bt.print["failed to parse config %0: %1"] (p;e); ()!()}[p]]}@'path from allConfigs;
 ordered:`priority xdesc allConfigs;
 allRepositories:raze .import.extRepoAt'[ordered`cfg;ordered`path];
 allRepositories:select from allRepositories where (10h=type each path), not {()~key hsym `$.self.normPath x}@'path;
 allRepositories:update path:.self.normPath each path from allRepositories;
 allRepositories:0!select last path by name from allRepositories;
 .import.allConfig:allConfigs;
 .import.repository.con:((1#`btick2)!enlist .self.btick2),exec name!path from allRepositories;
 .import.config:.util.deepMerge over exec cfg from ordered;
 }

d).import.init
 Load .import.json and its transitive dependsOn.config files, register repositories in .import.repository.con, and merge config into .import.config
 q) .import.init[]

.import.status:{
 a:count select from .import.module0.con where not null error;
 b:count select from .bt.history where not null error;
 `healthy`error 0<a+b
 }

d).import.status
 Return `healthy if neither .import.module0.con nor .bt.history contains errors, otherwise `error
 q) .import.status[]

if[`.doc.summary ~ key `.doc.summary;.import.doc:.doc.summary];

.bt.add[`;`.import.init_loop]{}
.bt.addDelay[`.import.init]{`tipe`time!(`in;00:00:01)}
.bt.add[`.import.init_loop;`.import.init]{}

.import.init[]
if[.self.mode=`user;.bt.action[`.import.init_loop] ()!()];
