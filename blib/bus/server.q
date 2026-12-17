
.import.require`hopen;

d)lib %btick2%/blib/bus/server.q
 Message bus server behaviour plugin: routes topic-tagged tweets across connected clients and peer bus servers.
 q) .import.require `bus.server

.bt.addOnlyBehaviour[`.action.init]`.hopen.init;

.bus.server.summary:{ $[`con in key `.bus;.bus.con;()] }

d).bus.server.summary
 Return the bus server peer/client routing table (.bus.con)
 q) .bus.server.summary[]

.bt.add[`.hopen.init;`.bus.server.init]{[process;proc0]
 .bus.proc:proc0;
 .bus.con:1!select uid,host,port,user:`,passwd:count[i]#enlist"",mode:`server,hdl:0ni,topic:count[i]#enlist 1#`all from process where `bus.server in/:lib,not env=proc0`env;
 .bus.con:.bus.con,1!select uid,host,port,user:`,passwd:count[i]#enlist"",mode:`client,hdl:0ni,topic:count[i]#enlist 0#` from process where `bus.client in/:lib,env=proc0`env;
 .bus.con:.bus.con,1!select uid,host,port,user:`,passwd:count[i]#enlist"",mode:`client,hdl:0i,topic:count[i]#enlist 1#`all from enlist proc0;
 }

.bt.add[`.bus.server.init;`.bus.server.init.con]{
 .hopen.add@'0!select from .bus.con where mode=`server,null hdl;
 }

.bt.addIff[`.bus.server.con.success]{[result] if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and 98h=type key .bus.con;:0b]; 0<count select from result where uid in exec uid from .bus.con }
.bt.add[`.hopen.success;`.bus.server.con.success]{[result]
 `.bus.con upsert 1!r:select uid,hdl from result where uid in exec uid from .bus.con;
 {@[x;(".bt.action";`.bus.server.con.handshake;.bus.proc,.bt.md[`topic]1#`all);{()}]}@'neg r`hdl;
 }

.bt.addIff[`.bus.server.con.handshake]{[uid0] if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and 98h=type key .bus.con;:0b]; 0<count select from .bus.con where uid = uid0 }
.bt.add[`;`.bus.server.con.handshake]{[uid0;topic]
 `.bus.con upsert 1!result:([]uid:1#uid0;hdl:.z.w;topic:enlist (),topic);
 .bt.md[`result] result
 }

.bt.addIff[`.bus.pc]{[zw]
 if[not `con in key `.bus;:0b];
 $[98h=type key .bus.con; zw in exec hdl from .bus.con; zw = .bus.con`hdl]
 }
.bt.add[`.hopen.pc;`.bus.pc]{[zw]
 if[98h=type key .bus.con;update hdl:0ni from `.bus.con where hdl=zw;:()];
 .bus.con[`hdl]:0ni;
 }

.bt.addOnlyBehaviour[`.bus.server.con.handshake]`.hopen.handshake;

.bt.add[`;`.bus.receiveBulk]{}

.bt.addIff[`.bus.receiveBulk.server]{ if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and 98h=type key .bus.con;:0b]; `server=(exec hdl!mode from .bus.con) .z.w }
.bt.add[`.bus.receiveBulk;`.bus.receiveBulk.server]{[tcon]
 {[tcon;arg]
  sub:select from tcon where (topic in arg`topic) or `all in arg`topic;
  if[0=count sub;:()];
  @[arg`hdl;(".bt.action";`.bus.receiveTweet;enlist[`tcon]!enlist sub);{()}]
  }[tcon;]@'select hdl:neg hdl,topic from .bus.con where not null hdl, not mode=`server;
 }

.bt.addIff[`.bus.receiveBulk.client]{ if[not `con in key `.bus;:0b]; if[not (99h=type .bus.con) and 98h=type key .bus.con;:0b]; `client=(exec hdl!mode from .bus.con) .z.w }
.bt.add[`.bus.receiveBulk`.bus.sendTweet;`.bus.receiveBulk.client]{[tcon]
 tcon:update uid:(exec hdl!uid from .bus.con) .z.w, time:.z.P from tcon;
 {[tcon;arg]
  sub:select from tcon where (topic in arg`topic) or `all in arg`topic;
  if[0=count sub;:()];
  act:(`client`server!`.bus.receiveTweet`.bus.receiveBulk) arg`mode;
  @[arg`hdl;(".bt.action";act;enlist[`tcon]!enlist sub);{()}]
  }[tcon;]@'select hdl:neg hdl,topic,mode from .bus.con where not hdl=.z.w, not null hdl;
 }

.bt.add[`;`.bus.sendTweet]{[allData] .bt.md[`tcon] enlist `topic`payload#allData}
