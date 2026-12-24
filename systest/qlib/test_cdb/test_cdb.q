
d)lib %systest%/qlib/test_cdb/test_cdb.q
 System test module for the full 9-process RDB + CDB + HDB architecture: bus, tick, rdb (rolling trim), replay (int-partitioned staging), cdb0/cdb1, hdb, gw (3-tier routing + selectOpt), and backfill.
 q) .import.require `test_cdb

.test_cdb.summary:{ `test_cdb }

d).test_cdb.summary
 Return the test_cdb system test identifier
 q) .test_cdb.summary[]
