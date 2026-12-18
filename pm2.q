/ Usage:
/  q pm2.q [-json <cfg|file>] [-repo <repo>] [-plant <plant>] [-env <env>] [-uid <uid>] [-debug 1] [list|validate|info|start|stop|restart|qcon|sbl] [proc|uid|all]
/  q pm2.q init -repo <name> [-path <dir>] [-basePort 35000] [-json <cfg>] [-register 1] [-overwrite 1]

.self.mode:`proc;
\l qlib.q

.import.require`pm2`plant`remote`repository;

.pm2.parseArg:
 .util.arg
 .util.optArg0[`json;`;`]
 .util.optArg0[`repo;`;`]
 .util.optArg0[`plant;`;`]
 .util.optArg0[`env;`;`]
 .util.optArg0[`uid;`;`]
 .util.optArg0[`path;`;`]
 .util.optArg0[`basePort;"J";35000j]
 .util.optArg0[`register;"B";0b]
 .util.optArg0[`overwrite;"B";0b]
 .util.optArg0[`debug;"B";0b]
 .util.posArg0[`cmd;`;`info]
 .util.posArg0[`proc;`;`all]
 @;

.pm2.fail:{[msg] -2 "ERROR (pm2.q): ",msg; exit 1};

.pm2.absCfg:{[j]
 if[null j;:`];
 s:.self.normPath string j;
 if[not (any s in "/\\:") or s like "*.json";:j];
 if[(0<count s) and ":"=first s;s:1_s];
 isAbs:$[(2<=count s) and ":"=s 1;1b;(0<count s) and "/"=first s;1b;0b];
 if[not isAbs;
  if[s like "./*";s:2_s];
  s:.self.getCwd[],"/",s;
  ];
 `$s
 };

.self.arg:.pm2.parseArg .z.x;

/ Handle `q pm2.q init -repo <name> [-path <dir>] [-basePort 35000] [-json <cfg>] [-register 1] [-overwrite 1]`
if[`init=.self.arg`cmd;
 if[null .self.arg`repo;
  .pm2.fail "missing required -repo <name>. Usage: q pm2.q init -repo <name> [-path <dir>] [-basePort 35000] [-register 1]";
  ];
 opts:`basePort`register`overwrite`json!(.self.arg`basePort;.self.arg`register;.self.arg`overwrite;.self.arg`json);
 res:@[.repository.initProject[.self.arg`repo;.self.arg`path;];opts;{[e] .pm2.fail .bt.print["init failed: %0"] enlist e}];
 cfgStr:1_string res`config;
 -1 .bt.print["Created btick2 repository '%repo%' at %path%:"] res;
 -1 .bt.print["  qlib:   %path%/qlib/%qlib%/"] res;
 -1 .bt.print["  blib:   %path%/blib/%blib%/"] res;
 -1 .bt.print["  plant:  %path%/plant/%repo%.json"] res;
 -1 .bt.print["  config: %0"] enlist cfgStr;
 if[res`registered;-1 .bt.print["  linked: %home%/default.json"] .self];
 -1 "";
 -1 "Next steps:";
 -1 .bt.print["  q pm2.q -json %0 validate"] enlist cfgStr;
 -1 .bt.print["  q pm2.q -json %0 info all"] enlist cfgStr;
 -1 .bt.print["  q qtx.q -config %0 -repo %1 test all"] (cfgStr;res`repo);
 if[not .self.arg`debug;exit 0];
 ];

