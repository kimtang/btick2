
.qtx.testSuiter[`watch1;`repo`root`lib`file!`btick2`blib`watch`001;"test blib/watch engine (normRules, tier1/2/3 safety lock, persistSec, cooldownSec, maxPerHour, packet) and watch plugin behaviours"]
  .qtx.before[{
    .wt1.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .wt1.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .wt1.savedSelfSchema:$[`schema in key `.self;.self.schema;(::)];
    .wt1.savedSelfArg:$[`arg in key `.self;.self.arg;(::)];
    .wt1.tmp:.self.normPath[.self.userTmp],"/watch_tmp_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`os`watch;
    .wt1.jobj:`global`admin!(
      enlist[`admin]!enlist `host.s`basePort!("localhost";"44500");
      `dataDir.s`process!(.wt1.tmp,"/data";`bus`tick`rdb`watch!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44501f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44502f);
        `lib`arg!("setPort,tick.sub";enlist[`setPort]!enlist enlist[`port.j]!enlist 44504f);
        `lib`arg!("setPort,bus.client,watch";`setPort`watch!(enlist[`port.j]!enlist 44509f;`pollInterval`maxPerHour!("00:00:00";5j)))
        ))
      );
    .wt1.pArg:`repo`plant`root`jobj!(`btick2;`watchtest;`$.wt1.tmp;.wt1.jobj);
    .wt1.process:.plant.process .wt1.pArg;
    .wt1.schema:0!.plant.schema .wt1.pArg;
    .wt1.fired:();
    .bt.md[`ok] 1b
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) like ".watch.*";
    .os.hdel .wt1.tmp;
    if[`wt1_tbl in key `.;delete wt1_tbl from `.];
    $[(::)~.wt1.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.wt1.savedSelfProc];
    $[(::)~.wt1.savedSelfProcess;if[`process in key `.self;delete process from `.self];.self.process:.wt1.savedSelfProcess];
    $[(::)~.wt1.savedSelfSchema;if[`schema in key `.self;delete schema from `.self];.self.schema:.wt1.savedSelfSchema];
    $[(::)~.wt1.savedSelfArg;if[`arg in key `.self;delete arg from `.self];.self.arg:.wt1.savedSelfArg];
    delete wt1 from `.;
    }]

  .qtx.testCase[`normRulesAndTierLock;"normalize rules and strictly block auto-heal actions on tier2 and tier3"][
    .qtx.shouldTrue[`0;"tier1 keeps action; tier2 and tier3 strip mutating actions";{
      rls:.watch.eng.normRules (
        `id`kind`tier`action`actionTarget`limit!(`r1;`threshold;`tier1;`ctrl_restart;`dev.rdb;80f);
        `id`kind`tier`action`limit!(`r2;`rowCount;`tier2;`ctrl_restart;5f);
        `id`kind`tier`action`limit!(`r3;`custom;`tier3;`ctrl_restart;1f)
        );
      (3=count rls) and
      (`ctrl_restart=first exec action from rls where id=`r1) and
      (null first exec action from rls where id=`r2) and
      (null first exec action from rls where id=`r3) and
      (`critical=first exec severity from rls where id=`r3) and
      (all `normRules`evalRules`buildPacket in .watch.eng.summary[])
      }]
    .qtx.nil
    ]

  .qtx.testCase[`persistCooldownCapAndResolve;"enforce persistSec, cooldownSec, global maxPerHour cap, silence, ack, and resolution"][
    .qtx.shouldTrue[`0;"state machine transitions OK -> PENDING -> FIRING -> cooldown -> resolved and obeys maxPerHour";{
      t0:2026.12.24D12:00:00.000000000;
      rls:.watch.eng.normRules (
        `id`kind`tier`persistSec`cooldownSec`action`limit!(`a1;`threshold;`tier1;10j;60j;`hk_run;80f);
        `id`kind`tier`persistSec`cooldownSec`limit!(`a2;`threshold;`tier2;0j;60j;5f)
        );
      sts:.watch.eng.initStates rls;
      mBr:`a1`a2!(`breached`value`detail!(1b;90f;"high");`breached`value`detail!(1b;10f;"spike"));
      / At t0: a1 is PENDING (persistSec=10), a2 FIRES (cap=1 -> budget now full!)
      e1:.watch.eng.evalRules[rls;sts;mBr;t0;`maxPerHour`alertTimes!(1j;0#0np)];
      / At t0+15s with cap=2: a1 crosses persistSec and FIRES with runHeal=1b; a2 suppressed by cooldown
      e2:.watch.eng.evalRules[rls;e1`states;mBr;t0+0D00:00:15;`maxPerHour`alertTimes!(2j;e1`alertTimes)];
      / At t0+20s with cap=2: both in cooldown -> 0 new alerts
      e3:.watch.eng.evalRules[rls;e2`states;mBr;t0+0D00:00:20;`maxPerHour`alertTimes!(2j;e2`alertTimes)];
      / At t0+25s: both recover -> emit resolved events
      mOk:`a1`a2!(`breached`value`detail!(0b;10f;"ok");`breached`value`detail!(0b;0f;"ok"));
      e4:.watch.eng.evalRules[rls;e3`states;mOk;t0+0D00:00:25;`maxPerHour`alertTimes!(2j;e3`alertTimes)];
      / Test packet writing
      pkt:.watch.eng.buildPacket[first e2`dispatches;first rls;enlist[`env]!enlist "admin"];
      pf:.watch.eng.writePacket[.wt1.tmp,"/packets";pkt];
      (`PENDING=first exec status from e1[`states] where id=`a1) and
      (`FIRING=first exec status from e1[`states] where id=`a2) and
      (enlist[`a2]~e1[`alerts]`id) and
      (enlist[`a1]~e2[`alerts]`id) and (1b=first e2[`dispatches]`runHeal) and
      (0=count e3`alerts) and
      (2=count select from e4[`alerts] where event=`resolved) and
      (0<count pf) and ((hsym `$pf)~key hsym `$pf)
      }]
    .qtx.nil
    ]

  .qtx.testCase[`watchPluginInitEvalAndHandlers;"test .watch.init, local table & custom checks, handlers, ack/silence, hopen, loop, and emit"][
    .qtx.shouldTrue[`0;"watch plugin loads rulesFile, runs threshold/rowCount/staleTable/custom checks, dispatches handlers, and emits bus alerts";{
      wProc:first select from .wt1.process where luid=`admin.watch;
      .self.proc:wProc; .self.process:.wt1.process; .self.schema:.wt1.schema; .self.arg:.wt1.pArg;
      / Create a local table for threshold + rowCount + staleTable checks
      `wt1_tbl set ([]time:2#.z.P;sym:`s1`s2;val:50 95f);
      rFile:.wt1.tmp,"/watch_rules.json";
      (hsym `$rFile) 0: enlist "{\"rules\":[{\"id\":\"hi_val\",\"kind\":\"threshold\",\"tier\":\"tier2\",\"source\":\"local\",\"table\":\"wt1_tbl\",\"col\":\"val\",\"op\":\"gt\",\"limit\":90,\"persistSec\":0,\"cooldownSec\":60,\"handler\":\"rec\"},{\"id\":\"cnt_chk\",\"kind\":\"rowCount\",\"tier\":\"tier2\",\"source\":\"local\",\"table\":\"wt1_tbl\",\"op\":\"ge\",\"limit\":2,\"persistSec\":0,\"cooldownSec\":60},{\"id\":\"cust_chk\",\"kind\":\"custom\",\"tier\":\"tier1\",\"source\":\"local\",\"checkFn\":\"myChk\",\"action\":\"myHeal\",\"limit\":1,\"persistSec\":0,\"cooldownSec\":60}]}";
      wProc[`arg;`watch;`rulesFile]:rFile;
      .watch.registerCheck[`myChk;{[r;now] `breached`value`detail!(1b;2f;"custom breached")}];
      .watch.registerHandler[`rec;{[d;pkt] .wt1.fired,:d`id}];
      .watch.registerHandler[`myHeal;{[d;pkt] .wt1.fired,:`healed}];
      .bt.action[`.watch.init] `process`proc0`schema!(.wt1.process;wProc;.wt1.schema);
      / Test hopen callbacks
      .bt.action[`.watch.onTickUp] enlist[`result]!enlist enlist `uid`hdl!(.watch.uids`tick;88i);
      .bt.action[`.watch.onRdbUp] enlist[`result]!enlist enlist `uid`hdl!(.watch.uids`rdb;87i);
      upOk:(88i=.watch.con`tick) and 87i=.watch.con`rdb;
      .bt.action[`.watch.onPc] enlist[`zw]!enlist 88i;
      .bt.action[`.watch.onPc] enlist[`zw]!enlist 87i;
      pcOk:(null .watch.con`tick) and null .watch.con`rdb;
      / Run loop (triggers evalNow + auto-emits pendingAlerts via .watch.emit)
      .watch.pollInterval:00:00:05;
      .bt.action[`.watch.loop] ()!();
      .watch.pollInterval:00:00:00;
      rTbl:.watch.rules[];
      al:.watch.getAlerts 10;
      sm:.watch.status[];
      ak:.watch.ack `hi_val;
      sl:.watch.silence[`cnt_chk;5j];
      sl0:.watch.silence[`cnt_chk;0j];
      upOk and pcOk and (3=count rTbl) and (3=count al) and
      (`hi_val in .wt1.fired) and (`healed in .wt1.fired) and
      (0=count .watch.pendingAlerts) and (3=sm`firing) and
      (1b~ak`ok) and (1b~sl`ok) and (1b~sl0`ok)
      }]
    .qtx.shouldTrue[`1;"clock=`utc evaluates UTC-stamped staleTable and rowCount accurately against .z.p";{
      / Seed a UTC-stamped table (.z.p) with one fresh sym (`u_ok) and one stale sym (`u_old)
      `wt1_tbl set ([]time:(.z.p - 0D00:00:02;.z.p - 0D00:05:00);sym:`u_ok`u_old;val:1 2f);
      rFresh:first .watch.eng.normRules enlist `id`kind`source`table`sym`clock`op`limit!(`u1;`staleTable;`local;`wt1_tbl;`u_ok;`utc;`gt;60f);
      rStale:first .watch.eng.normRules enlist `id`kind`source`table`sym`clock`op`limit!(`u2;`staleTable;`local;`wt1_tbl;`u_old;`utc;`gt;60f);
      rCnt:first .watch.eng.normRules enlist `id`kind`source`table`sym`clock`op`limit`windowSec!(`u3;`rowCount;`local;`wt1_tbl;`u_ok;`utc;`ge;1f;30j);
      m1:.watch.evalMetric[rFresh;.z.P];
      m2:.watch.evalMetric[rStale;.z.P];
      m3:.watch.evalMetric[rCnt;.z.P];
      (not m1`breached) and (m1[`value] < 60f) and
      (m2`breached) and (m2[`value] >= 290f) and
      (m3`breached) and (1f=m3`value)
      }]
    .qtx.shouldTrue[`2;"rowCount supports whereCol/whereIn and excludeSym filters";{
      `wt1_tbl set ([]time:3#.z.P;sym:`agy_health`hkex_etl`qa_daily;status:`FAILED`FAILED`OK);
      rFilt:first .watch.eng.normRules enlist `id`kind`source`table`whereCol`whereIn`excludeSym`op`limit`windowSec!(
        `sf1;`rowCount;`local;`wt1_tbl;`status;`FAILED`TIMEOUT;enlist `agy_health;`ge;1f;300j);
      rExclOnly:first .watch.eng.normRules enlist `id`kind`source`table`whereCol`whereIn`excludeSym`op`limit`windowSec!(
        `sf2;`rowCount;`local;`wt1_tbl;`status;`FAILED`TIMEOUT;`agy_health`hkex_etl;`ge;1f;300j);
      m1:.watch.evalMetric[rFilt;.z.P];
      m2:.watch.evalMetric[rExclOnly;.z.P];
      (m1`breached) and (1f=m1`value) and (not m2`breached) and (0f=m2`value)
      }]
    .qtx.nil
    ]
  .qtx.nil;
