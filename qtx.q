/ 
 Usage:
  q qtx.q [-config default] [-repo all] [-root all] [-lib all] [-file all] [-tag all]
          [-isolate 0] [-workers 0] [-timeout 60] [-updateData 0] [-coverage 0] [-exit 1] [-port 0N]
          [info|debug|test|watch|coverage] [auid|all]
\

system "c 1000 1000"

.self.mode:`proc;
\l qlib.q

.qtx.parseArg:
 .util.arg
 .util.optArg0[`config;`;`default]
 .util.optArg0[`repo;`;`all]
 .util.optArg0[`root;`;`all]
 .util.optArg0[`lib;`;`all]
 .util.optArg0[`file;`;`all]
 .util.optArg0[`tag;`;`all]
 .util.posArg0[`cmd;`;`]
 .util.posArg0[`auid;`;`all]
 .util.optArg0[`exit;"B";1b]
 .util.optArg0[`port;"J";0nj]
 .util.optArg0[`isolate;"B";0b]
 .util.optArg0[`workers;"J";0j]
 .util.optArg0[`timeout;"J";60j]
 .util.optArg0[`updateData;"B";0b]
 .util.optArg0[`coverage;"B";0b]
 .util.optArg0[`allowEmpty;"B";0b]
 @;

.qtx.arg:@[;`repo`root`lib`file`tag`auid;{`$"," vs string x}] .qtx.parseArg .z.x;

.import.json:.qtx.arg`config;
.import.init[];
.import.require`qtx;

.qtx.autoRun:0b;
.qtx.updateData:.qtx.arg`updateData;
.qtx.exitCode:0i;

.qtx.selectFiles:{[arg0]
 s:.qtx.summary[];
 if[0=count s;:s];
 select from s where
  ((`all in arg0`repo) or repo in arg0`repo),
  ((`all in arg0`root) or root in arg0`root),
  ((`all in arg0`lib)  or lib  in arg0`lib),
  ((`all in arg0`file) or file in arg0`file)
 }

.qtx.selectCon:{[arg0]
 if[0=count .qtx.con;:0#.qtx.con];
 select from .qtx.con where
  ((`all in arg0`repo) or repo in arg0`repo),
  ((`all in arg0`root) or root in arg0`root),
  ((`all in arg0`lib)  or lib  in arg0`lib),
  ((`all in arg0`file) or file in arg0`file),
  ((`all in arg0`tag)  or tag  in arg0`tag),
  ((`all in arg0`auid) or (auid in arg0`auid) or uid in arg0`auid)
 }

.qtx.printLoadErrors:{
 if[0=count .qtx.loadErrors;:()];
 -1 "\n=== LOAD ERRORS ===";
 -1 .Q.s2 select repo,root,lib,file,error,fullPath from .qtx.loadErrors;
 .qtx.exitCode:1i;
 }

