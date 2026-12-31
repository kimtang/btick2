
.qtx.testSuiter[`hk1;`repo`root`lib`file!`btick2`blib`hk`001;"test blib/hk engine (date parsing, HDB safety gate, multi-tier retention, compression, dryRun, disk usage) and hk plugin behaviours"]
  .qtx.before[{
    .hk1.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .hk1.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .hk1.savedSelfSchema:$[`schema in key `.self;.self.schema;(::)];
    .hk1.tmp:.self.normPath[.self.userTmp],"/hk_tmp_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`os`hk;
    .hk1.jobj:`global`admin`dev!(
      `admin`dev!(`host.s`basePort!("localhost";"44300");`host.s`basePort!("localhost";"44400"));
      `dataDir.s`process!(.hk1.tmp,"/data";`bus`tick`hk!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44301f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44302f);
        `lib`arg!("setPort,bus.client,hk";`setPort`hk!(enlist[`port.j]!enlist 44308f;`pollInterval`rawDays`archiveDays`stagingDays`compress!("00:00:00";2j;10j;2j;`auto)))
        ));
      `dataDir.s`process!(.hk1.tmp,"/data";`bus`tick`replay`hdb!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44401f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44402f);
        `lib`arg!("setPort,tick.replay";enlist[`setPort]!enlist enlist[`port.j]!enlist 44403f);
        `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 44405f)
        ))
      );
    .hk1.pArg:`repo`plant`root`jobj!(`btick2;`hktest;`$.hk1.tmp;.hk1.jobj);
    .hk1.process:.plant.process .hk1.pArg;
    .hk1.schema:0!.plant.schema .hk1.pArg;
    .bt.md[`ok] 1b
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) like ".hk.*";
    .os.hdel .hk1.tmp;
    $[(::)~.hk1.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.hk1.savedSelfProc];
    $[(::)~.hk1.savedSelfProcess;if[`process in key `.self;delete process from `.self];.self.process:.hk1.savedSelfProcess];
    $[(::)~.hk1.savedSelfSchema;if[`schema in key `.self;delete schema from `.self];.self.schema:.hk1.savedSelfSchema];
    delete hk1 from `.;
    }]

  .qtx.testCase[`dateAndCompressHelpers;"extract dates from filenames and detect archive extensions & compressor"][
    .qtx.shouldTrue[`0;"extractDate handles YYYY.MM.DD, YYYY-MM-DD, YYYYMMDD, and rejects non-dates";{
      (2026.12.20=.hk.eng.extractDate "sol_2026.12.20_0001.log") and
      (2026.12.19=.hk.eng.extractDate "backup-2026-12-19.zst") and
      (2026.12.18=.hk.eng.extractDate "dump_20261218.dat") and
      (null .hk.eng.extractDate "README.md") and
      (.hk.eng.isCompressed "foo.zst") and (.hk.eng.isCompressed "bar.gz") and (.hk.eng.isCompressed "baz.zip") and
      (not .hk.eng.isCompressed "tick_2026.12.20") and
      (all `extractDate`hdbPartReady`planEnv`executePlan in .hk.eng.summary[])
      }]
    .qtx.nil
    ]

  .qtx.testCase[`hdbSafetyGateAndRetention;"verify HDB safety gate blocks un-EOD'd dates & today, compresses mid-age, and prunes old archives & staging"][
    .qtx.shouldTrue[`0;"planEnv & executePlan enforce HDB gate, dryRun, compression, and prune";{
      today:2026.12.24;
      base:.hk1.tmp,"/engtest";
      hdbD:base,"/dev/hdb";
      tickD:base,"/dev/tick";
      repD:base,"/dev/replay";
      stgD:base,"/dev/replay/hdb/staging";
      / Create real splayed HDB partitions for 2026.12.10 (old), 2026.12.20 (mid), 2026.12.23 (recent) -- NOT for 2026.12.15 (missing HDB!)
      mkPart:{[hdbD;dt]
        t:([]time:2026.12.20D00:00:00.000000000+0 1000000000j;px:10 20f);
        (hsym `$hdbD,"/",string[dt],"/trade/") set t;
        };
      mkPart[hdbD;] each 2026.12.10 2026.12.20 2026.12.23;
      / Create tick logs: today (keep/ignored), 2026.12.23 (age 1 <= rawDays 2 -> keep), 2026.12.20 (age 4 -> compress), 2026.12.15 (no HDB -> skip_no_hdb), 2026.12.10.zip (age 14 > archiveDays 10 -> prune)
      (hsym `$tickD,"/2026.12.24_0001") 0: enlist "active today log";
      (hsym `$tickD,"/2026.12.23_0001") 0: enlist "recent raw log";
      (hsym `$tickD,"/2026.12.20_0001") 0: 20#enlist "compressible payload line 1234567890";
      (hsym `$tickD,"/2026.12.15_0001") 0: enlist "un-eod log must never be deleted";
      (hsym `$tickD,"/2026.12.10_0001.zip") 0: enlist "expired archive";
      / Create staging dirs: 2026.12.20 (age 4 > stagingDays 2 & HDB ok -> prune_dir), 2026.12.15 (no HDB -> skip_no_hdb)
      (hsym `$stgD,"/2026.12.20/0/trade/") set ([]time:enlist 2026.12.20D00:00:00.000000000;px:enlist 1f);
      (hsym `$stgD,"/2026.12.15/0/trade/") set ([]time:enlist 2026.12.15D00:00:00.000000000;px:enlist 1f);
      tool:.hk.eng.detectCompressor `auto;
      spec:`env`dataDir`hdbDir`tickDir`replayDir`stagingDir!(`dev;base;hdbD;tickD;repD;stgD);
      cfg:`rawDays`archiveDays`stagingDays`requireHdbParity`compressor!(2j;10j;2j;1b;tool);
      pl:.hk.eng.planEnv[spec;today;cfg];
      / Check planned actions
      act23:first exec action from pl where dt=2026.12.23, category=`tick;
      act20:first exec action from pl where dt=2026.12.20, category=`tick;
      act15:first exec action from pl where dt=2026.12.15, category=`tick;
      act10:first exec action from pl where dt=2026.12.10, category=`tick;
      actSt20:first exec action from pl where dt=2026.12.20, category=`staging;
      actSt15:first exec action from pl where dt=2026.12.15, category=`staging;
      noToday:0=count select from pl where dt=2026.12.24;
      / DryRun must not touch any file
      evDry:.hk.eng.executePlan[pl;tool;1b];
      dryIntact:(hsym `$tickD,"/2026.12.10_0001.zip")~key hsym `$tickD,"/2026.12.10_0001.zip";
      / Real execution
      evReal:.hk.eng.executePlan[pl;tool;0b];
      pruned10:()~key hsym `$tickD,"/2026.12.10_0001.zip";
      kept15:(hsym `$tickD,"/2026.12.15_0001")~key hsym `$tickD,"/2026.12.15_0001";
      kept24:(hsym `$tickD,"/2026.12.24_0001")~key hsym `$tickD,"/2026.12.24_0001";
      prunedSt20:()~key hsym `$stgD,"/2026.12.20";
      keptSt15:11h=type key hsym `$stgD,"/2026.12.15";
      compOk:$[tool=`none;1b;()~key hsym `$tickD,"/2026.12.20_0001"];
      (act23=`keep) and (act20=$[tool=`none;`prune;`compress]) and (act15=`skip_no_hdb) and
      (act10=`prune) and (actSt20=`prune_dir) and (actSt15=`skip_no_hdb) and noToday and
      (0<count evDry) and dryIntact and (0<count evReal) and
      pruned10 and kept15 and kept24 and prunedSt20 and keptSt15 and compOk
      }]
    .qtx.nil
    ]

  .qtx.testCase[`customDirAndDiskReport;"test custom dir retention rules and per-env disk usage report"][
    .qtx.shouldTrue[`0;"planCustomDir filters by pattern and diskReport computes usedMB and volume free space";{
      today:2026.12.24;
      cDir:.hk1.tmp,"/raw_cache";
      (hsym `$cDir,"/snap_2026.12.01.csv") 0: enlist "old csv";
      (hsym `$cDir,"/snap_2026.12.01.txt") 0: enlist "ignore txt";
      rule:`name`path`pattern`rawDays`archiveDays`compress`requireHdbParity!(`raw_cache;cDir;"*.csv";2j;5j;`none;0b);
      defCfg:`rawDays`archiveDays`compressor!(2j;14j;`none);
      pl:.hk.eng.planCustomDir[rule;today;defCfg];
      du:.hk.eng.dirUsage cDir;
      vf:.hk.eng.volFreeInfo cDir;
      (1=count pl) and (`prune=first pl`action) and (2=du`files) and (0<du`bytes) and (0<vf`freeMB) and (0<vf`freePct)
      }]
    .qtx.shouldTrue[`1;"safeOsPath, dirUsageEx vs dirUsageQ parity (incl. compressed HDB & excludePrefix), and empty-enum splayHasData";{
      safeOk:(.hk.eng.safeOsPath "C:/data/my plant/hdb") and
        (.hk.eng.safeOsPath "/tmp/hk_test/hdb") and
        (not .hk.eng.safeOsPath "C:/tmp/a&b") and
        (not .hk.eng.safeOsPath "C:/tmp/a|b") and
        (not .hk.eng.safeOsPath "C:/tmp/a'b") and
        (not .hk.eng.safeOsPath "C:/tmp/$x") and
        (not .hk.eng.safeOsPath "C:/tmp/%TEMP%") and
        (not .hk.eng.safeOsPath "");
      base:.hk1.tmp,"/par_test";
      / Create compressed splayed HDB partition + empty 0-row enum partition
      .import.require`dbmaint;
      oldZd:@[value;`.z.zd;0 0 0];
      .z.zd:.dbmaint.defaultZd[];
      t0:([]time:`timestamp$();sym:`$();px:`float$());
      t1:([]time:2026.12.20D00:00:00.000000000+til 500;sym:500#`AAPL`MSFT;px:500#100f);
      (hsym `$base,"/hdb/2026.12.19/empty_tbl/") set .Q.en[hsym `$base,"/hdb";t0];
      (hsym `$base,"/hdb/2026.12.20/trade/") set .Q.en[hsym `$base,"/hdb";t1];
      .z.zd:oldZd;
      emptyOk:not .hk.eng.hdbPartReady[base,"/hdb";2026.12.19;2026.12.24];
      nonEmptyOk:.hk.eng.hdbPartReady[base,"/hdb";2026.12.20;2026.12.24];
      / Compare OS fast path (dirUsageEx) vs pure-Q fallback (dirUsageQ)
      duOs:.hk.eng.dirUsageEx[base,"/hdb";""];
      duQ:.hk.eng.dirUsageQ[base,"/hdb";""];
      parOk:(duOs~duQ) and (0<duOs`files) and (0<duOs`bytes);
      / Verify excludePrefix skips nested staging in both OS and pure-Q paths
      (hsym `$base,"/rep/log_1") 0: enlist "replay log";
      (hsym `$base,"/rep/hdb/staging/2026.12.20/0/trade/") set ([]time:enlist 2026.12.20D00:00:00.000000000;px:enlist 1f);
      exOs:.hk.eng.dirUsageEx[base,"/rep";base,"/rep/hdb/staging"];
      exQ:.hk.eng.dirUsageQ[base,"/rep";base,"/rep/hdb/staging"];
      exOk:(exOs~exQ) and (1j=exOs`files) and (0<exOs`bytes);
      safeOk and emptyOk and nonEmptyOk and parOk and exOk
      }]
    .qtx.nil
    ]

  .qtx.testCase[`hkPluginInitLoopAndHdbReload;"test .hk.init, .hk.plan, .hk.run, .hk.onHdbReload, .hk.onTickUp, .hk.onPc, and .hk.emit"][
    .qtx.shouldTrue[`0;"hk plugin initializes, discovers envs, runs dryRun & real cleanup on .hdb.reload, and emits bus events";{
      hkProc:first select from .hk1.process where luid=`admin.hk;
      .self.proc:hkProc; .self.process:.hk1.process; .self.schema:.hk1.schema;
      / Seed one verified HDB partition + expired archive in dev/tick
      base:.hk1.tmp,"/data";
      (hsym `$base,"/dev/hdb/2026.12.01/trade/") set ([]time:enlist 2026.12.01D00:00:00.000000000;px:enlist 42f);
      (hsym `$base,"/dev/tick/2026.12.01_0001.gz") 0: enlist "expired archive";
      .bt.action[`.hk.init] `process`proc0`schema!(.hk1.process;hkProc;.hk1.schema);
      st0:.hk.status[];
      d0:.hk.disk[];
      pl0:.hk.plan enlist[`today]!enlist 2026.12.24;
      / Test hopen callbacks
      .bt.action[`.hk.onTickUp] enlist[`result]!enlist enlist `uid`hdl!(.hk.uids`tick;77i);
      upOk:77i=.hk.con`tick;
      .bt.action[`.hk.onPc] enlist[`zw]!enlist 77i;
      pcOk:null .hk.con`tick;
      / Trigger .hk.onHdbReload (which runs cleanup and drains pendingEvents via .hk.emit)
      .bt.action[`.hk.onHdbReload] enlist[`payload]!enlist enlist `env`source!(`dev;`replay);
      pruned:()~key hsym `$base,"/dev/tick/2026.12.01_0001.gz";
      hist:.hk.getHistory 10;
      cfgUtc:.hk.effCfg enlist[`clock]!enlist `utc;
      cfgLoc:.hk.effCfg enlist[`clock]!enlist `local;
      (all `admin`dev in st0`envs) and (`auto=st0`clock) and (0<count d0) and (1<=count pl0) and
      (`utc=cfgUtc`clock) and (.z.d=cfgUtc`today) and (`local=cfgLoc`clock) and (.z.D=cfgLoc`today) and
      upOk and pcOk and pruned and (1<=.hk.runCnt) and (0<count hist) and (0=count .hk.pendingEvents)
      }]
    .qtx.shouldTrue[`1;"diskReport excludes staging from replay (no double-counting) and onHdbReload ignores backfill + enforces cooldown";{
      base:.hk1.tmp,"/data";
      / Place a file in dev/replay/hdb/staging/2026.12.24/0/trade/px and verify replay subdir does NOT double-count it
      (hsym `$base,"/dev/replay/hdb/staging/2026.12.24/0/trade/") set ([]time:enlist 2026.12.24D00:00:00.000000000;px:enlist 99f);
      d1:.hk.eng.diskReport[select from .hk.envSpecs where env=`dev;.z.P];
      repFiles:first exec files from d1 where subdir=`replay;
      stgFiles:first exec files from d1 where subdir=`staging;
      / Backfill source reload must be ignored
      rcBefore:.hk.runCnt;
      .bt.action[`.hk.onHdbReload] enlist[`payload]!enlist enlist `env`source!(`dev;`backfill);
      ignOk:rcBefore=.hk.runCnt;
      / Immediate second replay reload for same env must be debounced by reloadCooldownSec
      .hk.lastReloadByEnv:(`$())!0#0np;
      .hk.reloadCooldownSec:300j;
      .bt.action[`.hk.onHdbReload] enlist[`payload]!enlist enlist `env`source!(`dev;`replay);
      rc1:.hk.runCnt;
      .bt.action[`.hk.onHdbReload] enlist[`payload]!enlist enlist `env`source!(`dev;`replay);
      debOk:(rc1=rcBefore+1j) and rc1=.hk.runCnt;
      (0j=repFiles) and (0<stgFiles) and ignOk and debOk
      }]
    .qtx.shouldTrue[`2;"hk.init expands %dataDir% and %root% placeholders in custom dirs[].path";{
      hkProc:first select from .hk1.process where luid=`admin.hk;
      hkProc[`arg;`hk;`dirs]:(
        `name`path`pattern`rawDays`archiveDays`compress`requireHdbParity!(`d1;"%dataDir%/admin/sched/logs";"*.log";3j;14j;`none;0b);
        `name`path`pattern`rawDays`archiveDays`compress`requireHdbParity!(`d2;"%root%/custom_logs";"*.log";3j;14j;`none;0b)
        );
      oldArg:$[`arg in key `.self;.self.arg;(::)];
      .self.arg:`root`plant!(`$.hk1.tmp;`hktest);
      .bt.action[`.hk.init] `process`proc0`schema!(.hk1.process;hkProc;.hk1.schema);
      $[(::)~oldArg;if[`arg in key `.self;delete arg from `.self];.self.arg:oldArg];
      ((.hk1.tmp,"/data/admin/sched/logs")~.hk.customDirs[0]`path) and
      ((.hk1.tmp,"/custom_logs")~.hk.customDirs[1]`path)
      }]
    .qtx.nil
    ]
  .qtx.nil;
