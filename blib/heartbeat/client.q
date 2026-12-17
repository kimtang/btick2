
d)lib %btick2%/blib/heartbeat/client.q
 Heartbeat client behaviour plugin: periodically publishes process memory/PID heartbeats onto the message bus.
 q) .import.require `heartbeat.client

.heartbeat.sendTime:`second$2

.bt.add[`.bus.client.con.success`.bus.server.init;`.heartbeat.init]{
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.heartbeat.sendHeartbeat~/:{[a] @[{x 0};a;`]} each arg;
 .heartbeat.proc:$[`proc in key `.self;.self.proc;enlist[`uid]!enlist `self];
 }

.bt.addDelay[`.heartbeat.sendHeartbeat]{`tipe`time!(`in;.heartbeat.sendTime)}
.bt.add[`.heartbeat.init`.heartbeat.sendHeartbeat;`.heartbeat.sendHeartbeat]{
 u:$[(99h=type .heartbeat.proc) and `uid in key .heartbeat.proc;.heartbeat.proc`uid;`self];
 `topic`payload!enlist[`.heartbeat.receiveHeartBeat;] (`date`time`sym`pid!(.z.D;.z.P;u;.z.i)),.Q.w[]
 }

.bt.addOnlyBehaviour[`.heartbeat.sendHeartbeat]`.bus.sendTweet;
