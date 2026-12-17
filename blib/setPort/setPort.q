
d)lib %btick2%/blib/setPort/setPort.q
 Plant-process behaviour plugin that binds the kdb+ listening port (\p) during .action.init (static or random with retry on port collision).
 q) .import.require `setPort

.setPort.summary:{ "j"$system "p" }

d).setPort.summary
 Return the current kdb+ listening port as a long
 q) .setPort.summary[]

.setPort.bind:{[p]
 if[not type[p] in -5 -6 -7h;'`.setPort.invalid_port];
 p:"j"$p;
 if[(null p) or (p<0) or p>65535;'`.setPort.invalid_port];
 system .bt.print["p %0"] enlist string p;
 enlist[`port]!enlist "j"$system "p"
 }

d).setPort.bind
 Validate and bind the kdb+ listening port (0..65535), returning `port!enlist port
 q) .setPort.bind 5000

.setPort.bindRandom:{[]
 tries:0; ok:0b;
 while[(not ok) and tries<20;
  cand:first 10000 + 1?50000;
  ok:@[{system .bt.print["p %0"] enlist string x; 1b};cand;{0b}];
  tries+:1;
  ];
 if[not ok;system "p 0W"];
 enlist[`port]!enlist "j"$system "p"
 }

d).setPort.bindRandom
 Bind a random available port (retrying up to 20 times on collision, falling back to OS ephemeral port 0W)
 q) .setPort.bindRandom[]

.bt.addIff[`.setPort.init.random]{[allData] not `setPort in key allData }
.bt.add[`.action.init;`.setPort.init.random]{[allData]
 .setPort.bindRandom[]
 }

.bt.addIff[`.setPort.init.static]{[allData] `setPort in key allData }
.bt.add[`.action.init;`.setPort.init.static]{[setPort]
 if[(not 99h=type setPort) or not `port in key setPort;'`.setPort.invalid_port];
 .setPort.bind setPort`port
 }
