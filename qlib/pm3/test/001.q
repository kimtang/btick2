
.qtx.testSuiter[`pm31;`repo`lib`file!`btick2`pm3`001;"test pm3 CLI formatting, Win/Linux parsers, and live spawn/list/kill lifecycle"]
  .qtx.before[{.bt.md[`loadResult] .import.module`pm3}]
  .qtx.after[{@[.pm3.kill;`pm3t_w1;{()}]}]
  .qtx.testCase[`pm3Core;"load, id, fmtArg/fmtArgs, and cross-platform output parsers"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"pm3.id initialized";{not null .pm3.id}]
    .qtx.shouldEq[`2;"fmtArg int without i suffix";"-mainPort 9000";{.pm3.fmtArg[`mainPort;9000i]}]
    .qtx.shouldEq[`3;"fmtArg symbol without backtick";"-id w1";{.pm3.fmtArg[`id;`w1]}]
    .qtx.shouldEq[`4;"fmtArgs empty returns empty string";"";{.pm3.fmtArgs `}]
    .qtx.shouldEq[`5;"fmtArgs multiple keys";"-a 1 -b foo";{.pm3.fmtArgs `a`b!(1;`foo)}]
    .qtx.shouldTrue[`6;"parseWinCsv parses CIM CSV and handles empty input";{
      t:.pm3.parseWinCsv ("\"ProcessId\",\"Name\",\"CommandLine\"";"\"1234\",\"q.exe\",\"q.exe script.q -id w1\"");
      (1=count t) and (1234~first t`pid) and (`q.exe~first t`name) and (0=count .pm3.parseWinCsv ())
      }]
    .qtx.shouldTrue[`7;"parsePs parses Linux ps output and skips blanks/malformed lines";{
      t:.pm3.parsePs ("";"  4321 q q script.q -id w1";"badline";" 99 bash bash -c hi");
      (2=count t) and (4321 99~t`pid) and (`q`bash~t`name) and (0=count .pm3.parsePs ())
      }]
    .qtx.nil
    ]
  .qtx.testCase[`pm3Live;"live spawn, summary discovery, and kill lifecycle"][
    .qtx.shouldTrue[`0;"spawned child appears in .pm3.summary and disappears after .pm3.kill";{
      port:38500 + (.z.i mod 500);
      .pm3.start[`pm3t_w1;"";enlist[`p]!enlist port;()!()];
      tries:0; found:0b;
      while[(not found) and tries<10;
        found:0<count select from .pm3.summary[`] where cmd like "*pm3t_w1*";
        if[not found;.util.sleep 1];
        tries+:1;
        ];
      .pm3.kill `pm3t_w1;
      gone:0=count select from .pm3.summary[`] where cmd like "*pm3t_w1*";
      found and gone
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
