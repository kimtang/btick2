
/ z97_new_start.q:localhost:9001::

\l qlib.q

.import.require`hopen;

.self.arg:
  .util.arg 
  .util.optArg0[`mainPort;"J";0nj]
  .util.optArg0[`mainHost;"S";`localhost]
  .util.optArg0[`pid;"S";`]
  .util.optArg0[`id;"S";`] .z.x

.compute.mainHdl:0ni;

.bt.add[`;`.compute.init]{}

.bt.addIff[`.compute.init.missing_arg]{[allData] any null `mainPort`id`pid`mainHost#allData }
.bt.add[`.compute.init;`.compute.init.missing_arg]{exit 1;}

.bt.addIff[`.compute.init.valid_arg]{[allData] all not null `mainPort`id`pid`mainHost#allData }
.bt.add[`.compute.init;`.compute.init.valid_arg]{[allData]
 .compute.mainHdl:neg @[hopen;;0ni] enlist[;10000] `$.bt.print[":%mainHost%:%mainPort%"] allData;  / we will only try 10sec
 if[null .compute.mainHdl;exit 0];
 }

.bt.addIff[`.compute.init.null_hdl]{null .compute.mainHdl}
.bt.add[`.compute.init.valid_arg;`.compute.init.null_hdl]{exit 0;}

.bt.addIff[`.compute.init.valid_hdl]{not null .compute.mainHdl}
.bt.add[`.compute.init.valid_arg;`.compute.init.valid_hdl]{[allData] .compute.mainHdl (".compute.registerThread";`id`pid#allData)}

.bt.addIff[`.compute.pc]{[zw] zw = neg .compute.mainHdl }
.bt.add[`.hopen.pc;`.compute.pc]{exit 0}


.compute.execute:{[con] r:@[{ `result`error!(value x;`) };;{`result`error!(();`$x)}] con`task;r:update dur:.z.p - stime ,etime:.z.p from con,r; neg[.z.w] (".compute.returnResult";r)}

.bt.action[`.compute.init] .self.arg



/
exit 0
.bt.history