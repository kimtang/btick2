
d)lib %systest%/qlib/test_monitor/test_monitor.q
 System test module for monitoring & telemetry across 4 live processes: bus, tick (stream/hft/berror.server/heartbeat.server), rdb (sub/berror.client/heartbeat.client), and worker (bus.client/berror.client/heartbeat.client).
 q) .import.require `test_monitor

.test_monitor.summary:{ `test_monitor }

d).test_monitor.summary
 Return the test_monitor system test identifier
 q) .test_monitor.summary[]
