
.qtx.testSuiter[`util1;`repo`lib`file!`btick2`util`001;"test util parsers, nested dict merge, CLI arg parser, seeds, guids, paths, and temp folders"]
  .qtx.before[{
    .utlt.savedTrace:.bt.showTrace;
    .utlt.savedSeed:system"S";
    .bt.md[`loadResult] .import.module`util
    }]
  .qtx.after[{
    .bt.showTrace:.utlt.savedTrace;
    system"S ",string .utlt.savedSeed;
    delete utlt from `.;
    }]
  .qtx.testCase[`loadAndTrace;"module load and output trace helpers"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"setOutputTrace and summary";{
      .util.setOutputTrace `demo;
      (`demo~.util.summary[]) and `demo~.util.setOutputTrace 123
      }]
    .qtx.nil
    ]
  .qtx.testCase[`qsqlParsers;"parsec, parseb, parsea, parseda"][
    .qtx.shouldTrue[`0;"parsec parses where clause and empty/non-string";{
      (0<count .util.parsec "not null a, b=`h") and (()~.util.parsec "") and (()~.util.parsec " ") and (42~.util.parsec 42)
      }]
    .qtx.shouldTrue[`1;"parseb parses by clause and empty/non-string";{
      (99h=type .util.parseb "a, tmp:b=`h") and (1b~.util.parseb "") and (0b~.util.parseb 0b)
      }]
    .qtx.shouldTrue[`2;"parsea parses select cols and empty/non-string";{
      (99h=type .util.parsea "a, tmp:b=`h") and ((()!())~.util.parsea "") and (`x~.util.parsea `x)
      }]
    .qtx.shouldTrue[`3;"parseda parses delete cols and empty/non-string";{
      (`a`b~.util.parseda "a, b") and ((()!())~.util.parseda "") and (`a~.util.parseda `a)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`dictTreeMerge;"ctable, ctablen, stable, cdict, deepMerge including empty dicts"][
    .qtx.shouldTrue[`0;"ctable/cdict round-trip on nested dict";{
      d:`a`b`c!(1;2;`x`y!(10;`z!20));
      d~.util.cdict .util.ctable d
      }]
    .qtx.shouldEq[`1;"ctablen depth 1 stops at level 1";2;{count .util.ctablen[1] `a`b!(1;`c`d!2 3)}]
    .qtx.shouldTrue[`2;"stable builds dot-joined symbols";{
      t:.util.stable `a`b!(1;`c`d!2 3);
      `a`b.c`b.d~t`sym
      }]
    .qtx.shouldTrue[`3;"empty dict safety in ctable, ctablen, stable, cdict";{
      (0=count .util.ctable ()!()) and (0=count .util.ctablen[2] ()!()) and
      (0=count .util.stable ()!()) and ((()!())~.util.cdict .util.ctable ()!())
      }]
    .qtx.shouldTrue[`4;"deepMerge merges nested dicts and handles empty sides";{
      default:`a`b`c!(1;2;`a`b`c!(6;`a`b`c!5 6 7;8));
      arg:`b`c!(2;`a`b`c!(6;`b`c!6 7;18));
      m:.util.deepMerge[default] arg;
      (1~m`a) and (2~m`b) and (18~m[`c]`c) and (5~m[`c;`b]`a) and
      ((`x`y!1 2)~.util.deepMerge[()!();`x`y!1 2]) and
      ((`x`y!1 2)~.util.deepMerge[`x`y!1 2;()!()]) and
      ((()!())~.util.deepMerge[()!();()!()])
      }]
    .qtx.nil
    ]
  .qtx.testCase[`argParser;"CLI argument parser posArg0/optArg0/arg"][
    .qtx.shouldEq[`0;"parses mixed positional and optional args";`pos1`pos2`opt0`opt1!(`arg0;2f;`opt0;`opt1);{
      .util.arg
       .util.posArg0[`pos1;`;`nopos1]
       .util.posArg0[`pos2;"F";3.0]
       .util.optArg0[`opt0;`;`noOpt0]
       .util.optArg0[`opt1;`;`noOpt1]
       ("arg0";"-opt0";"opt0";"2.0";"-opt1";"opt1")
      }]
    .qtx.shouldEq[`1;"empty args returns defaults";`p1`o1!(`defP;99);{
      .util.arg .util.posArg0[`p1;`;`defP] .util.optArg0[`o1;"J";99] ()
      }]
    .qtx.shouldEq[`2;"extra positional args do not throw length error";`p1`o1!(`first;10);{
      .util.arg .util.posArg0[`p1;`;`defP] .util.optArg0[`o1;"J";10] ("first";"extra1";"extra2")
      }]
    .qtx.nil
    ]
  .qtx.testCase[`seedsGuidsPaths;"randomSeed, setSeed, guid/sguid, genTmpFolder, pcmd, rpath/spath, pwd, sleep"][
    .qtx.shouldTrue[`0;"setSeed, randomSeed, setRandomSeed";{
      s1:.util.setSeed 12345;
      s2:.util.randomSeed[];
      s3:.util.randomSeed `reset;
      s4:.util.setRandomSeed 777;
      (12345i~s1) and (12345i~s2) and (not s3~12345i) and 777i~s4
      }]
    .qtx.shouldTrue[`1;"guid, guid0, sguid, sguid0";{
      (3=count .util.guid 3) and (-2h=type .util.guid0[]) and
      (4=count .util.sguid 4) and (-11h=type .util.sguid0[])
      }]
    .qtx.shouldTrue[`2;"genTmpFolder is unique across rapid calls and honors custom uid";{
      f1:.util.genTmpFolder[];
      f2:.util.genTmpFolder[];
      f3:.util.genTmpFolder .bt.md[`uid] "myuid";
      (not f1[`uid]~f2`uid) and ("myuid"~f3`uid) and (f3[`path] like "*/myuid")
      }]
    .qtx.shouldTrue[`3;"pcmd parses all forms and trims a1/a2";{
      r1:.util.pcmd "str ";
      r2:.util.pcmd "str || a1 ";
      r3:.util.pcmd "str || a1 ~~  a2";
      r4:.util.pcmd "str ~~ a2";
      (`~r1`a1) and (`a1~r2`a1) and (`a1~r3`a1) and (`a2~r3`a2) and (`a2~r4`a2)
      }]
    .qtx.shouldTrue[`4;"rpath and spath handle symbols, lists, and strings";{
      (`foo~.util.rpath `:foo) and (`foo`bar~.util.rpath `:foo`:bar) and ("foo"~.util.rpath ":foo") and
      (`:foo~.util.spath `foo) and (`:foo`:bar~.util.spath `foo`:bar) and (":foo"~.util.spath "foo")
      }]
    .qtx.shouldTrue[`5;"pwd returns current dir symbol and sleep 0 is a no-op";{
      .util.sleep 0;
      p:.util.pwd[];
      (-11h=type p) and (string[p]~.self.getCwd[]) and all "wlm" in key .util.sleep0
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
