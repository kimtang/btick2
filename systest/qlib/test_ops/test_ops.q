
d)lib %systest%/qlib/test_ops/test_ops.q
 Live 8-process ops control-plane system test module (ctrl auto-restart & maint mode, hk post-EOD .hdb.reload retention & HDB safety gate, watch remote admin.rdb berror spike & alert publishing).
 q) .import.require `test_ops

.test_ops.summary:{ `test_ops }

d).test_ops.summary
 Return summary symbol for test_ops system test module
 q) .test_ops.summary[]
