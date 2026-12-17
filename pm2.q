/ Usage:
/  q pm2.q [-json <cfg>] [-repo <repo>] [-plant <plant>] [-env <env>] [info|start|stop|restart|sbl] [proc|all]

.self.mode:`proc;
\l qlib.q

.import.require`pm2`plant`remote;

.pm2.parseArg:
 .util.arg
 .util.optArg0[`json;`;`]
 .util.optArg0[`repo;`;`]
 .util.optArg0[`plant;`;`]
 .util.optArg0[`env;`;`]
 .util.posArg0[`cmd;`;`info]
 .util.posArg0[`proc;`;`all]
 @;

.pm2.fail:{[msg] -2 "ERROR (pm2.q): ",msg; exit 1};

.self.arg:.pm2.parseArg .z.x;
if[not null .self.arg`json;.import.json:.self.arg`json;.import.init[];];

.bt.action[`.import.init] ()!();

parser:$[`parseArg1 in key `.pm2;.pm2.parseArg1;.pm2.parseArg];
.self.arg:((1#`)!1#{}),parser .z.x;

if[(null .self.arg`repo) or not .self.arg[`repo] in key .import.repository.con;
 .pm2.fail .bt.print["missing or unknown repo '%0' (known: %1)"] (.self.arg`repo;", " sv string key .import.repository.con);
 ];

if[null .self.arg`plant;
 .pm2.fail "missing required -plant argument";
 ];

.self.arg[`root]:`$.import.repository.con .self.arg`repo;
.self.arg[`jfile]:`$.bt.print[":%root%/plant/%plant%.json"] .self.arg;

if[not .self.arg[`jfile] ~ key .self.arg`jfile;
 .pm2.fail .bt.print["missing plant json file: %jfile%"] .self.arg;
 ];

.self.arg[`jobj]:@[{.j.k "c"$read1 x};.self.arg`jfile;{[e] .pm2.fail .bt.print["invalid json in %0: %1"] (.self.arg`jfile;e)}];

.bt.action[`.pm2.action] .self.arg;
