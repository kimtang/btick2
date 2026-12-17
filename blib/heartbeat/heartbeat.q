
d)lib %btick2%/blib/heartbeat/heartbeat.q
 Plant heartbeat monitoring umbrella plugin (see heartbeat.server and heartbeat.client).
 q) .import.require `heartbeat.server
 q) .import.require `heartbeat.client

.heartbeat.summary:{ `sendTime`proc!($[`sendTime in key `.heartbeat;.heartbeat.sendTime;0nv];$[`proc in key `.heartbeat;.heartbeat.proc;()!()]) }

d).heartbeat.summary
 Return current heartbeat configuration and process metadata
 q) .heartbeat.summary[]