if[not `init=.self.arg`cmd;
 if[not null .self.arg`json;
  .import.json:.pm2.absCfg .self.arg`json;
  .import.init[];
  ];

 .bt.action[`.import.init] ()!();

 parser:$[`parseArg1 in key `.pm2;.pm2.parseArg1;.pm2.parseArg];
 .self.arg:((1#`)!1#{}),parser .z.x;
 if[not null .self.arg`json;.self.arg[`json]:.pm2.absCfg .self.arg`json];

 if[null .self.arg`repo;.self.arg[`repo]:`btick2];
 if[not .self.arg[`repo] in key .import.repository.con;
  .pm2.fail .bt.print["unknown repo '%0' (known: %1)"] (.self.arg`repo;", " sv string key .import.repository.con);
  ];

 .self.arg[`root]:`$.import.repository.con .self.arg`repo;

 / Omitting -plant or passing `list lists available plants under <root>/plant/
 if[(null .self.arg`plant) or `list=.self.arg`cmd;
  plants:.plant.list .self.arg`root;
  -1 .bt.print["Plants in repo '%repo%' (%root%/plant):"] .self.arg;
  $[0=count plants;-1 "  (none)";{-1 "  ",string x} each plants];
  exPlant:$[0<count plants;last plants;`dev];
  -1 "";
  -1 "Usage:";
  -1 "  qpm [-json <cfg|file>] [-repo <repo>] [-plant <plant>] [-env <env>] [-uid <uid>] <cmd> [proc|uid|all]";
  -1 "  qpm init -repo <name> [-path <dir>] [-basePort 35000] [-register 1]";
  -1 "";
  -1 "Examples:";
  -1 .bt.print["  qpm -repo %repo% -plant %ex% validate"] .self.arg,.bt.md[`ex] exPlant;
  -1 .bt.print["  qpm -repo %repo% -plant %ex% info all"] .self.arg,.bt.md[`ex] exPlant;
  -1 .bt.print["  qpm -repo %repo% -plant %ex% start all"] .self.arg,.bt.md[`ex] exPlant;
  -1 .bt.print["  qpm -repo %repo% -plant %ex% stop all"] .self.arg,.bt.md[`ex] exPlant;
  -1 .bt.print["  qpm -repo %repo% -plant %ex% qcon bus"] .self.arg,.bt.md[`ex] exPlant;
  -1 "  qpm init -repo myproj";
  -1 "  qpm -json ./myproj/myproj.json info all";
  if[not .self.arg`debug;exit 0];
  ];

 if[(not null .self.arg`plant) and not `list=.self.arg`cmd;
  .self.arg[`jfile]:`$.bt.print[":%root%/plant/%plant%.json"] .self.arg;
  if[not .self.arg[`jfile] ~ key .self.arg`jfile;
   .pm2.fail .bt.print["missing plant json file: %jfile%"] .self.arg;
   ];
  .self.arg[`jobj]:@[.plant.load;.self.arg;{[e] .pm2.fail .bt.print["failed to load plant %0: %1"] (.self.arg`plant;e)}];

  if[`validate=.self.arg`cmd;
   v:.plant.validate .self.arg;
   -1 .bt.print["Validate %repo%/%plant%: %status% (%pcnt% process(es), %scnt% schema(s))"] .self.arg,`status`pcnt`scnt!($[v`ok;"OK";"FAILED"];count v`process;count v`schema);
   if[0<count v`warnings;{-1 "  WARN:  ",x} each v`warnings];
   if[0<count v`errors;{-2 "  ERROR: ",x} each v`errors];
   if[not .self.arg`debug;exit $[v`ok;0;1]];
   ];

  if[not `validate=.self.arg`cmd;
   validCmds:`info`start`stop`restart`qcon`sbl;
   if[not .self.arg[`cmd] in validCmds;
    .pm2.fail .bt.print["unknown command '%0' (valid: init, list, validate, %1)"] (.self.arg`cmd;", " sv string validCmds);
    ];
   if[not .self.arg`debug;
    .bt.addCatch[`]{[error] -2 "ERROR (pm2.q): ",$[10h=type error;error;string error]; exit 1};
    .bt.add[`.pm2.info`.pm2.stop`.pm2.qcon`.pm2.sbl.screen`.pm2.sbl.path;`.pm2.cli.exit]{exit 0};
    .bt.add[`.pm2.start.done;`.pm2.cli.startExit]{[process] exit $[all process`alive;0;1]};
    ];
   .bt.action[`.pm2.action] .self.arg;
   ];
  ];
 ];
