
d)lib %systest%/qlib/test_tick/test_tick.q
 System test module for the full 8-process tick & backfill pipeline: bus, tick (stream/hft/legacy), rdb (sub), replay, hdb0/hdb1, gw, and backfill (bf).
 q) .import.require `test_tick

.test_tick.summary:{ `test_tick }

d).test_tick.summary
 Return the test_tick system test identifier
 q) .test_tick.summary[]
