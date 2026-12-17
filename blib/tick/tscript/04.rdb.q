args:.Q.def[`name`port!("tick/tscript/04.rdb.q";9086);].Q.opt .z.x

/ remove this line when using in production
/ tscript/04.rdb.q:localhost:9086::
{ if[not x=0; @[x;"exit 0";()]]; ;@[value;"\\p 9086";()];;@[value;"\\p 9086";()] } @[hopen;`:localhost:9086;0];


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

select from tickFiles

(::).self.arg:(.pm2.config`default),``env`cmd`proc!({};`;`info;`all)
(::).self.arg:update jfile:`$.bt.print[":%",string[ .self.arg`repo],"%/plant/%plant%.json"] (.self.arg,.import.repository.con) from .self.arg
(::).self.arg[`jobj]: .j.k "c"$read1 .self.arg`jfile
(::).self.arg[`root]:`$.import.repository.con .self.arg`repo
(::).self.dataDir:.plant.dataDir .self.arg `jobj

(::).self.process:.plant.process .self.arg
(::).self.schema:.plant.schema .self.arg
(::).self.proc:first select from .self.process where env=`admin,proc=`rdb
(::).self.files:select file:.bt.print["l %fileDir%/%file%"]@'.self.files from .self.files:([]file:key .self.proc`fileDir;fileDir:`$1_string .self.proc`fileDir)

.import.require `tick`tick.sub;
allData:.bt.aData0 `process`schema`proc`arg`files!(.self.process;.self.schema;.self.proc;.self.arg;.self.files);
(::)r:.bt.execute[.bt.sel[`.tick.init.schemas;`behaviour]`fnc] allData

update hdl:6i from `.tick.con

.tick.getLogFiles:{([]file:get .Q.dd[tickDir;`.tick.logFiles];hdl:6i;replayed:0b)}

(::)r:.bt.execute[.bt.sel[`.tick.init.logFiles;`behaviour]`fnc] allData
(::)r1:.bt.execute[.bt.sel[`.tick.replay.logFiles;`behaviour]`fnc] allData:r,allData




