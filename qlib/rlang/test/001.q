
.qtx.testSuiter[`rlang1;`repo`lib`file!`btick2`rlang`001;"test rlang pure-q converters/parsers and live R evaluation when available"]
  .qtx.before[{.bt.md[`loadResult] .import.module`rlang}]
  .qtx.testCase[`rlangPure;"load guard, env summary, .rlang.con parser, and .rlang.rget/.rlang.t0 converters"][
    .qtx.shouldTrue[`0;"file loads cleanly whether or not R runtime is present";{[loadResult]
      null loadResult`error
      }]
    .qtx.shouldTrue[`1;"summary returns PATH and R_HOME table";{
      s:.rlang.summary[];
      (98h=type s) and all `env`val in cols s
      }]
    .qtx.shouldEq[`2;".rlang.con extracts backtick-prefixed kdb symbols from R code";`tbl`vec;{
      .rlang.con "summary(`tbl) + mean(`vec) + sum(`tbl)"
      }]
    .qtx.shouldTrue[`3;".rlang.rget converts Date, factor, noquote, names, data.frame, table, knitr_kable";{
      d:.rlang.rget (enlist[`class]!enlist "Date"; 10957+100);
      fac:.rlang.rget (`class`levels!("factor";("aa";"bb")); 1 2 1);
      nq:.rlang.rget (enlist[`class]!enlist "noquote"; "hello");
      nm:.rlang.rget (enlist[`names]!enlist ("xx";"yy"); (10;20));
      df:.rlang.rget (`class`names!("data.frame";("c1";"c2")); (1 2;3 4));
      kb:.rlang.rget (enlist[`class]!enlist "knitr_kable"; ("row1";"row2"));
      tb:.rlang.rget (`class`dimnames!("table";(();enlist ("k1";"k2"))); 3 5);
      (2000.04.10~d) and (`aa`bb`aa~fac) and ("hello"~nq) and ((`xx`yy!10 20)~nm) and
      (([]c1:1 2;c2:3 4)~df) and (("/\nrow1\nrow2\n\\")~kb) and (`k1`k2~tb`val)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`rlangLive;"live R runtime evaluation (skips cleanly if R unavailable)"][
    .qtx.shouldTrue[`0;"basic R eval, dot, at1, and sdot0 work when R is available";{
      if[not .rlang.available;.qtx.skipNow "R runtime unavailable"];
      r1:"r" "1 + 2";
      r2:.rlang.at1["sum"; 1 2 3 4];
      .rlang.sdot0[`qtx_r_tmp;"Sys.Date";()];
      r3:"r" "exists('qtx_r_tmp')";
      "r" "rm(qtx_r_tmp)";
      (3f~first r1) and (10~"j"$first r2) and 1b~"b"$first r3
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
