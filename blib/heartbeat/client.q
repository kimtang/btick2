d)lib %btick2%/blib/heartbeat/client.q
 Library for working with the lib tick
 q).import.module`heartbeat.client 
 q).import.module`btick2.heartbeat.client
 q).import.module"%btick2%/blib/heartbeat/client.q"


.heartbeat.sendTime:`second$2

.bt.add[`.bus.client.con.success`.bus.server.init;`.heartbeat.init]{
 .heartbeat.proc:.self.proc;
 }

.bt.addDelay[`.heartbeat.sendHeartbeat]{`tipe`time!(`in;.heartbeat.sendTime)}
.bt.add[`.heartbeat.init`.heartbeat.sendHeartbeat;`.heartbeat.sendHeartbeat]{
 `topic`payload!enlist[`.heartbeat.receiveHeartBeat;] (`date`time`sym`pid!(.z.D;.z.P;.heartbeat.proc`uid;.z.i)),.Q.w[]
 }

.bt.addOnlyBehaviour[`.heartbeat.sendHeartbeat]`.bus.sendTweet 


/

select from .bt.history where action like ".bus*"