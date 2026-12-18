
.qtx.testSuiter[`qtx1;`repo`lib`file!`btick2`qtx`001;"test qtx core framework"]
  .qtx.before[{
    `row`tmp!({[res;id] first select from res where auid=id};.util.genTmpFolder[])
    }]
  .qtx.after[{[tmp]
    if[not ()~key hsym `$tmp`path;.os.hdel tmp`path];
    }]

  .qtx.testCase[`assertions;"assertion modes: shouldTrue, shouldEq, shouldFail, should, skip"][
    .qtx.shouldTrue[`0;"shouldTrue pass, fail, wrong_type, error";{[row]
      s:.qtx.testSuite0[`s_t;`repo`lib`file!`btick2`qtx`inner;"inner"]
        .qtx.testCase[`c;"c"][
          .qtx.shouldTrue[`p;"p";{1b}]
          .qtx.shouldTrue[`f;"f";{0b}]
          .qtx.shouldTrue[`w;"w";{42}]
          .qtx.shouldTrue[`e;"e";{'`boom}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (1b;`pass;`) ~ (row[r;`s_t.c.p])`pass`status`error;
        (0b;`fail;`) ~ (row[r;`s_t.c.f])`pass`status`error;
        (0b;`error;`wrong_type) ~ (row[r;`s_t.c.w])`pass`status`error;
        (0b;`error;`boom) ~ (row[r;`s_t.c.e])`pass`status`error
        )
      }]
    .qtx.shouldTrue[`1;"shouldEq pass, fail, error";{[row]
      s:.qtx.testSuite0[`s_eq;`repo`lib`file!`btick2`qtx`inner;"inner"]
        .qtx.argument[enlist[`x]!enlist 41]
        .qtx.testCase[`c;"c"][
          .qtx.shouldEq[`p;"p";42;{[x] x+1}]
          .qtx.shouldEq[`f;"f";99;{[x] x+1}]
          .qtx.shouldEq[`e;"e";42;{'`boom}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (1b;`pass;`;42) ~ (row[r;`s_eq.c.p])`pass`status`error`result;
        (0b;`fail;`;42) ~ (row[r;`s_eq.c.f])`pass`status`error`result;
        (0b;`error;`boom) ~ (row[r;`s_eq.c.e])`pass`status`error
        )
      }]
    .qtx.shouldTrue[`2;"shouldFail exact, wildcard, any, wrong, no-throw";{[row]
      s:.qtx.testSuite0[`s_f;`repo`lib`file!`btick2`qtx`inner;"inner"]
        .qtx.testCase[`c;"c"][
          .qtx.shouldFail[`exact;"exact";`e1;{'`e1}]
          .qtx.shouldFail[`wild;"wild";"err_*";{'`err_42}]
          .qtx.shouldFail[`anyErr;"any";`;{'`anything}]
          .qtx.shouldFail[`wrong;"wrong";`e1;{'`e2}]
          .qtx.shouldFail[`noErr;"noErr";`e1;{1b}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (1b;`pass) ~ (row[r;`s_f.c.exact])`pass`status;
        (1b;`pass) ~ (row[r;`s_f.c.wild])`pass`status;
        (1b;`pass) ~ (row[r;`s_f.c.anyErr])`pass`status;
        (0b;`fail) ~ (row[r;`s_f.c.wrong])`pass`status;
        (0b;`fail) ~ (row[r;`s_f.c.noErr])`pass`status
        )
      }]
    .qtx.shouldTrue[`3;"should with .qtx.out propagation and validation";{[row]
      s:.qtx.testSuite0[`s_sh;`repo`lib`file!`btick2`qtx`inner;"inner"]
        .qtx.argument[`a`b!1 2]
        .qtx.testCase[`c;"c"][
          .qtx.should[`ok;"ok";{.qtx.out[`a`d!10 4;1b]}]
          .qtx.shouldEq[`chk1;"chk1";14;{[a;d] a+d}]
          .qtx.should[`ng;"ng";{.qtx.out[`d!99;0b]}]
          .qtx.shouldEq[`chk2;"chk2";4;{[d] d}]
          .qtx.should[`bad1;"bad1";{123}]
          .qtx.should[`bad2;"bad2";{([k:1 2]v:3 4)}]
          .qtx.should[`bad3;"bad3";{`foo`bar!1 2}]
          .qtx.should[`bad4;"bad4";{.qtx.out[()!();`notbool]}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (1b;`pass) ~ (row[r;`s_sh.c.ok])`pass`status;
        (1b;`pass) ~ (row[r;`s_sh.c.chk1])`pass`status;
        (0b;`fail) ~ (row[r;`s_sh.c.ng])`pass`status;
        (1b;`pass) ~ (row[r;`s_sh.c.chk2])`pass`status;
        (0b;`error;`wrong_type) ~ (row[r;`s_sh.c.bad1])`pass`status`error;
        (0b;`error;`wrong_type) ~ (row[r;`s_sh.c.bad2])`pass`status`error;
        (0b;`error;`wrong_type) ~ (row[r;`s_sh.c.bad3])`pass`status`error;
        (0b;`error;`wrong_type) ~ (row[r;`s_sh.c.bad4])`pass`status`error
        )
      }]
    .qtx.shouldTrue[`4;"static .qtx.skip and runtime .qtx.skipNow";{[row]
      s:.qtx.testSuite0[`s_sk;`repo`lib`file!`btick2`qtx`inner;"inner"]
        .qtx.testCase[`c;"c"][
          .qtx.skip[`s0;"reason0"]
          .qtx.shouldTrue[`s1;"s1";{.qtx.skipNow"reason1"}]
          .qtx.shouldEq[`s2;"s2";1;{.qtx.skipNow`reason2}]
          .qtx.shouldFail[`s3;"s3";`x;{.qtx.skipNow"reason3"}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (0b;`skip;`;"reason0") ~ (row[r;`s_sk.c.s0])`pass`status`error`result;
        (0b;`skip;`;"reason1") ~ (row[r;`s_sk.c.s1])`pass`status`error`result;
        (0b;`skip;`;"reason2") ~ (row[r;`s_sk.c.s2])`pass`status`error`result;
        (0b;`skip;`;"reason3") ~ (row[r;`s_sk.c.s3])`pass`status`error`result
        )
      }]
    .qtx.nil
    ]

  .qtx.testCase[`hooks_args;"lifecycle hooks and scoped argument overrides"][
    .qtx.shouldTrue[`0;"before overrides argument and sibling testCases stay isolated";{[row]
      s:.qtx.testSuite0[`s_hk;`repo`lib`file!`btick2`qtx`inner;"hooks"]
        .qtx.argument[`a`b!1 2]
        .qtx.before[{`b`s!20 100}]
        .qtx.testCase[`c1;"c1"][
          .qtx.argument[`a`only1!10 5]
          .qtx.before[{.bt.md[`a]11}]
          .qtx.shouldEq[`0;"merged";136;{[a;b;s;only1] a+b+s+only1}]
          .qtx.nil]
        .qtx.testCase[`c2;"c2"][
          .qtx.shouldEq[`0;"isolated from c1";21;{[a;b] a+b}]
          .qtx.shouldTrue[`1;"only1 not leaked";{[allData] not `only1 in key allData}]
          .qtx.nil]
        .qtx.after[{.bt.md[`done]1b}]
        .qtx.nil;
      r:.qtx.execute0 s;
      all (
        (1b;`pass) ~ (row[r;`s_hk.before])`pass`status;
        (1b;`pass) ~ (row[r;`s_hk.c1.0])`pass`status;
        (1b;`pass) ~ (row[r;`s_hk.c2.0])`pass`status;
        (1b;`pass) ~ (row[r;`s_hk.c2.1])`pass`status;
        (1b;`pass) ~ (row[r;`s_hk.after])`pass`status
        )
      }]
    .qtx.shouldTrue[`1;"interactive debug helpers steps, runBefore, runStep, and runAfter step cleanly";{
      .qtxdbg.clean:0b;
      .qtx.testSuite[`s_dbg;`repo`lib`file!`btick2`qtx`inner;"dbg"]
        .qtx.argument[enlist[`a]!enlist 10]
        .qtx.before[{enlist[`b]!enlist 32}]
        .qtx.after[{.qtxdbg.clean:1b}]
        .qtx.testCase[`tc;"tc"][
          .qtx.shouldTrue[`0;"sum";{[a;b] 42=a+b}]
          .qtx.nil] .qtx.nil;
      st:.qtx.steps `s_dbg;
      arg:.qtx.runBefore `s_dbg;
      stepRes:.qtx.runStep `s_dbg.tc.0;
      .qtx.runAfter `s_dbg;
      delete from `.qtx.con where uid=`s_dbg;
      okClean:.qtxdbg.clean;
      delete qtxdbg from `.;
      (1=count st) and (`s_dbg.tc.0~first st`auid) and (32~arg`b) and (1b~stepRes) and okClean and not `s_dbg in key .qtx.dbgArg
      }]
    .qtx.nil
    ]

  .qtx.testCase[`shouldData_tc;"shouldData single-file -8!/-9!, updateData gate, corrupt protection"][
    .qtx.shouldTrue[`0;"missing fails cleanly, updateData writes single file, match/mismatch/corrupt";{[row;tmp]
      oldUpd:.qtx.updateData;
      gfile:.bt.print["%path%/sd/snap"] tmp;
      payload:`tbl`expr!(([]s:`a`b;v:(1 2;3 4 5));parse "select sum x from t");
      sOk:.qtx.testSuite0[`s_d1;`repo`lib`file!`btick2`qtx`inner;"sd"]
        .qtx.argument[.bt.md[`p] payload]
        .qtx.testCase[`c;"c"][.qtx.shouldData[`0;"sd";gfile;{[p] p}] .qtx.nil] .qtx.nil;
      sBad:.qtx.testSuite0[`s_d2;`repo`lib`file!`btick2`qtx`inner;"sd2"]
        .qtx.testCase[`c;"c"][.qtx.shouldData[`0;"sd2";gfile;{999}] .qtx.nil] .qtx.nil;
      res:@[{[row;tmp;gfile;sOk;sBad;dummy]
        .qtx.updateData:0b;
        rMiss:row[.qtx.execute0 sOk;`s_d1.c.0];
        noFile:() ~ key hsym `$gfile;
        .qtx.updateData:1b;
        rUpd:row[.qtx.execute0 sOk;`s_d1.c.0];
        oneFile:(enlist `snap) ~ key `$.bt.print[":%path%/sd"] tmp;
        .qtx.updateData:0b;
        rMatch:row[.qtx.execute0 sOk;`s_d1.c.0];
        rDiff:row[.qtx.execute0 sBad;`s_d2.c.0];
        (hsym `$gfile) 1: 0xdeadbeef;
        rCorrupt:row[.qtx.execute0 sOk;`s_d1.c.0];
        all (
          (0b;`fail;`missing_data) ~ rMiss`pass`status`error;
          noFile;
          (1b;`pass;`) ~ rUpd`pass`status`error;
          oneFile;
          (1b;`pass;`) ~ rMatch`pass`status`error;
          (0b;`fail;`) ~ rDiff`pass`status`error;
          (0b;`error) ~ rCorrupt`pass`status
          )
        }[row;tmp;gfile;sOk;sBad];::;{[e] -2 .bt.print["shouldData_tc err: %0"] enlist e;0b}];
      .qtx.updateData:oldUpd;
      res
      }]
    .qtx.nil
    ]

  .qtx.testCase[`loader_reports;"loadErrors, autoRun, rsummary0, shortReport, failures0, putArg"][
    .qtx.shouldTrue[`0;"module0 captures load errors without crashing";{[tmp]
      saved:.qtx.loadErrors;
      .qtx.loadErrors:0#.qtx.loadErrors;
      badFile:.bt.print["%path%/bad_load.q"] tmp;
      (hsym `$badFile) 0: enlist "1 + `bad";
      .qtx.module0 enlist `repo`lib`file`fullPath!(`btick2;`qtx;`bad;`$badFile);
      ok:(1=count .qtx.loadErrors) and `type=first .qtx.loadErrors`error;
      .qtx.loadErrors:saved;
      ok
      }]
    .qtx.shouldTrue[`1;"autoRun controls testSuiter execution";{
      sCon:.qtx.con; sRes:.qtx.res; sAuto:.qtx.autoRun;
      .qtx.con:0#.qtx.con; .qtx.res:0#.qtx.res;
      .qtx.autoRun:0b;
      .qtx.testSuiter[`tmpAuto0;`repo`lib`file!`btick2`qtx`inner;"off"]
        .qtx.testCase[`c;"c"][.qtx.shouldTrue[`0;"ok";{1b}] .qtx.nil] .qtx.nil;
      ok0:(1=count .qtx.con) and 0=count .qtx.res;
      .qtx.autoRun:1b;
      .qtx.testSuiter[`tmpAuto1;`repo`lib`file!`btick2`qtx`inner;"on"]
        .qtx.testCase[`c;"c"][.qtx.shouldTrue[`0;"ok";{1b}] .qtx.nil] .qtx.nil;
      ok1:1=count .qtx.res;
      .qtx.con:sCon; .qtx.res:sRes; .qtx.autoRun:sAuto;
      ok0 and ok1
      }]
    .qtx.shouldTrue[`2;"rsummary0, failures0, empty execute0, shortReport ratio";{
      s:.qtx.testSuite0[`s_rep;`repo`lib`file!`btick2`qtx`inner;"rep"]
        .qtx.testCase[`c;"c"][
          .qtx.shouldEq[`0;"ok";2;{1+1}]
          .qtx.shouldEq[`1;"bad";3;{1+1}]
          .qtx.skip[`2;"sk"]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      sm:first 0!.qtx.rsummary0 r lj 1!s;
      fl:.qtx.failures0[r;s];
      emptyOk:(0=count .qtx.execute0 0#s) and 0=count .qtx.rsummary0 0#r;
      all (
        emptyOk;
        3 = sm`cnt;
        1 = sm`pass;
        1 = sm`fail;
        1 = sm`skip;
        0.5 = sm`pass_ratio;
        1 = count fl;
        `s_rep.c.1 = first fl`auid;
        3 = first fl`expected;
        2 = first fl`result
        )
      }]
    .qtx.shouldTrue[`3;"putArg sets variables from dict and handles niladic body safely";{
      sRes:.qtx.res;
      s:.qtx.testSuite0[`s_pa;`repo`lib`file!`btick2`qtx`inner;"pa"]
        .qtx.argument[enlist[`qtxTmpVar]!enlist 777]
        .qtx.testCase[`c;"c"][
          .qtx.shouldTrue[`0;"with arg";{[qtxTmpVar] qtxTmpVar=777}]
          .qtx.shouldTrue[`1;"niladic";{1b}]
          .qtx.nil] .qtx.nil;
      .qtx.res:.qtx.execute0 s;
      if[`qtxTmpVar in key `.;delete qtxTmpVar from `.];
      .qtx.putArg `s_pa.c.0;
      ok1:777 ~ @[value;`qtxTmpVar;0];
      ok2:@[{.qtx.putArg `s_pa.c.1;1b};::;{0b}];
      if[`qtxTmpVar in key `.;delete qtxTmpVar from `.];
      .qtx.res:sRes;
      ok1 and ok2
      }]
    .qtx.shouldTrue[`4;"failing before hook is reported in failures0 with mode=hook";{
      s:.qtx.testSuite0[`s_bh;`repo`lib`file!`btick2`qtx`inner;"bh"]
        .qtx.before[{'`hookboom}]
        .qtx.testCase[`c;"c"][.qtx.shouldTrue[`0;"ok";{1b}] .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      fl:.qtx.failures0[r;s];
      (1=count fl) and (`s_bh.before=first fl`auid) and (`hook=first fl`mode) and (`hookboom=first fl`error)
      }]
    .qtx.shouldTrue[`5;"reset, roots, summary, module, rsummary, shortReport, failures work end-to-end";{
      sCon:.qtx.con; sRes:.qtx.res; sErr:.qtx.loadErrors;
      .qtx.reset[];
      okReset:(0=count .qtx.con) and (0=count .qtx.res) and 0=count .qtx.loadErrors;
      okRoots:`qlib in .qtx.roots[];
      smAll:.qtx.summary "repo=`btick2,lib=`qtx";
      okSum:(1<=count smAll) and all `btick2=smAll`repo;
      s:.qtx.testSuite[`s_sr;`repo`lib`file!`btick2`qtx`inner;"sr"]
        .qtx.testCase[`c;"c"][
          .qtx.shouldEq[`0;"ok";2;{1+1}]
          .qtx.shouldEq[`1;"ng";9;{1+1}]
          .qtx.skip[`2;"sk"]
          .qtx.nil] .qtx.nil;
      .qtx.execute s;
      rs:.qtx.rsummary[];
      sr:first .qtx.shortReport[];
      fl:.qtx.failures[];
      okRep:all (
        1=count rs;
        3=sr`cnt;
        1=sr`pass;
        1=sr`fail;
        1=sr`skip;
        0.5=sr`ratio;
        1=count fl
        );
      .qtx.con:sCon; .qtx.res:sRes; .qtx.loadErrors:sErr;
      okReset and okRoots and okSum and okRep
      }]
    .qtx.nil
    ]

  .qtx.testCase[`coverage_tc;"hybrid function and behaviour coverage tracking"][
    .qtx.shouldTrue[`0;"tracks namespace functions, projections, .bt behaviours, and restores originals";{
      .import.require`qtx.coverage;
      .qtxcovdemo.add1:{[a] a+1};
      .qtxcovdemo.mul:{[a;b] a*b};
      .qtxcovdemo.by10:.qtxcovdemo.mul[10];
      .qtxcovdemo.never:{[x] x};
      .bt.add[`;`.qtxcovdemo.hitAct]{[v] .bt.md[`out] v*2};
      .bt.add[`;`.qtxcovdemo.missAct]{};
      s:.qtx.testSuite0[`s_cov;`repo`lib`file!`btick2`qtxcovdemo`inner;"cov"]
        .qtx.testCase[`c;"c"][
          .qtx.shouldEq[`0;"add1";5;{.qtxcovdemo.add1 4}]
          .qtx.shouldEq[`1;"mul";6;{.qtxcovdemo.mul[2;3]}]
          .qtx.shouldEq[`2;"by10";70;{.qtxcovdemo.by10 7}]
          .qtx.shouldEq[`3;"act";16;{(.bt.action[`.qtxcovdemo.hitAct] .bt.md[`v]8)`out}]
          .qtx.nil] .qtx.nil;
      sRes:.qtx.res;
      rc:.qtx.cov.run[`qtxcovdemo;s];
      .qtx.res:sRes;
      row:first rc`coverage;
      ok:all (
        all rc[`res]`pass;
        4 = row`fn_total;
        3 = row`fn_hit;
        75f = row`fn_pct;
        2 = row`bt_total;
        1 = row`bt_hit;
        50f = row`bt_pct;
        all `.qtxcovdemo.never`.qtxcovdemo.missAct in row`uncovered;
        not (.Q.s1 .qtxcovdemo.add1) like "*.qtx.cov.hit*";
        not `.qtxcovdemo.add1 in key .qtx.cov.orig
        );
      .bt.remove`.qtxcovdemo.hitAct;
      .bt.remove`.qtxcovdemo.missAct;
      delete qtxcovdemo from `.;
      ok
      }]
    .qtx.nil
    ]

  .qtx.testCase[`guards_pool;"empty testCase guard, cwd restoration, and pool helpers"][
    .qtx.shouldTrue[`0;"empty testCase does not crash and non-empty sibling still runs";{
      sEmpty:.qtx.testSuite0[`s_emp;`repo`lib`file!`btick2`qtx`inner;"empty"]
        .qtx.testCase[`c0;"empty"][.qtx.nil]
        .qtx.nil;
      sMix:.qtx.testSuite0[`s_mix;`repo`lib`file!`btick2`qtx`inner;"mix"]
        .qtx.testCase[`c0;"empty"][.qtx.nil]
        .qtx.testCase[`c1;"nonempty"][.qtx.shouldEq[`0;"ok";2;{1+1}] .qtx.nil]
        .qtx.nil;
      rMix:.qtx.execute0 sMix;
      (0=count sEmpty) and (1=count rMix) and all rMix`pass
      }]
    .qtx.shouldTrue[`1;"execute1 restores working directory after a suite changes cwd";{[tmp]
      origCwd:.qtx.getCwd[];
      subDir:.bt.print["%path%/cwd_sub"] tmp;
      (`$.bt.print[":%0/.keep"] enlist subDir) 1: 0x;
      s:.qtx.testSuite0[`s_cwd;`repo`lib`file!`btick2`qtx`inner;"cwd"]
        .qtx.argument[.bt.md[`subDir] subDir]
        .qtx.testCase[`c;"c"][
          .qtx.shouldTrue[`0;"cd into subDir";{[subDir] .qtx.setCwd subDir; 1b}]
          .qtx.nil] .qtx.nil;
      r:.qtx.execute0 s;
      afterCwd:.qtx.getCwd[];
      (all r`pass) and origCwd ~ afterCwd
      }]
    .qtx.shouldTrue[`2;"pool.filterCon and pool.execFile execute temp test file and restore cwd";{[tmp]
      .import.require`qtx.pool;
      sCon:.qtx.con; sRes:.qtx.res; sErr:.qtx.loadErrors; sAuto:.qtx.autoRun; sUpd:.qtx.updateData;
      origCwd:.qtx.getCwd[];
      subDir:.bt.print["%path%/pool_sub"] tmp;
      (`$.bt.print[":%0/.keep"] enlist subDir) 1: 0x;
      tf:.bt.print["%path%/pool_t.q"] tmp;
      (`$.bt.print[":%0"] enlist tf) 0: (
        ".qtx.testSuiter[`pt1;`repo`lib`file`tag!`btick2`qtx`pt`unit;\"pt\"]";
        "  .qtx.testCase[`c;\"c\"][";
        "    .qtx.shouldEq[`0;\"ok\";4;{2+2}]";
        .bt.print["    .qtx.shouldTrue[`1;\"cd\";{.qtx.setCwd \"%0\";1b}]"] enlist ssr[subDir;"\\";"/"];
        "    .qtx.nil] .qtx.nil;"
        );
      row:`repo`root`lib`file`fullPath!(`btick2;`qlib;`qtx;`pt;`$tf);
      out:.qtx.pool.execFile `row`tag`auid`updateData`coverage!(row;enlist`unit;enlist`all;0b;0b);
      afterCwd:.qtx.getCwd[];
      filt0:.qtx.pool.filterCon[.qtx.con;enlist`integration;enlist`all];
      filt1:.qtx.pool.filterCon[.qtx.con;enlist`unit;enlist`pt1.c.0];
      .qtx.con:sCon; .qtx.res:sRes; .qtx.loadErrors:sErr; .qtx.autoRun:sAuto; .qtx.updateData:sUpd;
      all (
        out`ok;
        0=count out`failures;
        0=count out`loadErrors;
        origCwd ~ afterCwd;
        0=count filt0;
        1=count filt1
        )
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
