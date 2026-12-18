
d)lib %systest%/blib/bus_probe/bus_probe.q
 Systest bus subscriber probe plugin: sets fast reconnect timing and records payloads received on topic .systest.ping into .bus_probe.msgs.
 q) .import.require `bus_probe

.hopen.loopDelay:00:00:00.5;

.bus_probe.msgs:()

.bus_probe.summary:{ .bus_probe.msgs }

d).bus_probe.summary
 Return the list of payloads received on .systest.ping
 q) .bus_probe.summary[]

.bus_probe.reset:{ .bus_probe.msgs:(); }

d).bus_probe.reset
 Clear recorded .systest.ping payloads
 q) .bus_probe.reset[]

.bt.add[`;`.systest.ping]{[payload]
 p:$[(0h=type payload) or 98h=type payload;payload;enlist payload];
 .bus_probe.msgs:.bus_probe.msgs,p;
 }
