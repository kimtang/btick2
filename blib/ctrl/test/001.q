
.qtx.testSuiter[`ctrl1;`repo`root`lib`file!`btick2`blib`ctrl`001;"test blib/ctrl engine (tiers, DAG topo order, external norm, backoff, quarantine, persistence, reconcile) and ctrl plugin IPC API"]
  .qtx.before[{
    .ct1.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .ct1.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .ct1.savedSelfSchema:$[`schema in key `.self;.self.schema;(::)];
    .ct1.savedSelfArg:$[`arg in key `.self;.self.arg;(::)];
    .ct1.tmp:.self.normPath[.self.userTmp],"/ctrl_tmp_",string[.z.i],"_",string "j"$.z.P;
    .import.require`plant`os`ctrl;
    .ct1.jobj:`global`admin`dev!(
      `admin`dev!(`host.s`basePort!("localhost";"44100");`host.s`basePort!("localhost";"44200"));
      enlist[`process]!enlist `bus`tick`rdb`ctrl!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44101f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44102f);
        `lib`arg!("setPort,tick.sub";enlist[`setPort]!enlist enlist[`port.j]!enlist 44104f);
        `lib`arg!("setPort,bus.client,ctrl";`setPort`ctrl!(enlist[`port.j]!enlist 44107f;`pollInterval`startOnBoot!("00:00:00";0b)))
        );
      enlist[`process]!enlist `bus`tick`replay`rdb`cdb`hdb`gw`cep!(
        `lib`arg!("setPort,bus.server";enlist[`setPort]!enlist enlist[`port.j]!enlist 44201f);
        `lib`arg!("setPort,tick.stream";enlist[`setPort]!enlist enlist[`port.j]!enlist 44202f);
        `lib`arg!("setPort,tick.replay";enlist[`setPort]!enlist enlist[`port.j]!enlist 44203f);
        `lib`arg!("setPort,tick.sub";enlist[`setPort]!enlist enlist[`port.j]!enlist 44204f);
        `lib`arg!("setPort,tick.cdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 44205f);
        `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 44206f);
        `lib`arg!("setPort,tick.gw";enlist[`setPort]!enlist enlist[`port.j]!enlist 44207f);
        `lib`arg!("setPort,bus.client";enlist[`setPort]!enlist enlist[`port.j]!enlist 44208f)
        )
      );
    .ct1.pArg:`repo`plant`root`jobj!(`btick2;`ctrltest;`$.ct1.tmp;.ct1.jobj);
    .ct1.process:.plant.process .ct1.pArg;
    .ct1.schema:0!.plant.schema .ct1.pArg;
    .bt.md[`ok] 1b
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, ({[a] @[{x 0};a;`]} each arg) like ".ctrl.*";
    .os.hdel .ct1.tmp;
    $[(::)~.ct1.savedSelfProc;if[`proc in key `.self;delete proc from `.self];.self.proc:.ct1.savedSelfProc];
    $[(::)~.ct1.savedSelfProcess;if[`process in key `.self;delete process from `.self];.self.process:.ct1.savedSelfProcess];
    $[(::)~.ct1.savedSelfSchema;if[`schema in key `.self;delete schema from `.self];.self.schema:.ct1.savedSelfSchema];
    $[(::)~.ct1.savedSelfArg;if[`arg in key `.self;delete arg from `.self];.self.arg:.ct1.savedSelfArg];
    delete ct1 from `.;
    }]

  .qtx.testCase[`inferTierAndTopoOrder;"infer role tiers and produce valid dependency topological order"][
    .qtx.shouldTrue[`0;"role tiers and inferred DAG order respect admin -> bus -> tick -> replay/rdb/cdb/gw -> external";{
      ctrlProc:first select from .ct1.process where luid=`admin.ctrl;
      kdb:.ctrl.eng.fromPlant[.ct1.process;ctrlProc`uid;()!();1b];
      ext:.ctrl.eng.normExternal enlist `id`kind`env`dependsOn`startCmd!(`cex_feed;`feed;`dev;enlist `dev.tick;"echo feed");
      allP:.ctrl.eng.buildDeps kdb,ext;
      ord:.ctrl.eng.topoOrder allP;
      (count[ord]=count allP) and (`admin.bus=first ord) and
      ((ord?`dev.bus) < ord?`dev.tick) and ((ord?`dev.tick) < ord?`dev.rdb) and
      ((ord?`dev.replay) < ord?`dev.cdb) and ((ord?`dev.rdb) < ord?`dev.gw) and
      ((ord?`dev.tick) < ord?`cex_feed) and all `inferTier`topoOrder in .ctrl.eng.summary[]
      }]
    .qtx.shouldTrue[`1;"dependency cycle fallback returns all nodes without hanging";{
      p:.ctrl.eng.normExternal (`id`dependsOn!(`a;enlist `b);`id`dependsOn!(`b;enlist `a));
      cOrd:.ctrl.eng.topoOrder p;
      (2=count cOrd) and all `a`b in cOrd
      }]
    .qtx.nil
    ]

  .qtx.testCase[`normExternalAndOverrides;"normalize external registry formats and per-proc overrides"][
    .qtx.shouldTrue[`0;"dict, wrapper, and per-proc overrides normalize cleanly";{
      e1:.ctrl.eng.normExternal `cex_feed`oms_live!(`kind`startCmd`restartPolicy`healthClock!(`feed;"run_cex";`AUTO;`utc);`kind`startCmd`restartPolicy`healthClock!(`service;"run_oms";`ALERT_ONLY;`bogus));
      e2:.ctrl.eng.normExternal enlist[`external]!enlist enlist `id`kind`dependsOn`maxRestartsIn10m!(`f1;`feed;"dev.tick,admin.bus";3j);
      ctrlProc:first select from .ct1.process where luid=`admin.ctrl;
      ov:enlist[`dev.cep]!enlist `restartPolicy`maxRestartsIn10m`killOnStale`healthClock!(`ALERT_ONLY;2j;1b;`utc);
      kdb:.ctrl.eng.fromPlant[.ct1.process;ctrlProc`uid;ov;1b];
      cepRow:first select from kdb where id=`dev.cep;
      (2=count e1) and (`ALERT_ONLY=first exec restartPolicy from e1 where id=`oms_live) and
      (`utc=first exec healthClock from e1 where id=`cex_feed) and
      (`local=first exec healthClock from e1 where id=`oms_live) and
      (1=count e2) and (all `dev.tick`admin.bus in first e2`dependsOn) and (3j=first e2`maxRestartsIn10m) and
      (`ALERT_ONLY=cepRow`restartPolicy) and (2j=cepRow`maxRestartsIn10m) and (1b=cepRow`killOnStale) and (`utc=cepRow`healthClock)
      }]
    .qtx.nil
    ]

  .qtx.testCase[`reconcileDepsBackoffQuarantine;"enforce dependency gating, exponential backoff, crash-loop quarantine, and ALERT_ONLY safety"][
    .qtx.shouldTrue[`0;"reconcile enforces deps, backoff, quarantine, ALERT_ONLY, MAINT, and stale DEGRADED";{
      t0:2026.12.24D12:00:00.000000000;
      p:.ctrl.eng.normExternal (
        `id`kind`tier`dependsOn`desiredState`restartPolicy`maxRestartsIn10m!(`bus;`service;10j;0#`;`UP;`AUTO;3j);
        `id`kind`tier`dependsOn`desiredState`restartPolicy`maxRestartsIn10m!(`tick;`service;20j;enlist `bus;`UP;`AUTO;3j);
        `id`kind`tier`dependsOn`desiredState`restartPolicy`maxRestartsIn10m!(`live_exec;`service;30j;0#`;`UP;`ALERT_ONLY;3j);
        `id`kind`tier`dependsOn`desiredState`restartPolicy`maxRestartsIn10m!(`maint_svc;`service;40j;0#`;`MAINT;`AUTO;3j)
        );
      cfg:`backoffSec`crashWindowSec!(5 15 60j;600j);
      r1:.ctrl.eng.reconcile[p;t0;cfg];
      r2:.ctrl.eng.reconcile[r1`procs;t0+0D00:00:02;cfg];
      r3:.ctrl.eng.reconcile[r2`procs;t0+0D00:00:06;cfg];
      r4:.ctrl.eng.reconcile[r3`procs;t0+0D00:00:22;cfg];
      r5:.ctrl.eng.reconcile[r4`procs;t0+0D00:01:25;cfg];
      pAlive:update alive:1b, status:`UP from r5[`procs] where id=`bus;
      r6:.ctrl.eng.reconcile[pAlive;t0+0D00:02:00;cfg];
      pStale:update alive:1b, stale:1b, staleSec:120j from r6[`procs] where id=`tick;
      r7:.ctrl.eng.reconcile[pStale;t0+0D00:02:10;cfg];
      (enlist[`bus]~exec id from r1[`actions] where action=`start) and
      (`WAITING_DEP=first exec status from r1[`procs] where id=`tick) and
      (`ALERT_DOWN=first exec status from r1[`procs] where id=`live_exec) and
      (`MAINT=first exec status from r1[`procs] where id=`maint_svc) and
      (0=count r2`actions) and
      (enlist[`bus]~r3[`actions]`id) and
      (enlist[`bus]~r4[`actions]`id) and
      (0=count r5`actions) and (`CRASH_LOOP=first exec status from r5[`procs] where id=`bus) and
      (enlist[`tick]~r6[`actions]`id) and
      (`DEGRADED=first exec status from r7[`procs] where id=`tick) and (0=count r7`actions)
      }]
    .qtx.nil
    ]

  .qtx.testCase[`statePersistenceAndBootAdopt;"persist MAINT/DOWN/CRASH_LOOP across ctrl restarts and adopt running procs"][
    .qtx.shouldTrue[`0;"saveState, loadState, and applyBootState preserve MAINT/DOWN/CRASH_LOOP and adopt running targets";{
      sf:.ct1.tmp,"/state.dat";
      p:.ctrl.eng.normExternal (
        `id`kind`desiredState!(`a;`service;`MAINT);
        `id`kind`desiredState!(`b;`service;`DOWN);
        `id`kind`desiredState!(`c;`service;`UP)
        );
      p:update status:`CRASH_LOOP, restarts:5j from p where id=`c;
      okS:.ctrl.eng.saveState[sf;p];
      ld:.ctrl.eng.loadState sf;
      fresh:.ctrl.eng.normExternal (
        `id`kind`desiredState!(`a;`service;`UP);
        `id`kind`desiredState!(`b;`service;`UP);
        `id`kind`desiredState!(`c;`service;`UP);
        `id`kind`desiredState!(`d;`service;`DOWN)
        );
      fresh:update alive:1b from fresh where id=`d;
      merged:.ctrl.eng.applyBootState[fresh;ld;1b];
      okS and (3=count ld) and
      (`MAINT=first exec desiredState from merged where id=`a) and
      (`DOWN=first exec desiredState from merged where id=`b) and
      (`CRASH_LOOP=first exec status from merged where id=`c) and
      (`UP=first exec desiredState from merged where id=`d)
      }]
    .qtx.nil
    ]

  .qtx.testCase[`ctrlPluginInitAndApi;"test .ctrl.init, .ctrl.maint, .ctrl.unquarantine, .ctrl.status, .ctrl.getEvents, and .ctrl.reloadExternal"][
    .qtx.shouldTrue[`0;"init loads externalFile, excludes self, toggles maint/unquarantine, and emits events";{
      ctrlProc:first select from .ct1.process where luid=`admin.ctrl;
      .self.proc:ctrlProc; .self.process:.ct1.process; .self.schema:.ct1.schema; .self.arg:.ct1.pArg;
      extJsonPath:.ct1.tmp,"/ext_ctrl.json";
      (hsym `$extJsonPath) 0: enlist "{\"external\":[{\"id\":\"dummy_feed\",\"kind\":\"feed\",\"env\":\"dev\",\"dependsOn\":\"dev.tick\",\"desiredState\":\"DOWN\",\"restartPolicy\":\"ALERT_ONLY\",\"startCmd\":\"echo hi\"}]}";
      ctrlProc[`arg;`ctrl;`externalFile]:extJsonPath;
      ctrlProc[`arg;`ctrl;`stateFile]:.ct1.tmp,"/ctrl_state.dat";
      .bt.action[`.ctrl.init] `process`proc0`schema!(.ct1.process;ctrlProc;.ct1.schema);
      st:.ctrl.status[];
      m1:.ctrl.maint[`dev.rdb;1b];
      m0:.ctrl.maint[`dev.rdb;0b];
      .ctrl.procs:update status:`CRASH_LOOP, crashTimes:enlist 3#.z.P from .ctrl.procs where id=`dummy_feed;
      uq:.ctrl.unquarantine `dummy_feed;
      evs:.ctrl.getEvents 5;
      sm:.ctrl.summary[];
      re:.ctrl.reloadExternal[];
      (`dummy_feed in st`id) and (not `admin.ctrl in st`id) and
      (1b~m1`ok) and (`MAINT=m1`desiredState) and
      (1b~m0`ok) and (`UP=m0`desiredState) and
      (1b~uq`ok) and (`DOWN=uq`status) and
      (3<=count evs) and (sm[`total]=count st) and (`dummy_feed in re`id)
      }]
    .qtx.shouldTrue[`1;"hopen callbacks, readPidFile, stop/unknown guards, loop, and emit work cleanly";{
      pf:.ct1.tmp,"/test.pid";
      (hsym `$pf) 0: enlist "12345";
      pidOk:12345i=.ctrl.readPidFile pf;
      .bt.action[`.ctrl.onTickUp] enlist[`result]!enlist enlist `uid`hdl!(.ctrl.uids`tick;99i);
      .bt.action[`.ctrl.onRdbUp] enlist[`result]!enlist enlist `uid`hdl!(.ctrl.uids`rdb;98i);
      upOk:(99i=.ctrl.con`tick) and 98i=.ctrl.con`rdb;
      .bt.action[`.ctrl.onPc] enlist[`zw]!enlist 99i;
      .bt.action[`.ctrl.onPc] enlist[`zw]!enlist 98i;
      pcOk:(null .ctrl.con`tick) and null .ctrl.con`rdb;
      st0:.ctrl.stop `dummy_feed;
      unk:.ctrl.start `no_such_target;
      / Run one passive loop pass (drains pendingEvents via .ctrl.emit automatically)
      .ctrl.procs:update desiredState:`DOWN from .ctrl.procs;
      .ctrl.pollInterval:00:00:05;
      .bt.action[`.ctrl.loop] ()!();
      .ctrl.pollInterval:00:00:00;
      pidOk and upOk and pcOk and (1b~st0`ok) and (0b~unk`ok) and (1<=.ctrl.pollCnt) and (0=count .ctrl.pendingEvents)
      }]
    .qtx.shouldTrue[`2;"probeAlive handles procMatch fallback without Q-SQL comma type error";{
      ext0:.ctrl.eng.normExternal enlist `id`kind`env`pidFile`procMatch!(`missing_ext;`scheduled;`research;.ct1.tmp,"/nope.pid";"nonexistent_proc_xyz.exe");
      pr0:.ctrl.probeAlive ext0;
      (1=count pr0) and (0b=first pr0`alive) and null first pr0`pid
      }]
    .qtx.nil
    ]
  .qtx.nil;
