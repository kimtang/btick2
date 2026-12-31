
.import.require`tidyq;

d)lib %btick2%/qlib/plant/plant.q
 Plant topology loader and parser for plant.json definitions: supports template inheritance ("extends"), optional external schema files, multi-instance process expansion ("instance": N with %id%), process/schema tables, validation, listing, and scaffolding.
 q) .import.require `plant

.plant.summary:{ `load`list`validate`create`process`schema`dataDir`cFile`getProcs }

d).plant.summary
 Return the list of public functions provided by plant
 q) .plant.summary[]

.plant.resolveRoot:{[root]
 if[max root~/:(`;::;"");root:`btick2];
 if[(-11h=type root) and root in key .import.repository.con;:`$.import.repository.con root];
 if[10h=type root;:`$root];
 root
 }

.plant.list:{[root]
 r:.plant.resolveRoot root;
 pdir:`$.bt.print[":%0/plant"] enlist r;
 f:key pdir;
 if[not 11h=type f;:0#`];
 f:f where f like "*.json";
 asc `$ -5_/: string f
 }

d).plant.list
 List available plant names (without .json) under <root>/plant/ (accepts repo symbol or directory path)
 q) .plant.list `btick2

.plant.dmerge:{[d1;d2]
 if[(not 99h=type d1) or 0=count d1;:$[99h=type d2;d2;()!()]];
 if[(not 99h=type d2) or 0=count d2;:d1];
 ` _ (((1#`)!enlist (::)),d1),d2
 }

.plant.dset:{[d;k;v] .plant.dmerge[d;(enlist k)!enlist v] }

.plant.mergeExtSchemas:{[jobj;root;plant]
 sdir:`$.bt.print[":%0/plant/%1/schemas"] (root;plant);
 envs:key sdir;
 if[not 11h=type envs;:jobj];
 envs:envs where {11h=type key x}@'.Q.dd[sdir;] each envs;
 if[0=count envs;:jobj];
 {[j;sdir;env]
  edir:.Q.dd[sdir;env];
  files:key edir;
  files:files where files like "*.json";
  if[0=count files;:j];
  envObj:$[env in key j;j env;()!()];
  schObj:$[`schema in key envObj;envObj`schema;()!()];
  schObj:{[sc;edir;f]
   s:.j.k "c"$read1 .Q.dd[edir;f];
   tname:$[`tname in key s;`$s`tname;`$ -5_string f];
   s:`tname _ s;
   cur:$[tname in key sc;sc tname;()!()];
   if[(`defaults in key s) and `defaults in key cur;cur:`defaults _ cur];
   .plant.dset[sc;tname;.util.deepMerge[cur;s]]
   }[;edir]/[schObj;files];
  envObj:.plant.dset[envObj;`schema;schObj];
  .plant.dset[j;env;envObj]
  }[;sdir]/[jobj;envs]
 }

.plant.parseExtRef:{[root;ext]
 s:$[10h=type ext;ext;string ext];
 parts:":" vs s;
 if[2<=count parts;:`root`plant!(.plant.resolveRoot `$parts 0;`$":" sv 1_parts)];
 `root`plant!(root;`$s)
 }

.plant.load0:{[root;plant;seen]
 key0:`$string[root],"/",string[plant];
 if[key0 in seen;
  .bt.stdOut0[`error;`plant] .bt.print["circular extends detected: %0 -> %1"] (" -> " sv string seen;key0);
  '`.plant.cycle
  ];
 jfile:`$.bt.print[":%0/plant/%1.json"] (root;plant);
 if[not jfile~key jfile;
  .bt.stdOut0[`error;`plant] .bt.print["missing plant json file: %0"] enlist jfile;
  '`.plant.missing
  ];
 jobj:@[{.j.k "c"$read1 x};jfile;{[e]
  .bt.stdOut0[`error;`plant] .bt.print["invalid json in %0: %1"] (jfile;e);
  '`.plant.json
  }];
 if[`extends in key jobj;
  ext:jobj`extends;
  jobj:`extends _ jobj;
  exts:$[10h=type ext;enlist `$ext;-11h=type ext;enlist ext;11h=type ext;ext;0h=type ext;`$ext;0#`];
  exts:exts where not null exts;
  base:()!();
  if[0<count exts;
   parents:{[root;seen;e] ref:.plant.parseExtRef[root;e]; .plant.load0[ref`root;ref`plant;seen]}[root;seen,key0;] each exts;
   base:.util.deepMerge/[()!();parents];
   ];
  jobj:.util.deepMerge[base;jobj];
  ];
 .plant.mergeExtSchemas[jobj;root;plant]
 }

