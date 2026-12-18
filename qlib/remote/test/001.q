
.qtx.testSuiter[`remote1;`repo`lib`file!`btick2`remote`001;"test remote registry, sync/async/error queries, f) parser, toTbl, and call tracing"]
  .qtx.before[{
    lr:.import.module`remote;
    .remt.savedCon:.remote.con;
    .remt.savedHopen:.hopen.con;
    .remt.savedProc:.f.proc;
    .remt.savedRetry:.remote.retryCount;
    .remt.savedSleep:.remote.retrySleep;
    .remt.savedTraceCon:.remote.trace.con;
    .remt.savedTraceCon1:.remote.trace.con1;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .remote.con:.remt.savedCon;
    .hopen.con:.remt.savedHopen;
    .f.proc:.remt.savedProc;
    .remote.retryCount:.remt.savedRetry;
    .remote.retrySleep:.remt.savedSleep;
    .remote.trace.con:.remt.savedTraceCon;
    .remote.trace.con1:.remt.savedTraceCon1;
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
    delete remt from `.;
    }]
  .qtx.testCase[`remoteCore;"load, init, add, summary, self query/async, error handling, disconnected retry"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"init runs safely and add accepts dict and table";{
      .remote.init[];
      .remote.add `uid`port!(`remt_p1;59981);
      .remote.add ([]uid:enlist `remt_p2; port:enlist 59982);
      s1:.remote.summary `remt_p1;
      (1=count s1) and (`localhost~first s1`host) and `remt_p2 in (.remote.summary[])`uid
      }]
    .qtx.shouldEq[`2;"query, qthrow, and async execute on `self";42;{
      r:.remote.query[`self] "40+2";
      ra:.remote.async[`self] "1+1";
      (null r`error) and (42~r`result) and (null ra`error) and 42~.remote.qthrow[`self] "40+2"
      ; .remote.qthrow[`self] "40+2"
      }]
    .qtx.shouldTrue[`3;"query captures remote evaluation error and qthrow re-signals";{
      r:.remote.query[`self] "'remt_err";
      (`remt_err~r`error) and `remt_err~@[.remote.qthrow[`self];"'remt_err";{`$x}]
      }]
    .qtx.shouldFail[`4;"unknown proc throws proc_not_found";".remote.proc_not_found";{
      .remote.query[`does_not_exist_proc] "1+1"
      }]
    .qtx.shouldEq[`5;"unreachable proc returns proc_not_connected without long sleep";`.remote.proc_not_connected;{
      .remote.retryCount:1;
      .remote.retrySleep:0;
      (.remote.query[`remt_p1] "1+1")`error
      }]
    .qtx.shouldEq[`6;"remote.q, remote.a, f.q, f.e work on `self";6;{
      .f.proc:`self;
      r1:.remote.q "2*3";
      .remote.a "1+1";
      r2:.f.q "2*3";
      r3:.f.e "2*3";
      (6~r1) and (6~r2) and 6~r3
      ; r3
      }]
    .qtx.nil
    ]
  .qtx.testCase[`parsersAndTrace;"f.p, b.getArg, toTbl, and remote.trace duplicate/reset/summary"][
    .qtx.shouldTrue[`0;".f.p parses default, f/s modes, s:proc, and named target";{
      p1:.f.p "til 5";
      p2:.f.p "til 5 || f ~~ out";
      p3:.f.p "til 5 || s:remt_p1 ~~ out";
      p4:.f.p "til 5 || remt_p1 ~~ out";
      (`str~p1`a1) and (`fun~p2`a1) and (`out~p2[`a2]`assign) and
      (`remt_p1~p3[`a2]`proc) and (`remt_p1~p4[`a2]`proc)
      }]
    .qtx.shouldTrue[`1;".b.getArg and .remote.toTbl parse commands and fixed-width tables";{
      a:.b.getArg "echo %x% || `x!enlist 1 ~~ json";
      tbl:.remote.toTbl ("NAME   VAL";"foo    123";"bar    456");
      (`json~a`out) and (2=count tbl) and (`name`val~cols tbl) and (()~.remote.toTbl ())
      }]
    .qtx.shouldTrue[`2;".remote.trace wraps, logs calls, summarizes, and restores original function";{
      .remt.f:{[a;b] a+b};
      .remote.trace.con:0#.remote.trace.con;
      .remote.trace.con1:0#.remote.trace.con1;
      .remote.trace.duplicate `.remt.f;
      res:.remt.f[10;32];
      s:.remote.trace.summary .remote.trace.con;
      s1:.remote.trace.summary1 .remote.trace.con;
      .remote.trace.reset0[];
      (42~res) and (1=count .remote.trace.con) and (1=count s) and (1=count s1) and
      (100h=type .remt.f)
      }]
    .qtx.shouldTrue[`3;".remote.duplicate creates proxy and trace.init/trace/getCon0/getCon1/reduplicate/reset work on `self";{
      .f.proc:`self;
      .remt.add2:{[a;b] a+b};
      .remote.duplicate `.remt.add2;
      isProxy:104h=type .remt.add2;
      .remt.add2:{[a;b] a+b};
      .remote.trace.con:0#.remote.trace.con;
      .remote.trace.con1:0#.remote.trace.con1;
      .remote.trace.init `self;
      .remote.trace.trace[`self;`.remt.add2];
      r2:.remt.add2[7;8];
      gc0:.remote.trace.getCon0 `self;
      gc1:.remote.trace.getCon1 `self;
      .remote.trace.reduplicate[];
      .remote.trace.reset `self;
      isProxy and (15~r2) and (1<=count gc0) and (1<=count gc1) and 100h=type .remt.add2
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
