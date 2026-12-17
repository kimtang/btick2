
.qtx.testSuiter[`conem1;`repo`lib`file!`btick2`conem`001;"test conem OS dispatch, Windows/Linux parsers, fallback, and blankScreen"]
  .qtx.before[{.bt.md[`loadResult] .import.module`conem}]
  .qtx.testCase[`conemCore;"dispatch, parsers, fallback, and blankScreen"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"windowSize0 supports w, l, m branches";{all "wlm" in key .conem.windowSize0}]
    .qtx.shouldEq[`2;"parseWin parses PowerShell WindowSize output";40 120;{.conem.parseWin ("";"Width Height";"----- ------";"  120     40")}]
    .qtx.shouldEq[`3;"parseWin falls back on empty or invalid output";24 80;{.conem.parseWin ()}]
    .qtx.shouldEq[`4;"parseLin parses stty/tput output string and list";30 100;{
      (30 100~.conem.parseLin "30 100") and 30 100~.conem.parseLin enlist " 30 100 "
      ; .conem.parseLin "30 100"
      }]
    .qtx.shouldEq[`5;"parseLin falls back on empty or non-positive values";24 80;{
      (.conem.defaultSize~.conem.parseLin "") and .conem.defaultSize~.conem.parseLin "0 80"
      ; .conem.parseLin "0 80"
      }]
    .qtx.shouldTrue[`6;"windowSize and summary return positive 2-long vector";{
      s:.conem.windowSize[];
      s2:.conem.summary[];
      (2=count s) and (all s>0) and s~s2
      }]
    .qtx.shouldTrue[`7;"blankScreen dimensions match windowSize";{
      s:.conem.windowSize[];
      b:.conem.blankScreen[];
      (s[0]=count b) and s[1]=count first b
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
