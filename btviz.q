/ Usage:
/  q btviz.q -mode blib [-lib all|tick|bf|bus|...] [-plumbing hide|compact|show] [-dir TD|LR] [-out file.md]
/  q btviz.q -mode plant [-json cfg] -repo btick2 [-root dir] -plant cdb [-env all|admin] [-proc all|cdb] [-plumbing hide|compact|show] [-dir TD|LR] [-out file.md]
/  q btviz.q -mode plugin -libs "bus.client,tick.cdb" [-plumbing hide|compact|show] [-dir TD|LR] [-out file.md]

.bt.noTimer:1b;
\l qlib.q

.import.require`btviz;

.btviz.cli.parseArg:
 .util.arg
 .util.optArg0[`mode;`;`blib]
 .util.optArg0[`json;`;`]
 .util.optArg0[`repo;`;`btick2]
 .util.optArg0[`root;`;`]
 .util.optArg0[`plant;`;`]
 .util.optArg0[`env;`;`all]
 .util.optArg0[`proc;`;`all]
 .util.optArg0[`lib;`;`all]
 .util.optArg0[`libs;`;`]
 .util.optArg0[`plumbing;`;`hide]
 .util.optArg0[`dir;`;`TD]
 .util.optArg0[`out;`;`]
 .util.optArg0[`expand;`;`0]
 @;

.btviz.cli.arg:((1#`)!enlist{}),.btviz.cli.parseArg .z.x;

if[not null .btviz.cli.arg`json;
 .import.json:.btviz.cli.arg`json;
 .import.init[];
 ];

.btviz.cli.run:{[]
 a:.btviz.cli.arg;
 opts:`plumbing`dir`expandInstances!(a`plumbing;a`dir;"1"~first string a`expand);
 if[not null a`json;opts[`json]:a`json];
 md:"";
 if[a[`mode]=`blib;
  md:.btviz.blibReport opts,enlist[`lib]!enlist a`lib;
  ];
 if[a[`mode]=`plant;
  if[null a`plant;
   -2 "ERROR (btviz.q): -plant is required for -mode plant";
   exit 1
   ];
  pArg:`repo`plant!(a`repo;a`plant);
  if[not null a`root;pArg[`root]:a`root];
  pOpts:opts,`env`proc!(a`env;a`proc);
  md:.btviz.plantReport[pArg;pOpts];
  ];
 if[a[`mode]=`plugin;
  if[null a`libs;
   -2 "ERROR (btviz.q): -libs is required for -mode plugin (e.g. -libs \"bus.client,tick.cdb\")";
   exit 1
   ];
  g:.btviz.inspectLibs[string a`libs;opts];
  mm:.btviz.mermaid[g;opts];
  md:"\n" sv ("```mermaid";mm;"```");
  ];
 if[not (a`mode) in `blib`plant`plugin;
  -2 "ERROR (btviz.q): unknown -mode '",string[a`mode],"' (expected: blib, plant, plugin)";
  exit 1
  ];
 $[null a`out;
  1 md,"\n";
  [outP:hsym a`out; outP 0: "\n" vs md; 1 "Wrote ",string[a`out]," (",string[count md]," bytes)\n"]
  ];
 };

.btviz.cli.run[];
exit 0;
