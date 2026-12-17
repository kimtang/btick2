
.qtx.testSuiter[`doc1;`repo`lib`file!`btick2`doc`001;"test doc d) parser, multi-root path parsing, summary, and example"]
  .qtx.before[{
    .doct.savedLib:.doc.conLib;
    .doct.savedFunc:.doc.conFunc;
    }]
  .qtx.after[{
    .doc.conLib:.doct.savedLib;
    .doc.conFunc:.doct.savedFunc;
    delete doct from `.;
    }]
  .qtx.testCase[`parsePath;"multi-root qlib/blib and Windows/POSIX path parsing"][
    .qtx.shouldEq[`0;"parses qlib windows path";`repo`root`lib`file!(`btick2;`qlib;`doc;`doc.q);{
      .doc.parsePath ":",ssr[.self.btick2;"/";"\\"],"\\qlib\\doc\\doc.q"
      }]
    .qtx.shouldEq[`1;"parses blib posix path";`repo`root`lib`file!(`btick2;`blib;`tick;`tick.q);{
      .doc.parsePath .self.btick2,"/blib/tick/tick.q"
      }]
    .qtx.shouldEq[`2;"parses nested file path";`repo`root`lib`file!(`btick2;`qlib;`qtx;`$"test/001.q");{
      .doc.parsePath hsym `$.self.btick2,"/qlib/qtx/test/001.q"
      }]
    .qtx.shouldEq[`3;"handles unknown/empty paths gracefully";`repo`root`lib`file!````;{
      r1:.doc.parsePath `;
      r2:.doc.parsePath "/unrelated/path/foo.q";
      r3:.doc.parsePath 42;
      $[all (r1~r2; r2~r3); r1; `mismatch]
      }]
    .qtx.nil
    ]
  .qtx.testCase[`dHandler;"test .d.e, .d.e1, trailing spaces, CRLF, txt, lib, fnc, getPath"][
    .qtx.shouldEq[`0;"rspace handles empty string without stack overflow";"abc";{
      (""~.d.rspace "") and "abc"~.d.rspace "   abc";
      .d.rspace "   abc"
      }]
    .qtx.shouldTrue[`1;"d)lib registers qlib and blib entries with root column";{
      .d.e1[`$":",.self.btick2,"/blib/bus/bus.q"] "lib %btick2%/blib/bus/bus.q  \r\n Bus module desc\r\n q) .bus.ping[]";
      rec:.doc.conLib `btick2`blib`bus`bus.q;
      ("Bus module desc"~rec`description) and ("q) .bus.ping[]"~rec`example)
      }]
    .qtx.shouldTrue[`2;"d)lib malformed header falls back to fullPath";{
      .d.e1[`$":",.self.btick2,"/qlib/fake/fake.q"] "lib broken\n Fallback desc";
      "Fallback desc"~(.doc.conLib `btick2`qlib`fake`fake.q)`description
      }]
    .qtx.shouldTrue[`3;"d)fnc trims trailing spaces, parses CRLF, and stores body";{
      .doct.fn:{[a;b] a+b};
      .d.e1[`$":",.self.btick2,"/qlib/doct/doct.q"] ".doct.fn   \r\n Adds a and b\r\n q) .doct.fn[1;2]";
      rec:.doc.conFunc (`btick2;`qlib;`doct;`doct.q;`.doct.fn);
      ("Adds a and b"~rec`description) and ("q) .doct.fn[1;2]"~rec`example) and .doct.fn~rec`body
      }]
    .qtx.shouldTrue[`4;"d)txt is a safe no-op and .d.e works directly";{
      c0:count .doc.conLib;
      c1:count .doc.conFunc;
      .d.e "txt\n ignored text";
      (c0=count .doc.conLib) and c1=count .doc.conFunc
      }]
    .qtx.shouldTrue[`5;".d.getPath resolves lambda and projection";{
      p1:.d.getPath `.d.e1;
      .doct.proj:.d.e1[`:foo;];
      p2:.d.getPath `.doct.proj;
      p3:.d.getPath 123;
      (not null p1) and (p1~p2) and null p3
      }]
    .qtx.nil
    ]
  .qtx.testCase[`summaryAndExample;"test .doc.summary and .doc.example lookup modes"][
    .qtx.shouldTrue[`0;"summary [] and `lib return conLib; `fnc returns conFunc";{
      (.doc.summary[]~.doc.conLib) and (.doc.summary[`lib]~.doc.conLib) and .doc.summary[`fnc]~.doc.conFunc
      }]
    .qtx.shouldTrue[`1;"summary `qlib and `blib filter conLib by root";{
      .d.e1[`$":",.self.btick2,"/blib/bus/bus.q"] "lib %btick2%/blib/bus/bus.q\n Bus desc";
      qTbl:.doc.summary `qlib;
      bTbl:.doc.summary `blib;
      (all `qlib=exec root from qTbl) and (all `blib=exec root from bTbl) and `bus in exec lib from bTbl
      }]
    .qtx.shouldTrue[`2;"summary by fnc sym, lib sym, wildcard string, sym list, and fn value";{
      .doct.fn2:{[x;y] x*y};
      .d.e1[`$":",.self.btick2,"/qlib/doct/doct.q"] ".doct.fn2\n Multiplies x and y\n q) .doct.fn2[3;4]";
      rSym:.doc.summary `.doc.summary;
      rLib:.doc.summary `doc;
      rStr:.doc.summary ".doc.exam*";
      rLst:.doc.summary `.doc.summary`.doc.example;
      rVal:.doc.summary .doct.fn2;
      (99h=type rSym) and (`.doc.summary~rSym`fnc) and
      (98h=type rLib) and (2<=count rLib) and
      (99h=type rStr) and (`.doc.example~rStr`fnc) and
      (2=count rLst) and
      (99h=type rVal) and `.doct.fn2~rVal`fnc
      }]
    .qtx.shouldTrue[`3;"example returns string for single match and table for multi match";{
      ex1:.doc.example `.doc.summary;
      ex2:.doc.example .doct.fn2;
      ex3:.doc.example `doc;
      (10h=type ex1) and (ex1 like "*.doc.summary*") and
      (10h=type ex2) and (ex2 like "*.doct.fn2*") and
      (98h=type ex3)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
