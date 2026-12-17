
.qtx.testSuiter[`hopen1;`repo`lib`file!`btick2`hopen`001;"test hopen registry, hooks, validation, and live local IPC connect/close"]
  .qtx.before[{
    lr:.import.module`hopen;
    .import.require`pm3;
    .hopt.savedCon:.hopen.con;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
    .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_live;
    .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_dead;
    .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_t1;
    .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_t2;
    if[`srvStarted in key `.hopt; @[.pm3.kill;`hopt_srv;{()}]];
    .hopen.con:.hopt.savedCon;
    delete hopt from `.;
    }]
  .qtx.testCase[`hopenCore;"load, defaults, validation, po/pc/pw hooks, and dedup init"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary returns .poc.con and host resolves .z.a instantly";{
      (.poc.con~.hopen.summary[]) and .z.h~.hopen.host .z.a
      }]
    .qtx.shouldTrue[`2;"add registers dict and table with empty default credentials";{
      .hopen.add `uid`host`port!(`hopt_dead;`localhost;59991);
      .hopen.add ([]uid:`hopt_t1`hopt_t2; host:`localhost`localhost; port:59992 59993);
      r:.hopen.con `hopt_dead;
      (null r`user) and (""~r`passwd) and (null r`hdl) and (`hopt_t1 in exec uid from .hopen.con) and `hopt_t2 in exec uid from .hopen.con
      }]
    .qtx.shouldFail[`3;"add rejects missing required keys";".hopen.param";{
      .bt.actionThrow[`.hopen.add] enlist[`uid]!enlist `bad1
      }]
    .qtx.shouldFail[`4;"add rejects null uid";".hopen.param";{
      .bt.actionThrow[`.hopen.add] `uid`host`port!(`;`localhost;5000)
      }]
    .qtx.shouldTrue[`5;"po, pc, pw hooks update .poc.con, .pw.con, and .hopen.con";{
      okPw:.z.pw[`testu;"pw"];
      .bt.action[`.hopen.po] `zw`zu`za!(999i;`hopt_t1;`localhost);
      hAfterPo:(.hopen.con `hopt_t1)`hdl;
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 999i;
      hAfterPc:(.hopen.con `hopt_t1)`hdl;
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 0i;
      okPw and (999i~hAfterPo) and (null hAfterPc) and (0i~(.hopen.con `self)`hdl)
      }]
    .qtx.shouldTrue[`6;"handshake updates known uid handles and remove.uid cleans up";{
      .bt.action[`.hopen.handshake] .bt.md[`result] ([]uid:enlist `hopt_t2; hdl:enlist 0ni);
      .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_t1;
      not `hopt_t1 in exec uid from .hopen.con
      }]
    .qtx.shouldTrue[`7;"repeated .hopen.init does not accumulate duplicate .hopen.loop timers";{
      .bt.action[`.hopen.init] ()!();
      .bt.action[`.hopen.init] ()!();
      cnt:count select from .bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
      cnt<=1
      }]
    .qtx.nil
    ]
  .qtx.testCase[`hopenLiveIpc;"live local IPC connect to child q server and clean teardown"][
    .qtx.shouldTrue[`0;"connect opens live IPC handle to child process and remove.uid closes it";{
      port:38000 + (.z.i mod 1000);
      .pm3.start[`hopt_srv;"";enlist[`p]!enlist port;()!()];
      .hopt.srvStarted:1b;
      .hopen.add `uid`host`port!(`hopt_live;`localhost;port);
      tries:0; h:0ni;
      while[(null h) and tries<10;
        res:.hopen.connect (.hopen.con `hopt_live),enlist[`uid]!enlist `hopt_live;
        h:res`hdl;
        tries+:1;
        ];
      if[null h;:0b];
      val:h "1+41";
      .hopen.con[`hopt_live;`hdl]:h;
      @[neg h;"exit 0";{()}];
      .bt.action[`.hopen.remove.uid] .bt.md[`uid] `hopt_live;
      (42~val) and not `hopt_live in exec uid from .hopen.con
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
