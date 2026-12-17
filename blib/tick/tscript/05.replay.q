args:.Q.def[`name`port!("tick/tscript/05.replay.q";9087);].Q.opt .z.x

/ remove this line when using in production
/ tscript/05.replay.q:localhost:9087::
{ if[not x=0; @[x;"exit 0";()]]; ;@[value;"\\p 9087";()];;@[value;"\\p 9087";()] } @[hopen;`:localhost:9087;0];


getenv`btick2

.self.mode:`proc
.import.json:`tick_test1
`btick2Home setenv "./btick2Home"
\l qlib.q

.import.require`plant`pm2`qtx`remote`repository`dbmaint
.import.init[]
.bt.action[`.import.init]()!()

/ b) mkdir plant
/ b) touch plant/tick_test.json
/ .repository.createLib[`tick_test;`tick_test1]

(::)tickFiles:.dbmaint.ls tickDir:`$":data1/admin/tick"

.dbmaint.rm dataDir:`$":data1/admin/replay"

(::).self.arg:(.pm2.config`default),``env`cmd`proc!({};`;`info;`all)
(::).self.arg:update jfile:`$.bt.print[":%",string[ .self.arg`repo],"%/plant/%plant%.json"] (.self.arg,.import.repository.con) from .self.arg
(::).self.arg[`jobj]: .j.k "c"$read1 .self.arg`jfile
(::).self.arg[`root]:`$.import.repository.con .self.arg`repo
(::).self.dataDir:.plant.dataDir .self.arg `jobj

(::).self.process:.plant.process .self.arg
(::).self.schema:.plant.schema .self.arg
(::).self.proc:first select from .self.process where env=`admin,proc=`replay
(::).self.files:select file:.bt.print["l %fileDir%/%file%"]@'.self.files from .self.files:([]file:key .self.proc`fileDir;fileDir:`$1_string .self.proc`fileDir)

.import.require `tick`tick.replay;
allData:.bt.aData0 `process`schema`proc`arg`files!(.self.process;.self.schema;.self.proc;.self.arg;.self.files);
(::)allData:allData,.bt.aData0 .bt.execute[.bt.sel[`.tick.init.schemas;`behaviour]`fnc] allData

(::)allData:allData,.bt.aData0 .bt.execute[.bt.sel[`.tick.init.schemas;`behaviour]`fnc] allData
.bt.execute[.bt.sel[`.tick.init.cdb;`behaviour]`fnc] allData


(::)data:.bt.aData0 @[;`payload;enlist] get .Q.dd[tickDir ;`cLogFile.1]

.bt.execute[.bt.sel[`.tick.logFiles;`behaviour]`fnc] data

r: .bt.aData0 .bt.execute[.bt.sel[`.tick.replay.loop;`behaviour]`fnc] allData

allData:allData,r




/

(::)a:first select from .tick.files where not replay
symFileSt:.Q.dd[.tick.cdbPath](`staging;a`date;.tick.symFile);
symFileOr:.Q.dd[.tick.cdbPath]`root,.tick.symFile;
if[ () ~ key symFileSt;symFileSt set get symFileOr];
cnt:min enlist[cntSt:count symSt:get symFileSt;cntOr:count symOr:get symFileOr];
if[not (cnt#symOr)~cnt#symSt;'`.replay.sym_out_of_sync];
if[cntOr>cntSt;symFileSt set get symFileOr];
-11!a`file
update replay:1b from `.tick.files where file = a`file,date = a`date;
a

/


(::)r:.bt.execute[.bt.sel[`.tick.init.logFiles;`behaviour]`fnc] allData
(::)r1:.bt.execute[.bt.sel[`.tick.replay.logFiles;`behaviour]`fnc] allData:r,allData




