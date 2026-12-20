
d)lib %systest%/qlib/test_dyn/test_dyn.q
 System test module for dynamic on-the-fly table creation in blib/bf across 7 live plant processes: define (partition/splay/flat), backfill, drop with HDB cleanup, accept (external JSON + .tick.add.schema bus broadcast), live tick->rdb->replay EOD, and gw queries.
 q) .import.require `test_dyn

.test_dyn.summary:{ `test_dyn }

d).test_dyn.summary
 Return the test_dyn system test identifier
 q) .test_dyn.summary[]
