
.qtx.testSuiter[`tp1;`repo`lib`file!`btick2`tp`001;"test lightweight tp subscriptions, filtering, disconnect cleanup, and live spawn/pub/sub/stop"]
  .qtx.before[{
    lr:.import.module`tp;
    .tpt.savedCon:.tp.con;
    .tpt.savedUpd:$[`upd in key `.;get `upd;(::)];
    .tpt.srv:()!();
    .tp.clear[];
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    if[0<count .tpt.srv;@[.tp.stop;.tpt.srv;{()}]];
    if[`subHdl in key `.tpt;@[hclose;.tpt.subHdl;{()}]];
    .tp.con:.tpt.savedCon;
    $[(::)~.tpt.savedUpd;@[system;"x . `upd";{()}];`upd set .tpt.savedUpd];
    delete tpt from `.;
    }]
  .qtx.testCase[`tpUnit;"load, sub/unsub, filter, empty pub, and pc cleanup"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldEq[`1;"pub with zero subscribers returns 0 safely";0j;{.tp.pub[`trade;([]sym:`a`b;px:1 2f)]}]
    .qtx.shouldTrue[`2;"filter enforces sym list and passes through wildcard or non-table";{
      tbl:([]sym:`AAPL`MSFT`GOOG;px:1 2 3f);
      f1:.tp.filter[tbl;`AAPL`GOOG];
      f2:.tp.filter[tbl;`];
      f3:.tp.filter[`a`b!1 2;`AAPL];
      (`AAPL`GOOG~f1`sym) and (tbl~f2) and (`a`b!1 2)~f3
      }]
    .qtx.shouldTrue[`3;"sub, summary, unsub, and .hopen.pc disconnect cleanup";{
      .tp.clear[];
      .tp.sub[101i;`trade;`AAPL];
      .tp.sub[102i;`quote;`];
      c1:count .tp.summary[];
      .tp.unsub[101i;`trade];
      c2:count .tp.summary[];
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 102i;
      c3:count .tp.summary[];
      (2=c1) and (1=c2) and 0=c3
      }]
    .qtx.nil
    ]
  .qtx.testCase[`tpLive;"live local spawn -> subscribe -> publish filtered -> receive -> stop"][
    .qtx.shouldTrue[`0;"spawned TP delivers symbol-filtered updates to live subscriber and stops cleanly";{
      port:39000 + (.z.i mod 500);
      .tpt.srv:.tp.spawn port;
      h:.tpt.srv`hdl;
      if[null h;:0b];
      .tpt.got:();
      `upd set {[t;d] .tpt.got,:enlist (t;d)};
      / open second handle for subscriber so we can test pub from h -> received on subHdl
      subH:hopen `$.bt.print[":localhost:%0"] enlist string port;
      .tpt.subHdl:subH;
      subH (".u.sub";`trade;enlist `AAPL);
      cnt:h (".tp.pub";`trade;([]sym:`AAPL`GOOG;px:150 2800f));
      / flush async message back from TP via sync ping on subH
      subH "1";
      @[hclose;subH;{()}];
      .tpt.subHdl:0ni;
      .tp.stop .tpt.srv;
      .tpt.srv:()!();
      (1j~cnt) and (1=count .tpt.got) and (`trade~.tpt.got[0;0]) and (enlist[`AAPL]~.tpt.got[0;1]`sym)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
