/ Isolated btviz worker subprocess: loads requested libs (and optional fileDir/*.q) without running .action.init,
/ extracts .bt.behaviours + .bt.repository graph, writes serialized -8! result to -out, and exits cleanly.

.bt.noTimer:1b;
\l qlib.q

.btviz.w.parseArg:
 .util.arg
 .util.optArg0[`spec;`;`]
 .util.optArg0[`out;`;`]
 @;

.btviz.w.arg:((1#`)!enlist{}),.btviz.w.parseArg .z.x;
if[(null .btviz.w.arg`spec) or null .btviz.w.arg`out; exit 1];

.btviz.w.specPath:hsym .btviz.w.arg`spec;
.btviz.w.outPath:hsym .btviz.w.arg`out;

.btviz.w.run:{[]
 spec:-9!read1 .btviz.w.specPath;
 if[`json in key spec;
  if[not null spec`json;.import.json:spec`json];
  ];
 .import.init[];
 .import.require`btviz;
 if[0<count spec`libs;.import.require spec`libs];
 if[0<count spec`extraFiles;
  {[f] @[{system "l ",x};f;{()}]} each spec`extraFiles;
  ];
 g:.btviz.extract $[`opts in key spec;spec`opts;()!()];
 .btviz.w.outPath 1: -8!`ok`graph!(1b;g);
 };

@[{.btviz.w.run[]};::;{[e] .btviz.w.outPath 1: -8!`ok`error!(0b;e)}];
exit 0;
