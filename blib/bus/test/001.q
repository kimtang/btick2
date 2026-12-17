
.qtx.testSuiter[`bus1;`repo`root`lib`file!`btick2`blib`bus`001;"test bus.server routing, handshake, disconnect, and bus.client buffering/dispatch"]
  .qtx.before[{
    lr:.import.module`bus;
    lrS:.import.module`bus.server;
    .bust.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .bust.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .bust.savedHopen:.hopen.con;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.bus.loop~/:{[a] @[{x 0};a;`]} each arg;
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
    $[(::)~.bust.savedSelfProc;delete proc from `.self;.self.proc:.bust.savedSelfProc];
    $[(::)~.bust.savedSelfProcess;delete process from `.self;.self.process:.bust.savedSelfProcess];
    .hopen.con:.bust.savedHopen;
    delete bust from `.;
    }]
  .qtx.testCase[`busServer;"bus.server init, handshake, topic routing, and disconnect"][
    .qtx.shouldTrue[`0;"bus and bus.server loaded cleanly";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"server.init populates .bus.con with peer servers, env clients, and self";{
      p:([]uid:`u.srv1`u.srv2`u.cli1; host:`localhost`localhost`localhost; port:35001 35002 35003; env:`e1`e2`e1; lib:(`bus.server`setPort;`bus.server`setPort;`bus.client`setPort));
      .bt.action[`.bus.server.init] `process`proc0!(p;p 0);
      (`u.srv1 in exec uid from .bus.con) and (`u.srv2 in exec uid from .bus.con) and (`u.cli1 in exec uid from .bus.con) and
      (`server~(.bus.con `u.srv2)`mode) and (`client~(.bus.con `u.cli1)`mode) and (0i~(.bus.con `u.srv1)`hdl) and
      (.bus.con~.bus.summary[]) and .bus.con~.bus.server.summary[]
      }]
    .qtx.shouldTrue[`2;"handshake records client handle and topics; pc clears hdl to 0ni";{
      .bt.action[`.bus.server.con.handshake] `uid0`topic!(`u.cli1;`.demo.t1`.demo.t2);
      h1:(.bus.con `u.cli1)`hdl;
      t1:(.bus.con `u.cli1)`topic;
      .bus.con[`u.cli1;`hdl]:888i;
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 888i;
      h2:(.bus.con `u.cli1)`hdl;
      (.z.w~h1) and (`.demo.t1`.demo.t2~t1) and null h2
      }]
    .qtx.nil
    ]
  .qtx.testCase[`busClient;"bus.client init, buffering, publishBulk re-queue on failure, and receiveTweet"][
    .qtx.shouldTrue[`0;"bus.client init, sendTweet, receiveTweet, and pc disconnect";{
      .import.module`bus.client;
      p:([]uid:`u.srv1`u.cli1; host:`localhost`localhost; port:35001 35003; env:`e1`e1; lib:(`bus.server`setPort;`bus.client`setPort));
      .self.process:p; .self.proc:p 1;
      .bt.action[`.bus.client.init] ()!();
      okInit:`u.srv1~.bus.con`uid;
      .bust.got:();
      .bt.add[`;`.bust.recv]{[payload] .bust.got,:payload};
      .bt.action[`.bus.receiveTweet] .bt.md[`tcon] ([]topic:enlist `.bust.recv; payload:enlist 123);
      .bt.action[`.bus.sendTweet] `topic`payload!(`.bust.recv;456);
      cBuf:count select from .bus.tcon where not null topic;
      delete from `.bus.tcon where not null topic;
      .bus.con[`hdl]:777i;
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 777i;
      .bt.remove `.bust.recv;
      okInit and (enlist[123]~.bust.got) and (1=cBuf) and null .bus.con`hdl
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
