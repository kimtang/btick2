
.qtx.testSuiter[`heartbeat1;`repo`root`lib`file!`btick2`blib`heartbeat`001;"test heartbeat server/client emission, upd delivery, and dedup timer init"]
  .qtx.before[{
    .hbt.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .hbt.savedUpd:$[`upd in key `.;get `upd;(::)];
    .self.proc:enlist[`uid]!enlist `hb_proc1;
    lr:.import.module`heartbeat;
    .import.module`heartbeat.server;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.heartbeat.sendHeartbeat~/:{[a] @[{x 0};a;`]} each arg;
    $[(::)~.hbt.savedSelfProc;delete proc from `.self;.self.proc:.hbt.savedSelfProc];
    $[(::)~.hbt.savedUpd;@[system;"x . `upd";{()}];`upd set .hbt.savedUpd];
    delete hbt from `.;
    }]
  .qtx.testCase[`heartbeatCore;"server/client heartbeat emission, upd hook, and timer dedup"][
    .qtx.shouldTrue[`0;"heartbeat and server loaded cleanly";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"server sendHeartbeat triggers receiveHeartBeat and calls upd[`heartbeat]";{
      .hbt.received:();
      `upd set {[t;d] .hbt.received,:enlist (t;d)};
      .bt.action[`.heartbeat.init] ()!();
      .bt.action[`.heartbeat.init] ()!();
      tCnt:count select from .bt.tme where null runAt, fnc=`.bt.action, `.heartbeat.sendHeartbeat~/:{[a] @[{x 0};a;`]} each arg;
      .bt.action[`.heartbeat.sendHeartbeat] ()!();
      row:first .hbt.received[0;1];
      (tCnt<=1) and (1=count .hbt.received) and (`heartbeat~.hbt.received[0;0]) and
      (`hb_proc1~row`sym) and (("j"$.z.i)~row`pid) and (`used in key row) and
      (`time`sym`pid`used`heap`peak`wmax`mmap`mphy`syms`symw~key row) and
      (99h=type .heartbeat.summary[])
      }]
    .qtx.shouldTrue[`2;"client sendHeartbeat produces topic/payload for bus.sendTweet";{
      .import.module`heartbeat.client;
      .bt.action[`.heartbeat.init] ()!();
      r:.bt.action[`.heartbeat.sendHeartbeat] ()!();
      (`.heartbeat.receiveHeartBeat~r`topic) and (`hb_proc1~r[`payload]`sym) and ("j"$.z.i)~r[`payload]`pid
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
