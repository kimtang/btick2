
d)lib %systest%/blib/bus_fast/bus_fast.q
 Systest timing plugin: configures fast hopen reconnect polling (.hopen.loopDelay:00:00:00.5) for deterministic multi-process tests.
 q) .import.require `bus_fast

.hopen.loopDelay:00:00:00.5;

.bus_fast.summary:{ .hopen.loopDelay }

d).bus_fast.summary
 Return the configured hopen reconnect delay for systest processes
 q) .bus_fast.summary[]
