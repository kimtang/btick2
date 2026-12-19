
d)lib %systest%/qlib/test_part/test_part.q
 System test module for month-partitioned HDB across 7 live processes: bus, tick, rdb, replay, hdb, gw, and backfill.
 q) .import.require `test_part

.test_part.summary:{ `test_part }

d).test_part.summary
 Return the test_part system test identifier
 q) .test_part.summary[]
