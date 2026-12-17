args:.Q.def[`name`port!("tick/tscript/03.stream.q";9085);].Q.opt .z.x

/ remove this line when using in production
/ tscript/03.stream.q:localhost:9085::
{ if[not x=0; @[x;"exit 0";()]]; ;@[value;"\\p 9085";()];;@[value;"\\p 9085";()] } @[hopen;`:localhost:9085;0];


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

.dbmaint.rm dataDir:`$":data1/admin/tick"
select by repo from .import.summary[] / ensure that all repo are present

(::).self.arg:(.pm2.config`default),``env`cmd`proc!({};`;`info;`all)
(::).self.arg:update jfile:`$.bt.print[":%",string[ .self.arg`repo],"%/plant/%plant%.json"] (.self.arg,.import.repository.con) from .self.arg
(::).self.arg[`jobj]: .j.k "c"$read1 .self.arg`jfile
(::).self.arg[`root]:`$.import.repository.con .self.arg`repo
(::).self.dataDir:.plant.dataDir .self.arg `jobj

(::).self.process:.plant.process .self.arg
(::).self.schema:.plant.schema .self.arg
(::).self.proc:first select from .self.process where env=`admin,proc=`tick
(::).self.files:select file:.bt.print["l %fileDir%/%file%"]@'.self.files from .self.files:([]file:key .self.proc`fileDir;fileDir:`$1_string .self.proc`fileDir)

.import.require `tick.stream`tick.hft;
allData:.bt.aData0 `process`schema`proc`arg`files!(.self.process;.self.schema;.self.proc;.self.arg;.self.files);
(::)fnc:(behaviour:.bt.sel[`.tick.init.schemas;`behaviour])`fnc
(::)r:.bt.execute[fnc] allData
(::)r:.bt.execute[.bt.sel[`.tick.stream.iLogFile;`behaviour]`fnc] allData

key dataDir

upd[`trade] (.z.D;.z.P;`hsi;19000f;200i)
upd[`trade] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`trade] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference] (.z.D;.z.P;`hsi;19000f;200i)
upd[`reference] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`reference] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference1] ("m"$.z.D;.z.P;`hsi;19000f;200i)
upd[`reference1] `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19001f;200i)
upd[`reference1] enlist `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19002f;200i)

key dataDir

10=count get .tick.L

(::)r:.bt.execute[.bt.sel[`.tick.stream.cLogFile;`behaviour]`fnc] allData

.Q.dd[dataDir;`cLogFile.1] set r;

key dataDir

upd[`trade] (.z.D;.z.P;`hsi;19000f;200i)
upd[`trade] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`trade] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference] (.z.D;.z.P;`hsi;19000f;200i)
upd[`reference] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`reference] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference1] ("m"$.z.D;.z.P;`hsi;19000f;200i)
upd[`reference1] `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19001f;200i)
upd[`reference1] enlist `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19002f;200i)

10=count get .tick.L

(::)r:.bt.execute[.bt.sel[`.tick.stream.cLogFile;`behaviour]`fnc] allData

.Q.dd[dataDir;`cLogFile.2] set r;

.Q.dd[dataDir;`.tick.logFiles] set .tick.logFiles;



key dataDir

1=count get .tick.L

upd[`trade] (.z.D;.z.P;`hsi;19000f;200i)
upd[`trade] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`trade] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference] (.z.D;.z.P;`hsi;19000f;200i)
upd[`reference] `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19001f;200i)
upd[`reference] enlist `date`time`sym`prx`qty!(.z.D;.z.P;`hsi;19002f;200i)
upd[`reference1] ("m"$.z.D;.z.P;`hsi;19000f;200i)
upd[`reference1] `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19001f;200i)
upd[`reference1] enlist `month`time`sym`prx`qty!("m"$.z.D;.z.P;`hsi;19002f;200i)

(::)r:.bt.execute[.bt.sel[`.tick.stream.eod;`behaviour]`fnc] allData

.Q.dd[dataDir;`eod] set r;

(::)allFiles:.dbmaint.ls dataDir
select from allFiles where mode=`file

/

.tick.logFiles

