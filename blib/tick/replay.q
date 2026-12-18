
d)lib %btick2%/blib/tick/replay.q
 Tickerplant log replay and EOD staging-to-HDB persistence plugin.
 q) .import.require `tick.replay

.import.require`tick`dbmaint;

if[()~key `.tick.zd;.tick.zd:17 1 0];

upd0:{[i;tname;data]
 if[not tname in key .tick.t;:()];
 tname:.tick.t tname;
 data:.tick.addCols[tname;data];
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 tname insert `int xcols update int:"i"$i from data;
 }

ipd:{[tname;data]}

.bt.add[`.action.init;`.tick.init.schemas]{[proc0;schema;process]
 s0:select from schema where (.Q.dd . proc0`env`proc) in/:replay;
 s1:select env,tname,tick from s0;
 s2:update tick:{[env0;x] first (x where .Q.dd[env0;`tick] = x),x}[proc0`env]@'tick from s1;
 .tick.cdbPath:`$.bt.print[":%dataDir%/%env%/%proc%/cdb"] proc0;
 .tick.con:select uid,luid,env,proc,host:host,user:proc0`uid,port,passwd:count[i]#enlist"",hdl:0ni,mode:`init from process where luid in distinct raze exec tick from s2;
 .tick.schemas:select from s0;
 .tick.process:process;
 .tick.c:exec tname!column from .tick.schemas;
 .tick.t:exec tname!tname from .tick.schemas;
 .tick.tipe:2!ungroup select tname,column,tipe from .tick.schemas;
 .tick.hattr:2!ungroup select tname,column,hattr from .tick.schemas;
 .tick.u:(enlist[`]!enlist {[x] x}),exec tname!upd from .tick.schemas;
 .tick.a:exec tname!rattr from .tick.schemas;
 .bt.execute[{[tname;column;tipe] tname set flip `int xcols update int:`int$() from column!tipe$\:()}]@'.tick.schemas;
 .tick.files:flip`date`file`num`replay!"dsjb"$\:();
 .tick.eod:flip`date`staging`tname`column`tipe`hattr`hdb`saved!"dsssccsb"$\:();
 .tick.symFile:`$.bt.print["%env%sym"] proc0;
 .tick.osymFile:`$.bt.print["o%env%sym"] proc0;
 .tick
 }

.bt.add[`.tick.init.schemas;`.tick.init.cdb]{[allData]
 symFilePath:`$.bt.print["%cdbPath%/root/%symFile%"] allData;
 parFilePath:`$.bt.print["%cdbPath%/root/par.txt"] allData;
 if[()~key symFilePath;symFilePath set `$()];
 if[()~key parFilePath;parFilePath 0: 0#enlist""];
 }

.bt.add[`.bus.client.con.success;`.tick.waitForTick]{ `topic`payload!(`.tick.askForLogs;.tick.con) }
.bt.addOnlyBehaviour[`.tick.waitForTick]`.bus.sendTweet;

.bt.addIff[`.tick.logFiles]{[payload] if[not `con in key `.tick;:0b]; payload:raze payload; payload[`uid] in .tick.con`uid }
.bt.add[`;`.tick.logFiles]{[payload]
 payload:raze payload;
 f:(),payload`logFiles;
 if[0=count f;:()];
 t:([]date:count[f]#payload`d;file:f);
 t:update num:{"J"$last "." vs x}@'string file,replay:0b from t;
 .tick.files:`date`num xasc 0!(2!t) uj 2!.tick.files;
 }

.bt.addDelay[`.tick.replay.loop]{`tipe`time!(`in;00:00:01)}
.bt.addIff[`.tick.replay.loop]{ if[not `files in key `.tick;:0b]; 0<count select from .tick.files where not replay }
.bt.add[`.tick.logFiles`.tick.replay.loop;`.tick.replay.loop]{
 a:first select from .tick.files where not replay;
 symFileSt:.Q.dd[.tick.cdbPath](`staging;a`date;.tick.symFile);
 symFileOr:.Q.dd[.tick.cdbPath]`root,.tick.symFile;
 if[()~key symFileSt;symFileSt set get symFileOr];
 cnt:min (cntSt:count symSt:get symFileSt; cntOr:count symOr:get symFileOr);
 if[not (cnt#symOr)~cnt#symSt;'`.replay.sym_out_of_sync];
 if[cntOr>cntSt;symFileSt set get symFileOr];
 update replay:1b from `.tick.files where file = a`file, date = a`date;
 a
 }

.bt.add[`.tick.replay.loop;`.tick.replay.logFile]{[allData]
 `upd set upd0 allData`num;
 -11!allData`file;
 {[allData;t]
  arg:`dir`tblName`symFile`gz!(.Q.dd[.tick.cdbPath;`staging,allData`date];t`tname;.tick.symFile;.tick.zd);
  storage:`partAttrCol`sortCol _ t`storage;
  if[`partitionCol in key storage;
   t0:(exec column!tipe from t) storage`partitionCol;
   storage:update partitionColDefault:t0$allData`date from `partAttrCol`sortCol _ storage;
   ];
  arg[`storage]:storage;
  .dbmaint.save[arg] get t`tname;
  ![t`tname;();0b;0#`];
  }[allData]@'.tick.schemas;
 }

.bt.addIff[`.tick.eod]{[payload] if[not `con in key `.tick;:0b]; payload:raze payload; any .tick.con[`uid] = payload`uid }

.bt.add[`;`.tick.eod]{[payload]
 payload:raze payload;
 .tick.eod:0#.tick.eod;
 t:update date:payload`d from ([]file:payload`logFiles);
 t:update num:{"J"$last "." vs x}@'string file,replay:0b from t;
 t:`date`num xasc 0!(2!t) uj 2!select from .tick.files where file in t`file;
 delete from `.tick.files where file in t`file;
 .bt.action[`.tick.replay.logFile]@'select from t where not replay;
 s:([]date:payload`d;staging:enlist .Q.dd[.tick.cdbPath;`staging,payload`d]);
 s:ungroup update tname:key@'staging from s;
 s:update staging:staging .Q.dd'tname from s;
 s:ungroup update column:key@'staging from s;
 s:select from s where not column like "*#";
 s:update staging:staging .Q.dd'column from s;
 s:s lj .tick.tipe;
 s:s lj .tick.hattr;
 s:update hdb:{`$.bt.print[":%dataDir%/%env%/cdb/%date%/%tname%/%column%"] x,.self.proc}@'s from s;
 symFile:`$.bt.print[":%dataDir%/%env%/cdb/%symFile%"] .tick,.self.proc;
 (.tick`symFile`osymFile) set\: $[symFile~key symFile;get symFile;`$()];
 {x set .tick.symFile?get x}@'exec staging from s where tipe="s";
 {x set {.tick.symFile?x}@'get x}@'exec staging from s where tipe="S";
 (`$.bt.print[":%dataDir%/%env%/archive/%d%/%symFile%"] .tick,payload,.self.proc) set get .tick.symFile;
 symFile set get .tick.symFile;
 .tick.eod:update saved:0b from s;
 }

.bt.addDelay[`.tick.saveTbl]{`tipe`time!(`in;00:00:01)}
.bt.addIff[`.tick.saveTbl]{ if[not `eod in key `.tick;:0b]; 0<count select from .tick.eod where not saved }

.bt.add[`.tick.eod`.tick.saveTbl;`.tick.saveTbl]{
 t:first exec tname from .tick.eod where not saved;
 update saved:1b from `.tick.eod where tname = t;
 s:select from .tick.eod where tname=t;
 if[not 1=count a:select from s where hattr="p";'`$"missing_p_",string t];
 a:get first[a]`staging;
 b:$[1=count b:select from s where hattr="S";get first[b]`staging;a];
 iorder:exec ind from `a`b xasc update ind:i from ([]a;b);
 {[iorder;o]
  data:get[o`staging] iorder;
  if[o[`hattr] in "pg";data:(`$o`hattr)#data];
  (o[`hdb],.tick.zd) set data;
  }[iorder]@'s;
 dpath:.Q.dd[;`.d] -1_` vs s[0]`hdb;
 dpath set .tick.c t;
 }

.bt.addIff[`.tick.send.replay.eod]{ if[not `eod in key `.tick;:0b]; 0=count select from .tick.eod where not saved }
.bt.add[`.tick.saveTbl;`.tick.send.replay.eod]{
 `topic`payload!(`.replay.eod;.self.proc,.bt.md[`eod] .tick.eod)
 }

.bt.addOnlyBehaviour[`.tick.send.replay.eod]`.bus.sendTweet;