.plant.load:{[arg]
 root:$[`root in key arg;.plant.resolveRoot arg`root;`repo in key arg;.plant.resolveRoot arg`repo;.plant.resolveRoot `btick2];
 plant:$[`plant in key arg;arg`plant;`];
 if[(null plant) and `jfile in key arg;
  jf:1_string arg`jfile;
  plant:`$ -5_last "/" vs jf;
  root:`$ "/" sv -2_"/" vs jf;
  ];
 .plant.load0[root;plant;0#`]
 }

d).plant.load
 Load a plant JSON definition with recursive "extends" template inheritance and optional plant/<plant>/schemas/<env>/*.json merging
 q) .plant.load `repo`plant!(`btick2;`tick)

.plant.jsonK:{[d]
 if[(not 99h=type d) or 0=count d;:()!()];
 `pRoot _ .json.k .plant.dmerge[(enlist `pRoot)!enlist 0;d]
 }

.plant.expandProcs:{[procs;g]
 if[(not 99h=type procs) or 0=count procs;:()!()];
 .plant.dmerge/[()!();{[g;pk;pv]
  n:$[(99h=type pv) and `instance in key pv;"j"$pv`instance;1j];
  pv0:$[99h=type pv;`instance _ pv;pv];
  gBase:`root`dataDir`env`proc`plant!("%root%";"%dataDir%";"%env%";"%proc%";"%plant%");
  if[n<=1;
   g0:gBase,g,enlist[`id]!enlist 0j;
   :(enlist pk)!enlist .plant.jsonK .j.k .bt.print[.j.j pv0] g0
   ];
  ids:til n;
  pks:`$string[pk],/:string ids;
  pvs:{[g;pv0;idx] .plant.jsonK .j.k .bt.print[.j.j pv0] g,enlist[`id]!enlist idx}[gBase,g;pv0;] each ids;
  pks!pvs
  }[g]'[key procs;value procs]]
 }

.plant.parseEnvs:{[jobj]
 if[(not 99h=type jobj) or 0=count jobj;:`global`env0!(()!();()!())];
 global:$[`global in key jobj;.plant.jsonK jobj`global;()!()];
 envs:`global`extends _ jobj;
 if[0=count envs;:`global`env0!(global;()!())];
 gBase:`root`dataDir`env`proc`plant!("%root%";"%dataDir%";"%env%";"%proc%";"%plant%");
 env0:.plant.dmerge/[()!();{[global;gBase;k;v]
  g:$[k in key global;global k;()!()];
  rest:`process _ v;
  out:$[0=count rest;()!();.plant.jsonK .j.k $[0=count g;.j.j rest;.bt.print[.j.j rest] gBase,g]];
  if[`process in key v;
   out:.plant.dset[out;`process;.plant.expandProcs[v`process;g]];
   ];
  (enlist k)!enlist out
  }[global;gBase]'[key envs;value envs]];
 `global`env0!(global;env0)
 }

.plant.dataDir:{[jobj]
 pe:.plant.parseEnvs jobj;
 env0:pe`env0;
 if[0=count env0;:(`$())!`];
 allEnv:.util.ctable {(enlist[`dataDir]!enlist`),x}@'env0;
 exec sym[;0]!v from allEnv where {`dataDir=last x}@'sym
 }

d).plant.dataDir
 Extract per-environment dataDir overrides from a parsed plant JSON object
 q) .plant.dataDir jobj

.plant.process:{[arg0]
 pe:.plant.parseEnvs jobj:arg0`jobj;
 global:pe`global; env0:pe`env0;
 empty:flip`uid`json`repo`plant`env`proc`lib`luid`arg`port`host`partition`clock`dataDir`pm2File`fileDir!(`$();`$();`$();`$();`$();`$();();`$();();0#0j;`$();`$();`$();`$();`$();`$());
 if[0=count env0;:empty];
 dd:.plant.dataDir jobj;
 dataDir:{[arg;x] key[x]!key[x]{[arg;x;y] d:arg,.bt.md[`env]x; `$.bt.print[$[null y;"%root%/data/%plant%/%env%";string y]] d}[arg]'value x}[arg0] dd;
 allEnv:.util.ctable env0;
 jname:$[`getConfig in key `.import;(.import.getConfig .import.json)`name;.import.json];
 process:select json:jname,repo:arg0`repo,plant:arg0`plant,env:sym[;0],proc:sym[;2],lib:`${"," vs x}@'v from allEnv where (2<count each sym), sym[;1]=`process, {`lib=last x}@'sym;
 if[0=count process;:empty];
 process:`uid xcols update uid:.Q.dd'[json;flip(repo;plant;env;proc)],luid:.Q.dd'[env;proc] from process;
 process:update arg:{[arg;env;proc] .[.;(arg;env,`process,proc,`arg);()!()]}[env0]'[env;proc] from process;
 process:update port:{@[{x[`setPort]`port};x;0nj]}@'arg from process;
 process:update host:{[global;arg;env;proc]
  g:$[env in key global;global env;()!()];
  p:.[.;(arg;env,`process,proc);()!()];
  m:.util.deepMerge[g;p];
  $[`host in key m;$[11h=type m`host;first m`host;m`host];`localhost]
  }[global;env0]'[env;proc] from process;
 process:update partition:{[global;env]
  g:$[env in key global;global env;()!()];
  p:$[`partition in key g;g`partition;`date];
  if[10h=type p;p:`$p];
  if[11h=type p;p:first p];
  $[(-11h=type p) and not null p;p;`date]
  }[global]@'env from process;
 process:update clock:{[global;env]
  g:$[env in key global;global env;()!()];
  c:$[`clock in key g;g`clock;`local];
  if[10h=type c;c:`$c];
  if[11h=type c;c:first c];
  $[(-11h=type c) and not null c;c;`local]
  }[global]@'env from process;
 process:update dataDir:dataDir env from process;
 process:update pm2File:`$.bt.print[":%dataDir%/pm2/%uid%"]@'process from process;
 process:update fileDir:`${[arg;p] .bt.print[":%root%/plant/%plant%/%env%/%proc%"] arg,p}[arg0;]@'process from process;
 process
 }

d).plant.process
 Build the process topology table from a plant arg dictionary (`repo`plant`root`jobj)
 q) .plant.process arg

.plant.schema:{[arg0]
 pe:.plant.parseEnvs arg0`jobj;
 global:pe`global; env0:pe`env0;
 empty:flip`env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`replay`upd`storage`defaults!(`$();`$();();();();();();();();();();();());
 if[0=count env0;:empty];
 allEnv:.util.ctablen[4] env0;
 schemas:update sym:{x[0],2_x}@'sym from select from allEnv where (2<count each sym), sym[;1]=`schema;
 if[0=count schemas;:empty];
 envPart:{[global;e] g:$[e in key global;global e;()!()]; p:$[`partition in key g;g`partition;`date]; if[10h=type p;p:`$p]; if[11h=type p;p:first p]; $[(-11h=type p) and not null p;p;`date] }[global];
 schemas:update v:{[ep;s] `type`mode`partitionCol`partAttrCol`sortCol!(`partition;`auto;ep s 0;`sym;`time)}[envPart]@'sym from schemas where sym[;2]=`storage,v~'`partition;
 schemas:update v:{[ep;s] `type`mode`partitionCol`partAttrCol`sortCol!(`splay;`auto;ep s 0;`sym;`time)}[envPart]@'sym from schemas where sym[;2]=`storage,v~'`splay;
 schemas:update v:count[i]#enlist[`type`mode`partAttrCol`sortCol!`flat`auto`sym`time] from schemas where sym[;2]=`storage,v~'`flat;
 columns:select sym,cnt:{count "," vs x}@'v,col:{`$"," vs x}@'v from schemas where sym[;2]=`column;
 if[0=count columns;:empty];
 default:select sym:.[sym;(::;2);:;`rattr],v:"*"^(`sym`time!"gs")col from columns;
 default:default,select sym:.[sym;(::;2);:;`hattr],v:"*"^(`sym`time!"ps")col from columns;
 default:default,select sym:.[sym;(::;2);:;`tick],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`rdb],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`hdb],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`replay],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`upd],v:count[i]#(::) from columns;
 default:default,select sym:.[sym;(::;2);:;`storage],v:{[ep;s] `type`mode`partitionCol`partAttrCol`sortCol!(`partition;`auto;ep s 0;`sym;`time)}[envPart]@'sym from columns;
 default:default,select sym:.[sym;(::;2);:;`defaults],v:count[i]#enlist (()!()) from columns;
 schemas:.tidyq.dcast[;"env,tname";"%col% ~~ cval"] select env:sym[;0],tname:sym[;1],col:sym[;2],cval:v from 0!select by sym from default,schemas;
 fnc:{[mode;env;x] @[x;;:;.Q.dd[env]mode] where `default=x:(),x};
 schemas:update tick:fnc'[`tick;env;tick],rdb:fnc'[`rdb;env;rdb],hdb:fnc'[`hdb;env;hdb],replay:fnc'[`replay;env;replay] from schemas;
 schemas:update column:`${"," vs x}@'column from schemas;
 schemas:update defaults:{[cs;d] if[(not 99h=type d) or 0=count d;:()!()]; ks:key[d] inter cs; if[0=count ks;:()!()]; ks!d ks}'[column;defaults] from schemas
 }

d).plant.schema
 Build the table schema & routing metadata table from a plant arg dictionary (`jobj)
 q) .plant.schema arg

.plant.validate:{[arg0]
 a:arg0;
 if[not `jobj in key a;a:.plant.dset[a;`jobj;.plant.load a]];
 if[not `root in key a;a:.plant.dset[a;`root;.plant.resolveRoot $[`repo in key a;a`repo;`btick2]]];
 if[not `repo in key a;a:.plant.dset[a;`repo;`btick2]];
 process:.plant.process a;
 schema:0!.plant.schema a;
 errs:(); warns:();
 if[0=count process;errs,:enlist "plant defines zero processes"];
 / port range and collision checks
 pRows:select from process where not null port;
 badPorts:select from pRows where (port<0) or port>65535;
 if[0<count badPorts;
  errs,:{.bt.print["invalid port %port% on %luid%"] x}@'badPorts;
  ];
 dupPorts:select cnt:count i,luids:luid by host,port from pRows;
 dupPorts:0!select from dupPorts where cnt>1;
 if[0<count dupPorts;
  errs,:{.bt.print["duplicate port %port% on host %host%: %luids%"] @[x;`luids;:;"," sv string x`luids]}@'dupPorts;
  ];
 / library existence check across all .import.roots
 allLibs:distinct raze process`lib;
 missingLibs:allLibs where not {@[{$[10h=type p:.import.cpath x;not ()~key hsym `$p;0b]};x;0b]}@'allLibs;
 if[0<count missingLibs;
  errs,:{.bt.print["unknown library '%0'"] enlist x}@'missingLibs;
  ];
 / partition domain and clock checks
 badPart:select from process where not partition in `date`month`year`int;
 if[0<count badPart;
  errs,:{.bt.print["invalid partition '%partition%' on %luid% (expected: date, month, year, int)"] x}@'badPart;
  ];
 badClock:select from process where not clock in `local`utc;
 if[0<count badClock;
  errs,:{.bt.print["invalid clock '%clock%' on %luid% (expected: local, utc)"] x}@'badClock;
  ];
 / schema column vs tipe length check & defaults check
 if[0<count schema;
  badSch:select from schema where (count each column) <> count each tipe;
  if[0<count badSch;
   errs,:{.bt.print["schema %env%.%tname%: column count (%cc%) <> tipe length (%tc%)"] x,`cc`tc!(count x`column;count x`tipe)}@'badSch;
   ];
  if[`defaults in cols schema;
   badDef:select from schema where {not 99h=type x} each defaults;
   if[0<count badDef;
    errs,:{.bt.print["schema %env%.%tname%: defaults must be a JSON object/dictionary"] x}@'badDef;
    ];
   ];
  ];
 / warnings: setPort without explicit port
 nullPortSet:select from process where null port, `setPort in/:lib;
 if[0<count nullPortSet;
  warns,:{.bt.print["process %luid% uses setPort without explicit port (will bind random port)"] x}@'nullPortSet;
  ];
 `ok`errors`warnings`process`schema!(0=count errs;errs;warns;process;schema)
 }

d).plant.validate
 Validate a plant config for empty topology, port collisions/range, unknown libraries, and schema mismatches
 q) .plant.validate `repo`plant!(`btick2;`tick)

.plant.create:{[root;plant;opts]
 r:.plant.resolveRoot root;
 o:(`extends`envs`host`cFile`overwrite!(`base;enlist[`admin]!enlist 35000;"localhost";0b;0b)),$[99h=type opts;opts;()!()];
 jfile:`$.bt.print[":%0/plant/%1.json"] (r;plant);
 if[(jfile~key jfile) and not o`overwrite;
  .bt.stdOut0[`error;`plant] .bt.print["plant already exists: %0 (set overwrite:1b to replace)"] enlist jfile;
  '`.plant.exists
  ];
 g:key[o`envs]!{[h;bp] `basePort`host.s!(bp;h)}[o`host;] each value o`envs;
 jobj:()!();
 if[not null o`extends;jobj:.plant.dset[jobj;`extends;string o`extends]];
 jobj:.plant.dset[jobj;`global;g];
 if[null o`extends;
  envMap:key[o`envs]!{[e]
   `process`schema!(
    `bus`tick!(
     `lib`arg!("randomSeed,setPort,bus.server,heartbeat.client,berror.client";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1");
     `lib`arg!("randomSeed,setPort,bus.client,tick.stream,tick.hft,tick.legacy,heartbeat.server,berror.server";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 2")
     );
    enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,price,size";"psfj";"partition")
    )
   } each key o`envs;
  jobj:.plant.dmerge[jobj;envMap];
  ];
 jfile 1: "x"$.j.j jobj;
 if[o`cFile;
  loaded:.plant.load `root`plant!(r;plant);
  .plant.cFile `repo`plant`root`jobj!(`btick2;plant;r;loaded);
  ];
 jfile
 }

d).plant.create
 Scaffold a new plant JSON file under <root>/plant/<plant>.json (extending base by default, or standalone when extends:`)
 q) .plant.create[`btick2;`myplant;`envs`extends!(enlist[`dev]!enlist 36000;`base)]

.plant.cFile:{[arg0]
 process:.plant.process arg0;
 files:`$.bt.print["%fileDir%/%proc%.q"]@'process;
 {if[()~key x;x 0: enlist ""]; x}@'files
 }

d).plant.cFile
 Create empty per-process override .q files under each process fileDir (without overwriting existing files)
 q) .plant.cFile arg


.plant.getProcs:{[arg]
 arg:arg,.bt.md[`root] `$.import.repository.con arg`repo;
 arg:arg,.bt.md[`jobj] .plant.load arg;
 procs:.plant.process arg;
 select uid:luid, host, port,user:`,passwd:count[i]#enlist"" from procs
 }

d).plant.getProcs
 Load a plant by `repo`plant and return a connection-ready process table (uid, host, port, user, passwd) suitable for .hopen.add or .remote.add
 q) .plant.getProcs `repo`plant!(`btick2;`dev)


