
.qtx.testSuiter[`bus2;`repo`root`lib`file!`btick2`blib`bus`002;"live multi-process bus.server <-> bus.client IPC routing test"]
  .qtx.before[{
    .import.require`pm3`hopen;
    .bus2t.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .bus2t.savedSelfProcess:$[`process in key `.self;.self.process;(::)];
    .bus2t.savedHopen:.hopen.con;
    .bus2t.tmp:.self.normPath[.self.userTmp],"/bus2t_",string[.z.i],"_",string "j"$.z.P;
    .bus2t.srvStarted:0b;
    .bus2t.hdl:0ni;
    .bt.md[`loadResult] .import.module`bus.client
    }]
  .qtx.after[{
    if[not null .bus2t.hdl;@[neg .bus2t.hdl;"exit 0";{()}];@[hclose;.bus2t.hdl;{()}]];
    if[.bus2t.srvStarted;@[.pm3.kill;`bus2_srv;{()}]];
    .os.hdel .bus2t.tmp;
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.bus.loop~/:{[a] @[{x 0};a;`]} each arg;
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
    $[(::)~.bus2t.savedSelfProc;delete proc from `.self;.self.proc:.bus2t.savedSelfProc];
    $[(::)~.bus2t.savedSelfProcess;delete process from `.self;.self.process:.bus2t.savedSelfProcess];
    .hopen.con:.bus2t.savedHopen;
    delete bus2t from `.;
    }]
  .qtx.testCase[`busLiveIpc;"live client <-> server handshake and tweet fan-out"][
    .qtx.shouldTrue[`0;"client connects, handshakes, and server routes tweet back across IPC";{
      port:41600 + (.z.i mod 400);
      srvScript:.bus2t.tmp,"/srv.q";
      (hsym `$srvScript) 0: (
        ".self.mode:`proc;";
        "\\l qlib.q";
        ".import.require`bus.server;";
        "p:([]uid:`u.srv`u.c1`u.c2;host:`localhost`localhost`localhost;port:(",string[port],";0;0);env:`e1`e1`e1;lib:(`bus.server`setPort;`bus.client`setPort;`bus.client`setPort));";
        ".bt.action[`.bus.server.init] `process`proc0!(p;p 0);"
        );
      .pm3.start[`bus2_srv;srvScript;enlist[`p]!enlist port;()!()];
      .bus2t.srvStarted:1b;
      hp:`$.bt.print[":localhost:%0"] enlist string port;
      tries:0; h:0ni;
      while[(null h) and tries<20; h:@[hopen;(hp;500);0ni]; tries+:1];
      if[null h;:0b];
      .bus2t.hdl:h;
      / open second subscriber handle to receive routed tweet
      h2:hopen hp;
      .bus2t.got:();
      .bt.add[`;`.bus2t.topic]{[payload] .bus2t.got,:payload};
      h2 (".bt.action";`.bus.server.con.handshake;`uid0`topic!(`u.c2;enlist `.bus2t.topic));
      h (".bt.action";`.bus.server.con.handshake;`uid0`topic!(`u.c1;enlist `.bus2t.other));
      / client c1 sends bulk tweet -> server routes it to subscriber c2
      h (".bt.action";`.bus.receiveBulk;.bt.md[`tcon] ([]topic:enlist `.bus2t.topic; payload:enlist 999));
      / sync ping on h2 flushes async message back from server
      h2 "1";
      @[hclose;h2;{()}];
      .bt.remove `.bus2t.topic;
      enlist[999]~.bus2t.got
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