.qtx.printReport:{[r;con]
 if[0<count r;
  -1 .Q.s2 0!.qtx.rsummary0 r lj 1!0!con;
  ];
 .qtx.printLoadErrors[];
 fl:.qtx.failures0[r;con];
 if[0<count fl;
  -1 "\n=== FAILURES ===";
  -1 .Q.s2 fl;
  .qtx.exitCode:1i;
  ];
 if[(0=count r) and 0=count .qtx.loadErrors;
  -1 "No tests matched the given filter.";
  if[not .qtx.arg`allowEmpty;.qtx.exitCode:1i];
  ];
 }

.qtx.runIsolated:{[arg0]
 files:.qtx.selectFiles arg0;
 if[0=count files;
  -1 "No test files matched the given filter.";
  if[not arg0`allowEmpty;.qtx.exitCode:1i];
  :()
  ];
 tmpPath:.bt.print["%tmp%/qtx_iso_%pid%_%ts%"] `tmp`pid`ts!(ssr[.self.userTmp;"\\";"/"];.z.i;"j"$.z.P);
 (`$.bt.print[":%0/.keep"] enlist tmpPath) 1: 0x;
 allowChild:$[(arg0`allowEmpty) or (1<count files) and not `all in arg0`auid;"1";"0"];
 ctx:`cfg`tmpPath`tag`auid`cmd`upd`cov`ae!(
  string arg0`config;
  tmpPath;
  "," sv string arg0`tag;
  "," sv string arg0`auid;
  string arg0`cmd;
  $[arg0`updateData;"1";"0"];
  $[arg0`coverage;"1";"0"];
  allowChild
  );
 results:{[ctx;row]
  rctx:ctx,`repo`root`lib`file!(string row`repo;string row`root;string row`lib;string row`file);
  logPath:.bt.print["%tmpPath%/%repo%_%root%_%lib%_%file%.log"] rctx;
  osLog:$["w"~.self.os;ssr[logPath;"/";"\\"];logPath];
  inner:.bt.print["q qtx.q -config %cfg% -repo %repo% -root %root% -lib %lib% -file %file% -tag %tag% -updateData %upd% -coverage %cov% -allowEmpty %ae% -isolate 0 -exit 1 %cmd% %auid% > \"%log%\" 2>&1"]
   rctx,.bt.md[`log] osLog;
  qCmd:.bt.print[$["w"~.self.os;"cmd /c \"%0\"";"sh -c '%0'"]] enlist inner;
  -1 .bt.print["\n--- [isolated] %repo%/%root%/%lib%/%file% ---"] row;
  ok:@[{system x;1b};qCmd;{0b}];
  lf:hsym `$logPath;
  if[lf ~ key lf;
   -1@'read0 lf;
   @[hdel;lf;{()}];
   ];
  `repo`root`lib`file`pass!(row`repo;row`root;row`lib;row`file;ok)
  }[ctx]@'files;
 @[.os.hdel;tmpPath;{()}];
 -1 "\n=== ISOLATED SUMMARY ===";
 -1 .Q.s2 results;
 if[not all results`pass;.qtx.exitCode:1i];
 results
 }

.qtx.exit:{[arg]
 if[(0<arg`workers) and arg[`cmd] in `test`coverage;
  if[@[value;`.qtx.pool.active;0b];:()];
  ];
 if[arg[`cmd] in `debug`watch;
  @[system;;{-1 .bt.print["Not able to set port due to error: %0"] enlist x }] .bt.print["p %0"] 8012^arg`port;
  :();
  ];
 if[arg`exit;exit .qtx.exitCode];
 if[not null arg`port;system .bt.print["p %port%"]arg];
 }

.qtx.cmd0:()!()

.qtx.cmd0[`]:{[arg]
 -1 "No command provided. Usage:";
 -1 "q qtx.q -config default -repo all -root all -lib all -file all -tag all -isolate 0 -workers 0 -timeout 60 -updateData 0 -coverage 0 [info|debug|test|watch|coverage] [auid|all] -exit 1";
 }

.qtx.cmd0[`info]:{[arg0]
 .qtx.module0 .qtx.selectFiles arg0;
 con:.qtx.selectCon arg0;
 if[0<count con;
  -1 .Q.s2 select auid,repo,root,lib,file,tag,info:testCase_test_desc0 from con;
  ];
 .qtx.printLoadErrors[];
 }

.qtx.cmd0[`test]:{[arg0]
 if[0<arg0`workers;
  .import.require`qtx.pool;
  :.qtx.pool.run arg0
  ];
 if[arg0`isolate;:.qtx.runIsolated arg0];
 .qtx.module0 .qtx.selectFiles arg0;
 con:.qtx.selectCon arg0;
 if[arg0`coverage;
  .import.require`qtx.coverage;
  libs:distinct exec lib from con;
  rc:.qtx.cov.run[libs;con];
  .qtx.printReport[rc`res;con];
  if[0<count rc`coverage;
   -1 "\n=== COVERAGE ===";
   -1 .Q.s2 rc`coverage;
   ];
  :();
  ];
 r:.qtx.execute con;
 .qtx.printReport[r;con];
 }

.qtx.cmd0[`coverage]:{[arg0]
 .qtx.cmd0[`test] @[arg0;`coverage;:;1b]
 }

.qtx.cmd0[`debug]:{[arg0]
 .qtx.module0 .qtx.selectFiles arg0;
 con:.qtx.selectCon arg0;
 r:.qtx.execute con;
 t:first select from r where (`all in arg0`auid) or auid in arg0`auid;
 if[0=count t;
  -1 "No matching test result found for debug.";
  .qtx.printLoadErrors[];
  :();
  ];
 .qtx.putArg t`auid;
 -1 .Q.s2 t`body;
 }

.qtx.cmd0[`watch]:{[arg0]
 .import.require`qtx.watchTest`conem;
 allFiles:.qtx.selectFiles arg0;
 .watchTest.start exec .Q.dd'[repo;lib] from allFiles;
 }

.qtx.cmd:{[arg]
 if[not arg[`cmd] in key .qtx.cmd0;
  -1 .bt.print["Unknown command: %0"] enlist string arg`cmd;
  .qtx.cmd0[`] arg;
  .qtx.exitCode:1i;
  :();
  ];
 .qtx.cmd0[arg`cmd] arg
 }

.qtx.cmd .qtx.arg;
.qtx.exit .qtx.arg;
