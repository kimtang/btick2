/ Usage:
/  q action.q [-json <cfg>] -repo <repo> [-root <dir>] -plant <plant> -env <env> -proc <proc> [-p <port>]

.self.mode:`proc;
\l qlib.q

.import.require`plant;

.self.parseArg:
 .util.arg
 .util.optArg0[`json;`;`]
 .util.optArg0[`repo;`;`]
 .util.optArg0[`root;`;`]
 .util.optArg0[`plant;`;`]
 .util.optArg0[`env;`;`]
 .util.optArg0[`proc;`;`]
 @;

.self.arg:((1#`)!enlist{}),.self.parseArg .z.x;

.self.fail:{[msg] -2 "ERROR (action.q): ",msg; exit 1};

missing:k where null each .self.arg k:`repo`plant`env`proc;
if[0<count missing;
 .self.fail .bt.print["missing required argument(s): %0. Usage: q action.q [-json cfg] -repo r [-root dir] -plant p -env e -proc pr"] enlist ", " sv string missing;
 ];

if[not null .self.arg`json;.import.json:.self.arg`json];
.import.init[];
.bt.action[`.import.init] ()!();

if[null .self.arg`root;
 if[not .self.arg[`repo] in key .import.repository.con;
  .self.fail .bt.print["unknown repo '%0' (known: %1)"] (.self.arg`repo;", " sv string key .import.repository.con);
  ];
 .self.arg[`root]:`$.import.repository.con .self.arg`repo;
 ];

.self.arg[`jfile]:`$.bt.print[":%root%/plant/%plant%.json"] .self.arg;

if[not .self.arg[`jfile] ~ key .self.arg`jfile;
 .self.fail .bt.print["missing plant json file: %jfile%"] .self.arg;
 ];

.self.arg[`jobj]:jobj:@[.plant.load;.self.arg;{[e] .self.fail .bt.print["failed to load plant %0: %1"] (.self.arg`plant;e)}];

.self.process:.plant.process .self.arg;
.self.schema:.plant.schema .self.arg;
matched:select from .self.process where env=.self.arg`env,proc=.self.arg`proc;
if[0=count matched;
 .self.fail .bt.print["no process found for env=%env%, proc=%proc% in %jfile%"] .self.arg;
 ];

.self.proc:first matched;
.self.proc[`pm2File] set .self.proc, `time`zi!(.z.P;.z.i);

fdir:key .self.proc`fileDir;
fdir:$[11h=type fdir;fdir where fdir like "*.q";0#`];
.self.files:$[0=count fdir;
 flip`file`fileDir!(();`$());
 select file:.bt.print["l %fileDir%/%file%"]@'.self.files from .self.files:([]file:fdir;fileDir:`$1_string .self.proc`fileDir)
 ];

if[0<count .self.proc`lib;.import.require .self.proc`lib];

.bt.addCatch[`.action.readFiles]{[error]};
.bt.add[`.action.start;`.action.readFiles]{[files] system@'files`file;};
.bt.add[`.action.readFiles;`.action.init]{[proc]proc`arg};
.bt.action[`.action.start] `process`schema`proc`arg`files!(.self.process;.self.schema;.self.proc;.self.arg;.self.files);
