
.qtx.testSuiter[`sched1;`repo`root`lib`file!`btick2`blib`sched`001;"test blib/sched engine (5-field cron, multi-cron, excludeDates, misfire, retries, afterJob, bus filters, state persistence) and sched plugin (qfn/bus/ipc/cmd async execution, timeout, cancel, pause/resume/reload)"]
  .qtx.before[{
    .sc1.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .sc1.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .sc1.savedSelfSchema:$[`schema in key `.self;.self.schema;(::)];
    .sc1.savedSelfArg:$[`arg in key `.self;.self.arg;(::)];
    .sc1.tmp:.self.normPath[.self.userTmp],"/sched_tmp_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`os`sched;
    .sc1.jobj:`global`admin!(
      enlist[`admin]!enlist `host.s`basePort!("localhost";"44600");
      `dataDir.s`process!(.sc1.tmp,"/data";`bus`tick`sched!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44601f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44602f);
        `lib`arg!("setPort,bus.client,sched";`setPort`sched!(enlist[`port.j]!enlist 44609f;enlist[`pollInterval]!enlist "00:00:00"))
        ))
      );
    .sc1.pArg:`repo`plant`root`jobj!(`btick2;`schedtest;`$.sc1.tmp;.sc1.jobj);
    .sc1.process:.plant.process .sc1.pArg;
    .sc1.schema:0!.plant.schema .sc1.pArg;
    .sc1.calls:();
    .bt.md[`ok] 1b
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) like ".sched.*";
    .os.hdel .sc1.tmp;
    $[(::)~.sc1.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.sc1.savedSelfProc];
    $[(::)~.sc1.savedSelfProcess;if[`process in key `.self;delete process from `.self];.self.process:.sc1.savedSelfProcess];
    $[(::)~.sc1.savedSelfSchema;if[`schema in key `.self;delete schema from `.self];.self.schema:.sc1.savedSelfSchema];
    $[(::)~.sc1.savedSelfArg;if[`arg in key `.self;delete arg from `.self];.self.arg:.sc1.savedSelfArg];
    delete sc1 from `.;
    }]

  .qtx.testCase[`cronParserAndNavigation;"5-field cron parsing, macros, weekday/month names, excludeDates, prevCronFire, and nextCronFire"][
    .qtx.shouldTrue[`0;"parseCron, cronMatch, prevCronFire, and nextCronFire handle standard & multi-cron schedules accurately";{
      c1:.sched.eng.parseCron "15 13 * * *";
      c2:.sched.eng.parseCron "30 19,23 * * *";
      c3:.sched.eng.parseCron "0 9 * * mon-fri";
      c4:.sched.eng.parseCron "@hourly";
      cBad:.sched.eng.parseCron "99 * * * *";
      / 2026.12.24 is Thursday (dow=4); 2026.12.26 is Saturday (dow=6)
      m1:.sched.eng.cronMatch[c1;2026.12.24D13:15:00.000000000;0#0Nd];
      m1No:.sched.eng.cronMatch[c1;2026.12.24D13:15:00.000000000;enlist 2026.12.24];
      m3Thu:.sched.eng.cronMatch[c3;2026.12.24D09:00:00.000000000;0#0Nd];
      m3Sat:.sched.eng.cronMatch[c3;2026.12.26D09:00:00.000000000;0#0Nd];
      pMulti:.sched.eng.prevCronFire[(c1;c2);2026.12.24D20:00:00.000000000;0#0Nd;7j];
      nMulti:.sched.eng.nextCronFire[(c1;c2);2026.12.24D20:00:00.000000000;0#0Nd;7j];
      nSkipEx:.sched.eng.nextCronFire[enlist c1;2026.12.24D12:00:00.000000000;enlist 2026.12.24;7j];
      (c1`ok) and (c2`ok) and (c3`ok) and (c4`ok) and (not cBad`ok) and
      m1 and (not m1No) and m3Thu and (not m3Sat) and
      (2026.12.24D19:30:00.000000000=pMulti) and
      (2026.12.24D23:30:00.000000000=nMulti) and
      (2026.12.25D13:15:00.000000000=nSkipEx) and
      (all `parseCron`cronMatch`prevCronFire`nextCronFire`normJobs`evalDue`matchBusAlert in .sched.eng.summary[])
      }]
    .qtx.nil
    ]

  .qtx.testCase[`evalDueMisfireRetryChainAndBus;"evaluate cron, interval, misfire catchUp vs skip, retries, afterJob chain, and bus alert filters"][
    .qtx.shouldTrue[`0;"evalDue fires exact cron, misfire catchUp, retries, and respects misfire skip";{
      tNow:2026.12.24D13:20:00.000000000;
      tBoot:2026.12.24D13:18:00.000000000;
      jobs:.sched.eng.normJobs (
        `id`kind`cron`misfire`misfireWindowSec!(`jExact;`qfn;"20 13 * * *";`skip;3600j);
        `id`kind`cron`misfire`misfireWindowSec!(`jCatch;`qfn;"15 13 * * *";`catchUp;3600j);
        `id`kind`cron`misfire`misfireWindowSec!(`jSkip;`qfn;"15 13 * * *";`skip;3600j);
        `id`kind`every`clock!(`jIv;`qfn;"00:01:00";`local);
        `id`kind`afterJob!(`jDown;`qfn;`jCatch)
        );
      sts:.sched.eng.initStates[jobs;tNow;tNow];
      ev:.sched.eng.evalDue[jobs;sts;tNow;tNow;tBoot];
      dueIds:ev[`due]`id;
      dueTrigs:(ev[`due]`id)!ev[`due]`trigger;
      / Test retry planning
      j0:first select from jobs where id=`jCatch;
      j0[`maxRetries]:2j; j0[`retryDelaySec]:30j;
      st0:first select from sts where id=`jCatch;
      stF1:.sched.eng.planRetry[j0;st0;`FAILED;tNow];
      stOk:.sched.eng.planRetry[j0;stF1;`OK;tNow+0D00:01:00];
      / Test afterJob chaining
      chOk:.sched.eng.findChained[jobs;sts;`jCatch;`OK];
      chFail:.sched.eng.findChained[jobs;sts;`jCatch;`FAILED];
      / Test saved state round-trip
      sv0:.sched.eng.exportSavedState update paused:1b, failCount:3j from sts where id=`jSkip;
      sts2:.sched.eng.applySavedState[.sched.eng.initStates[jobs;tNow;tNow];sv0];
      (`jExact in dueIds) and (`cron=dueTrigs`jExact) and
      (`jCatch in dueIds) and (`misfire=dueTrigs`jCatch) and
      (not `jSkip in dueIds) and
      (`jIv in dueIds) and (`interval=dueTrigs`jIv) and
      (1j=stF1`failCount) and (1j=stF1`retryCount) and (stF1[`nextRetryAt]=tNow+0D00:00:30) and
      (0j=stOk`failCount) and (0j=stOk`retryCount) and (null stOk`nextRetryAt) and
      (enlist[`jDown]~chOk) and (0=count chFail) and
      (1b=first exec paused from sts2 where id=`jSkip) and (3j=first exec failCount from sts2 where id=`jSkip)
      }]
    .qtx.shouldTrue[`1;"matchBusAlert enforces busEventIn, busFilterCol/In, and busCooldownSec";{
      j:first .sched.eng.normJobs enlist `id`kind`onBus`busFilterCol`busFilterIn`busEventIn`busCooldownSec!(
        `agy;`cmd;`.watch.alert;`tier;enlist `tier2;enlist `alert;600j);
      st:first .sched.eng.initStates[enlist j;.z.P;.z.p];
      t0:2026.12.24D14:00:00.000000000;
      alFire:([]time:enlist t0;id:enlist `berror_spike;tier:enlist `tier2;severity:enlist `warn;event:enlist `alert;detail:enlist "5 errors");
      alRes:([]time:enlist t0;id:enlist `berror_spike;tier:enlist `tier2;severity:enlist `warn;event:enlist `resolved;detail:enlist "ok");
      alT1:([]time:enlist t0;id:enlist `r1;tier:enlist `tier1;severity:enlist `info;event:enlist `firing;detail:enlist "t1");
      m1:.sched.eng.matchBusAlert[j;st;alFire;t0];
      m2:.sched.eng.matchBusAlert[j;st;alRes;t0];
      m3:.sched.eng.matchBusAlert[j;st;alT1;t0];
      stCool:st,`lastBusTrigger`paused!(t0;0b);
      mCool:.sched.eng.matchBusAlert[j;stCool;alFire;t0+0D00:02:00];
      mAfter:.sched.eng.matchBusAlert[j;stCool;alFire;t0+0D00:11:00];
      (m1`matched) and (not m2`matched) and (not m3`matched) and (not mCool`matched) and (mAfter`matched)
      }]
    .qtx.nil
    ]

  .qtx.testCase[`schedPluginQfnChainBusAndCmd;"test .sched.init, qfn + afterJob chaining, bus trigger, pause/resume/reload, state.dat persistence, and real async cmd execution"][
    .qtx.shouldTrue[`0;"plugin loads jobsFile, executes qfn + afterJob chain, handles .watch.alert & .sched.trigger, persists state.dat, and reloads cleanly";{
      sProc:first select from .sc1.process where luid=`admin.sched;
      .self.proc:sProc; .self.process:.sc1.process; .self.schema:.sc1.schema; .self.arg:.sc1.pArg;
      jFile:.sc1.tmp,"/sched_jobs.json";
      (hsym `$jFile) 0: enlist "{\"jobs\":[{\"id\":\"up_job\",\"kind\":\"qfn\",\"fn\":\"upFn\",\"cron\":\"0 0 1 1 *\"},{\"id\":\"dn_job\",\"kind\":\"qfn\",\"fn\":\"dnFn\",\"afterJob\":\"up_job\"},{\"id\":\"bus_job\",\"kind\":\"qfn\",\"fn\":\"busFn\",\"onBus\":\".watch.alert\",\"busFilterCol\":\"tier\",\"busFilterIn\":[\"tier2\"],\"busEventIn\":[\"alert\"],\"busCooldownSec\":60}]}";
      sProc[`arg;`sched;`jobsFile]:jFile;
      .sched.registerJob[`upFn;{[job;ctx] .sc1.calls,:`up; `ok`detail!(1b;"up ok")}];
      .sched.registerJob[`dnFn;{[job;ctx] .sc1.calls,:`dn; `ok`detail!(1b;"dn ok")}];
      .sched.registerJob[`busFn;{[job;ctx] .sc1.calls,:`bus; `ok`detail!(1b;"bus ok")}];
      .bt.action[`.sched.init] `process`proc0`schema!(.sc1.process;sProc;.sc1.schema);
      / Test hopen callbacks
      .bt.action[`.sched.onTickUp] enlist[`result]!enlist enlist `uid`hdl!(.sched.uids`tick;91i);
      upOk:91i=.sched.con`tick;
      .bt.action[`.sched.onPc] enlist[`zw]!enlist 91i;
      pcOk:null .sched.con`tick;
      / Manual run of up_job should chain dn_job automatically
      r1:.sched.runNow[`up_job;"unit test"];
      / Incoming .watch.alert should trigger bus_job
      al:([]time:enlist .z.P;id:enlist `berror_spike;tier:enlist `tier2;severity:enlist `warn;event:enlist `alert;detail:enlist "boom");
      .bt.action[`.watch.alert] .bt.md[`payload] al;
      / Explicit .sched.trigger
      .bt.action[`.sched.trigger] .bt.md[`payload] `jobId`ctx!(`up_job;"via trigger");
      / Pause, resume, reload
      p1:.sched.pause `dn_job;
      rel:.sched.reload[];
      stillPaused:first exec paused from .sched.statesTbl where id=`dn_job;
      p2:.sched.resume `dn_job;
      sfOk:(hsym `$.sched.stateFile)~key hsym `$.sched.stateFile;
      stTbl:.sched.status[];
      runs:.sched.getRuns 20;
      upOk and pcOk and (1b~r1`ok) and
      (`up in .sc1.calls) and (`dn in .sc1.calls) and (`bus in .sc1.calls) and
      (1b~p1`ok) and (1b~rel`ok) and stillPaused and (1b~p2`ok) and sfOk and
      (3=count stTbl) and (4<=count runs)
      }]
    .qtx.shouldTrue[`1;"async detached cmd job executes non-blocking, writes dated log, and harvests exitCode=0 cleanly";{
      / Add a fast echo cmd job and run it asynchronously
      sProc:first select from .sc1.process where luid=`admin.sched;
      echoCmd:"echo SCHED_CMD_OK";
      sProc[`arg]:sProc[`arg],enlist[`sched]!enlist `pollInterval`jobsFile`jobs!("00:00:00";"";enlist `id`kind`cmd`timeoutSec!(`cmd_ok;`cmd;echoCmd;30j));
      .bt.action[`.sched.init] `process`proc0`schema!(.sc1.process;sProc;.sc1.schema);
      sp:.sched.runNow[`cmd_ok;"async test"];
      / Poll up to 20 times (~4s) for detached process completion
      tries:0;
      while[(tries<25) and first exec running from .sched.statesTbl where id=`cmd_ok;
        @[system;$["w"~.self.os;"powershell -NoProfile -Command \"Start-Sleep -Milliseconds 200\"";"sleep 0.2"];{}];
        .sched.pollActive[];
        tries+:1;
        ];
      st:first select from .sched.statesTbl where id=`cmd_ok;
      logOk:(0<count sp`logPath) and (hsym `$sp`logPath)~key hsym `$sp`logPath;
      (1b~sp`ok) and (not st`running) and (`OK=st`lastStatus) and (0i=st`lastExitCode) and logOk
      }]
    .qtx.nil
    ]
  .qtx.nil;
