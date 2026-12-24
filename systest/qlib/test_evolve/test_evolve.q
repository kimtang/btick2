
d)lib %systest%/qlib/test_evolve/test_evolve.q
 System test module for end-to-end schema evolution across 7 live plant processes: mid-day alter on static tables (HDB + JSON + tick.stream ipd[`alter] + live RDB + replay EOD + gw), opt-in push evolution, declarative redefine, and storage layout conversion.
 q) .import.require `test_evolve

.test_evolve.summary:{ `test_evolve }

d).test_evolve.summary
 Return the test_evolve system test identifier
 q) .test_evolve.summary[]
