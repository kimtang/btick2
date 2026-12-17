
.self.mode:`proc;
\l qlib.q

.self.arg:
 .util.arg
 .util.optArg0[`mainPort;"J";0nj]
 .util.optArg0[`mainHost;"S";`localhost]
 .util.optArg0[`pid;"S";`]
 .util.optArg0[`id;"S";`]
 .util.optArg0[`config;`;`default] .z.x;

.import.json:.self.arg`config;
.import.init[];
.import.require`hopen;

.compute.mainHdl:0ni;

.bt.add[`;`.compute.init]{}

.bt.addIff[`.compute.init.missing_arg]{[allData] any null `mainPort`id`pid`mainHost#allData}
.bt.add[`.compute.init;`.compute.init.missing_arg]{exit 1;}

.bt.addIff[`.compute.init.valid_arg]{[allData] all not null `mainPort`id`pid`mainHost#allData}
.bt.add[`.compute.init;`.compute.init.valid_arg]{[allData]
 hp:`$.bt.print[":%mainHost%:%mainPort%"] `mainHost`mainPort!(string allData`mainHost;allData`mainPort);
 .compute.mainHdl:neg @[hopen;(hp;10000);0ni];
 if[null .compute.mainHdl;exit 0];
 }

.bt.addIff[`.compute.init.null_hdl]{null .compute.mainHdl}
.bt.add[`.compute.init.valid_arg;`.compute.init.null_hdl]{exit 0;}

.bt.addIff[`.compute.init.valid_hdl]{not null .compute.mainHdl}
.bt.add[`.compute.init.valid_arg;`.compute.init.valid_hdl]{[allData]
 .compute.mainHdl (".compute.registerThread";`id`pid#allData)
 }

.bt.addIff[`.compute.pc]{[zw] zw = neg .compute.mainHdl}
.bt.add[`.hopen.pc;`.compute.pc]{exit 0;}

.compute.execute:{[con]
 r:@[{`result`error!(value x;`)};con`task;{`result`error!(();`$x)}];
 et:.z.p;
 payload:`uid`etime`dur`result`error!(con`uid;et;et - con`stime;r`result;r`error);
 neg[.z.w] (".compute.returnResult";payload);
 }

.bt.action[`.compute.init] .self.arg;
