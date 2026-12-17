
.import.require`tidyq;

d)lib %btick2%/qlib/plant/plant.q
 Plant topology parser for plant.json definitions: extracts process tables, table schemas, storage defaults, data directories, and process stub files.
 q) .import.require `plant

.plant.summary:{ `process`schema`dataDir`cFile }

d).plant.summary
 Return the list of public functions provided by plant
 q) .plant.summary[]

.plant.parseEnvs:{[jobj]
 if[(not 99h=type jobj) or 0=count jobj;:`global`env0!(()!();()!())];
 global:$[`global in key jobj;.json.k jobj`global;()!()];
 envs:`global _ jobj;
 if[0=count envs;:`global`env0!(global;()!())];
 env0:raze {[global;x]
  g:$[x[`k] in key global;global x`k;()!()];
  (1#x`k)!enlist .json.k .j.k $[0=count g;.j.j x`v;.bt.print[.j.j x`v] g]
  }[global;]@'{([]k:key x;v:value x)} envs;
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
 empty:flip`uid`json`repo`plant`env`proc`lib`luid`arg`port`host`dataDir`pm2File`fileDir!(`$();`$();`$();`$();`$();`$();();`$();();0#0j;`$();`$();`$();`$());
 if[0=count env0;:empty];
 dd:.plant.dataDir jobj;
 dataDir:{[arg;x] key[x]!key[x]{[arg;x;y] (`$.bt.print["%root%/data/%plant%/%env%"] arg,.bt.md[`env]x)^y}[arg]'value x}[arg0] dd;
 allEnv:.util.ctable env0;
 process:select json:.import.json,repo:arg0`repo,plant:arg0`plant,env:sym[;0],proc:sym[;2],lib:`${"," vs x}@'v from allEnv where (2<count each sym), sym[;1]=`process, {`lib=last x}@'sym;
 if[0=count process;:empty];
 process:`uid xcols update uid:.Q.dd'[json;flip(repo;plant;env;proc)],luid:.Q.dd'[env;proc] from process;
 process:update arg:{[arg;env;proc] .[.;(arg;env,`process,proc,`arg);()!()]}[env0]'[env;proc] from process;
 process:update port:{@[{x[`setPort]`port};x;0nj]}@'arg from process;
 process:update host:{[global;arg;env;proc]
  g:$[env in key global;global env;()!()];
  p:.[.;(arg;env,`process,proc);()!()];
  m:.util.deepMerge[g;p];
  $[`host in key m;m`host;`localhost]
  }[global;env0]'[env;proc] from process;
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
 env0:pe`env0;
 empty:flip`env`tname`column`tipe`rattr`hattr`tick`rdb`hdb`cdb`replay`upd`storage!(`$();`$();();();();();();();();();();();());
 if[0=count env0;:empty];
 allEnv:.util.ctablen[4] env0;
 schemas:update sym:{x[0],2_x}@'sym from select from allEnv where (2<count each sym), sym[;1]=`schema;
 if[0=count schemas;:empty];
 schemas:update v:count[i]#enlist[`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time] from schemas where sym[;2]=`storage,v~'`partition;
 schemas:update v:count[i]#enlist[`type`mode`partitionCol`partAttrCol`sortCol!`splay`auto`date`sym`time] from schemas where sym[;2]=`storage,v~'`splay;
 schemas:update v:count[i]#enlist[`type`mode`partAttrCol`sortCol!`flat`auto`sym`time] from schemas where sym[;2]=`storage,v~'`flat;
 columns:select sym,cnt:{count "," vs x}@'v,col:{`$"," vs x}@'v from schemas where sym[;2]=`column;
 if[0=count columns;:empty];
 default:select sym:.[sym;(::;2);:;`rattr],v:"*"^(`sym`time!"gs")col from columns;
 default:default,select sym:.[sym;(::;2);:;`hattr],v:"*"^(`sym`time!"ps")col from columns;
 default:default,select sym:.[sym;(::;2);:;`tick],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`rdb],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`hdb],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`cdb],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`replay],v:count[i]#enlist `default from columns;
 default:default,select sym:.[sym;(::;2);:;`upd],v:count[i]#(::) from columns;
 default:default,select sym:.[sym;(::;2);:;`storage],v:count[i]#enlist `type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time from columns;
 schemas:.tidyq.dcast[;"env,tname";"%col% ~~ cval"] select env:sym[;0],tname:sym[;1],col:sym[;2],cval:v from 0!select by sym from default,schemas;
 fnc:{[mode;env;x] @[x;;:;.Q.dd[env]mode] where `default=x:(),x};
 schemas:update tick:fnc'[`tick;env;tick],rdb:fnc'[`rdb;env;rdb],hdb:fnc'[`hdb;env;hdb],replay:fnc'[`replay;env;replay],cdb:fnc'[`cdb;env;cdb] from schemas;
 schemas:update column:`${"," vs x}@'column from schemas
 }

d).plant.schema
 Build the table schema & routing metadata table from a plant arg dictionary (`jobj)
 q) .plant.schema arg

.plant.cFile:{[arg0]
 process:.plant.process arg0;
 files:`$.bt.print["%fileDir%/%proc%.q"]@'process;
 {if[()~key x;x 0: enlist ""]; x}@'files
 }

d).plant.cFile
 Create empty per-process override .q files under each process fileDir (without overwriting existing files)
 q) .plant.cFile arg
