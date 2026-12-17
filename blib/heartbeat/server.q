
d)lib %btick2%/blib/heartbeat/server.q
 Heartbeat server behaviour plugin: emits local heartbeats and forwards received heartbeats to upd[`heartbeat].
 q) .import.require `heartbeat.server

.heartbeat.sendTime:`second$2

.bt.add[`.bus.client.con.success`.bus.server.init;`.heartbeat.init]{
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.heartbeat.sendHeartbeat~/:{[a] @[{x 0};a;`]} each arg;
 .heartbeat.proc:$[`proc in key `.self;.self.proc;enlist[`uid]!enlist `self];
 }

.bt.addDelay[`.heartbeat.sendHeartbeat]{`tipe`time!(`in;.heartbeat.sendTime)}
.bt.add[`.heartbeat.init`.heartbeat.sendHeartbeat;`.heartbeat.sendHeartbeat]{
 u:$[(99h=type .heartbeat.proc) and `uid in key .heartbeat.proc;.heartbeat.proc`uid;`self];
 .bt.md[`payload] enlist (`date`time`sym`pid!(.z.D;.z.P;u;.z.i)),.Q.w[]
 }

.bt.add[`.heartbeat.sendHeartbeat;`.heartbeat.receiveHeartBeat]{[payload]
 rows:$[99h=type payload;enlist payload;98h=type payload;payload;raze payload];
 if[`upd in key `.;upd[`heartbeat] rows];
 .bt.md[`rows] rows
 }
