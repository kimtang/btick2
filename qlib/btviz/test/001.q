
.qtx.testSuiter[`btviz1;`repo`root`lib`file!`btick2`qlib`btviz`001;"test qlib/btviz in-session extraction, history overlay, Mermaid rendering, plumbing filters, isolated inspectLibs, and plant choreography"]
  .qtx.before[{
    lr:.import.module`btviz;
    .bv.savedBeh:.bt.behaviours;
    .bv.savedRepo:.bt.repository;
    .bv.savedHist:.bt.history;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .bt.behaviours:.bv.savedBeh;
    .bt.repository:.bv.savedRepo;
    .bt.history:.bv.savedHist;
    delete bv from `.;
    }]
  .qtx.testCase[`btvizCore;"in-session extract, Mermaid encoding, plumbing filter, and history overlay"][
    .qtx.shouldTrue[`0;"btviz loads cleanly and summary lists public API";{[loadResult]
      (null loadResult`error) and all `extract`mermaid`inspectLibs`inspectPlant`plantChoreography`blibReport`plantReport in .btviz.summary[]
      }]
    .qtx.shouldTrue[`1;"extract + mermaid encodes roots, iff, delay loops, catch, bus topics, plumbing modes, and .bt.history overlay";{
      .bt.behaviours:2!flip`trigger`sym`dontcare!();
      .bt.repository:select from .bt.repository where null sym;
      .bt.clearHistory[];
      .bt.add[`;`.bvdemo.init]{[x] .bt.md[`v] x};
      .bt.addIff[`.bvdemo.step]{[v] v>0};
      .bt.addCatch[`.bvdemo.step]{[error] .bt.md[`err] error};
      .bt.add[`.bvdemo.init;`.bvdemo.step]{[v] if[v=99;'`boom]; `topic`payload!(`.bvdemo.out;v)};
      .bt.addDelay[`.bvdemo.loop]{`tipe`time!(`in;00:00:05)};
      .bt.add[`.bvdemo.init`.bvdemo.loop;`.bvdemo.loop]{};
      .bt.addOnlyBehaviour[`.bvdemo.step]`.bus.sendTweet;
      .bt.add[`.action.init;`.heartbeat.init]{};
      / Execute one successful run for .bt.history overlay
      .bt.action[`.bvdemo.init] enlist[`x]!enlist 1;
      g:.btviz.extract enlist[`withHistory]!enlist 1b;
      nStep:first select from g[`nodes] where sym=`.bvdemo.step;
      nLoop:first select from g[`nodes] where sym=`.bvdemo.loop;
      mmHide:.btviz.mermaid[g;`plumbing`dir!(`hide;`TD)];
      mmCompact:.btviz.mermaid[g;`plumbing`dir!(`compact;`TD)];
      mmShow:.btviz.mermaid[g;`plumbing`dir!(`show;`LR)];
      mmHist:.btviz.mermaid[g;`plumbing`withHistory!(`hide;1b)];
      (nStep`hasIff) and (nStep`hasCatch) and (`.bvdemo.out in nStep`emits) and (nLoop`hasDelay) and (1=nStep`execCnt) and
      (0<count ss[mmHide;"flowchart TD"]) and (0=count ss[mmHide;".heartbeat.init"]) and
      (0<count ss[mmHide;"loop (delay)"]) and (0<count ss[mmHide;".bvdemo.out"]) and
      (0<count ss[mmCompact;"subgraph plumbing"]) and (0<count ss[mmCompact;".heartbeat.init"]) and
      (0<count ss[mmShow;"flowchart LR"]) and (0<count ss[mmShow;".heartbeat.init"]) and
      (0<count ss[mmHist;"histOk"])
      }]
    .qtx.nil
    ]
  .qtx.testCase[`btvizIsolated;"isolated subprocess inspectLibs, inspectPlant, plantChoreography, and blibReport"][
    .qtx.shouldTrue[`0;"inspectLibs extracts tick.cdb and tick.replay cleanly in isolation without colliding";{
      gCdb:.btviz.inspectLibs[`bus.client`tick.cdb;()!()];
      gRep:.btviz.inspectLibs[`bus.client`tick.replay;()!()];
      cdbSyms:exec sym from gCdb`nodes;
      repSyms:exec sym from gRep`nodes;
      repTopics:distinct (raze exec emits from gRep`nodes),(exec topic from gRep`helperEmits);
      (`.tick.cdb.init in cdbSyms) and (`.cdb.reload in cdbSyms) and (`.hdb.reload in cdbSyms) and (not `.tick.replay.loop in cdbSyms) and
      (`.tick.replay.loop in repSyms) and (`.tick.send.cdb.reload in repSyms) and (`.cdb.reload in repTopics) and (`.hdb.reload in repTopics)
      }]
    .qtx.shouldTrue[`1;"inspectPlant + plantChoreography + plantReport on btick2/cdb links tick->replay->cdb/hdb and backfill->tick/rdb/replay/hdb";{
      pr:.btviz.inspectPlant[`repo`plant!(`btick2;`cdb);()!()];
      choreo:.btviz.plantChoreography[pr;()!()];
      rep:.btviz.plantReport[`repo`plant!(`btick2;`cdb);()!()];
      bRep:.btviz.blibReport enlist[`lib]!enlist `heartbeat;
      sRep:.btviz.blibReport enlist[`lib]!enlist `sched;
      procs:exec dispProc from pr`items;
      hdbRow:first select from pr[`items] where dispProc=`hdb;
      cdbRow:first select from pr[`items] where dispProc=`cdb;
      (all `bus`tick`rdb`replay`hdb`cdb`gw`backfill in procs) and (2=hdbRow`instCnt) and (2=cdbRow`instCnt) and
      (0<count ss[choreo;".cdb.reload"]) and (0<count ss[choreo;".hdb.reload"]) and
      (0<count ss[choreo;".tick.logFiles"]) and (0<count ss[choreo;".tick.eod"]) and
      (0<count ss[choreo;".tick.add.schema"]) and (0<count ss[choreo;".tick.alter.schema"]) and
      (0<count ss[rep;"Cross-Process Bus Choreography"]) and (0<count ss[bRep;".heartbeat"]) and
      (0<count ss[sRep;".sched.loop"]) and (0<count ss[sRep;".sched.event"])
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
