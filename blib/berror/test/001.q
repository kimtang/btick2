
.qtx.testSuiter[`berror1;`repo`root`lib`file!`btick2`blib`berror`001;"test berror server/client incremental error polling, seq monotonicity, and upd delivery"]
  .qtx.before[{
    .bert.savedSelfProc:$[`proc in key `.self;.self.proc;(::)];
    .bert.savedUpd:$[`upd in key `.;get `upd;(::)];
    .self.proc:enlist[`uid]!enlist `err_proc1;
    lr:.import.module`berror;
    .import.module`berror.server;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.berror.checkError~/:{[a] @[{x 0};a;`]} each arg;
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.berror.bcheckError~/:{[a] @[{x 0};a;`]} each arg;
    .bt.remove `.bert.boom;
    $[(::)~.bert.savedSelfProc;delete proc from `.self;.self.proc:.bert.savedSelfProc];
    $[(::)~.bert.savedUpd;@[system;"x . `upd";{()}];`upd set .bert.savedUpd];
    delete bert from `.;
    }]
  .qtx.testCase[`berrorCore;"server/client error detection, -0W quiet-tick guard, and upd delivery"][
    .qtx.shouldTrue[`0;"berror and server loaded cleanly";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"server checkError captures new error once and does not reset seq to -0W on quiet tick";{
      .bert.got:();
      `upd set {[t;d] .bert.got,:enlist (t;d)};
      .berror.seq:max 0,exec seq from .bt.history where not null seq;
      / quiet tick with no new errors must NOT reset .berror.seq to -0W
      .bt.action[`.berror.checkError] ()!();
      seqAfterQuiet:.berror.seq;
      / trigger a failing behaviour
      .bt.add[`;`.bert.boom]{'berror_test_boom};
      .bt.action[`.bert.boom] ()!();
      .bt.action[`.berror.checkError] ()!();
      cnt1:count .bert.got;
      / second checkError must not re-send already reported error
      .bt.action[`.berror.checkError] ()!();
      cnt2:count .bert.got;
      (seqAfterQuiet>=0) and (1=cnt1) and (1=cnt2) and (`berror~.bert.got[0;0]) and
      (`berror_test_boom in (.bert.got[0;1])`error) and
      (`time`uid`action`mode`stime`etime`seq`eseq`result`arg`error~cols .bert.got[0;1]) and
      (99h=type .berror.summary[])
      }]
    .qtx.shouldTrue[`2;"client bcheckError packages new errors for bus.sendTweet";{
      .import.module`berror.client;
      .berror.seq:max 0,exec seq from .bt.history where not null seq;
      .bt.action[`.bert.boom] ()!();
      r:.bt.action[`.berror.bcheckError] ()!();
      (`.berror.receiveError~r`topic) and (0<count r`payload) and (`err_proc1~first r[`payload]`uid) and
      (`time`uid`action`mode`stime`etime`seq`eseq`result`arg`error~cols r`payload)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
