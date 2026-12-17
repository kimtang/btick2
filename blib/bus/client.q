
.import.require`hopen;

d)lib %btick2%/blib/bus/client.q
 Message bus client behaviour plugin: connects to the environment bus server, publishes buffered tweets, and dispatches incoming topic events.
 q) .import.require `bus.client

.bus.tcon:enlist`topic`payload!(`;{})
.bus.topic:1#`
.bus.con:`uid`host`port`user`passwd`mode`hdl!(`;`localhost;0nj;`;"";`server;0ni);

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bt.add[`.hopen.init;`.bus.client.init]{
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.bus.loop~/:{[a] @[{x 0};a;`]} each arg;
 .bus.topic:(distinct (exec sym from .bt.repository), distinct raze exec (trigger,sym) from .bt.behaviours) except `;
 srv:select uid,host,port,user:`,passwd:count[i]#enlist"",mode:`server,hdl:0ni from .self.process where `bus.server in/:lib, env=.self.proc`env;
 if[0=count srv;:.bt.stdOut0[`warn;`bus] "no bus.server configured for env"];
 .bus.con:first srv;
 .hopen.add .bus.con;
 }

.bt.addIff[`.bus.client.con.success]{[result] if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and not 98h=type key .bus.con;:0b]; (.bus.con`uid) in result`uid }
.bt.add[`.hopen.success;`.bus.client.con.success]{[result]
 row:first select from result where uid=.bus.con`uid;
 .bus.con[`hdl]:row`hdl;
 @[neg .bus.con`hdl;(".bt.action";`.bus.server.con.handshake;.self.proc,.bt.md[`topic] .bus.topic);{()}];
 }

.bt.addIff[`.bus.pc]{[zw]
 if[not `con in key `.bus;:0b];
 $[98h=type key .bus.con; zw in exec hdl from .bus.con; zw = .bus.con`hdl]
 }
.bt.add[`.hopen.pc;`.bus.pc]{[zw]
 if[98h=type key .bus.con;update hdl:0ni from `.bus.con where hdl=zw;:()];
 .bus.con[`hdl]:0ni;
 }

.bt.addDelay[`.bus.loop]{`tipe`time!(`in;00:00:00.5)}
.bt.add[`.bus.client.init`.bus.loop;`.bus.loop]{}

.bt.addIff[`.bus.publishBulk]{ if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and not 98h=type key .bus.con;:0b]; (not null .bus.con`hdl) and 1<count .bus.tcon }
.bt.add[`.bus.loop;`.bus.publishBulk]{
 tcon:select from .bus.tcon where not null topic;
 delete from `.bus.tcon where not null topic;
 ok:@[{neg[.bus.con`hdl] (".bt.action";`.bus.receiveBulk;.bt.md[`tcon] x); 1b};tcon;{0b}];
 if[not ok; `.bus.tcon insert tcon];
 }

.bt.add[`;`.bus.sendTweet]{[allData] `.bus.tcon insert enlist `topic`payload#allData;}
.bt.add[`;`.bus.receiveTweet]{[tcon]
 if[0=count tcon;:()];
 {.bt.action[x`topic] x}@'0!`topic xgroup tcon;
 }
