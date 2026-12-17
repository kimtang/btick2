
d)lib %btick2%/blib/bus/bus.q
 Plant message bus umbrella plugin (see bus.server and bus.client for server/client roles).
 q) .import.require `bus.server
 q) .import.require `bus.client

.bus.summary:{ $[`con in key `.bus;.bus.con;()] }

d).bus.summary
 Return the active bus connection table or dictionary (.bus.con)
 q) .bus.summary[]
