
d)lib %btick2%/blib/randomSeed/randomSeed.q
 Plant-process behaviour plugin that initializes the kdb+ random seed (\S) during .action.init via .util.randomSeed / .util.setSeed.
 q) .import.require `randomSeed

.randomSeed.summary:{ system "S" }

d).randomSeed.summary
 Return the active kdb+ random seed (\S)
 q) .randomSeed.summary[]

.bt.addIff[`.randomSeed.init.random]{[allData] not `randomSeed in key allData }
.bt.add[`.action.init;`.randomSeed.init.random]{[allData]
 enlist[`seed]!enlist .util.randomSeed `reset
 }

.bt.addIff[`.randomSeed.init.static]{[allData] `randomSeed in key allData }
.bt.add[`.action.init;`.randomSeed.init.static]{[randomSeed]
 if[(not 99h=type randomSeed) or not `seed in key randomSeed;'`.randomSeed.invalid_seed];
 s:randomSeed`seed;
 if[(not type[s] in -5 -6 -7h) or null s;'`.randomSeed.invalid_seed];
 enlist[`seed]!enlist .util.setSeed s
 }
