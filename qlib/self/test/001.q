
.qtx.testSuiter[`self1;`repo`lib`file!`btick2`self`001;"test self environment bootstrap"]
  .qtx.testCase[`normPath;"path normalization"][
    .qtx.shouldEq[`0;"converts backslashes to forward slashes";"C:/a/b/c";{.self.normPath"C:\\a\\b\\c"}]
    .qtx.shouldEq[`1;"strips trailing slashes";"C:/a/b";{.self.normPath"C:\\a\\b///"}]
    .qtx.shouldEq[`2;"preserves unix root";enlist"/";{.self.normPath"/"}]
    .qtx.shouldEq[`3;"preserves windows drive root";"C:/";{.self.normPath"C:\\"}]
    .qtx.shouldEq[`4;"unwraps 1-element string list";"C:/tmp";{.self.normPath enlist"C:\\tmp\\"}]
    .qtx.shouldEq[`5;"handles symbol input";"foo/bar";{.self.normPath`$"foo\\bar/"}]
    .qtx.shouldEq[`6;"handles empty/non-string safely";"";{.self.normPath ()}]
    .qtx.nil
    ]
  .qtx.testCase[`env_getters;"OS detection, home, tmp, cwd, and btick2Home override"][
    .qtx.shouldTrue[`0;"core globals are populated flat strings";{
      all (10h=type .self.btick2; 10h=type .self.home; 10h=type .self.cwd; 10h=type .self.userTmp)
      }]
    .qtx.shouldTrue[`1;"normalized paths contain no backslashes";{
      all not "\\" in/: (.self.btick2;.self.home;.self.cwd;.self.userTmp)
      }]
    .qtx.shouldTrue[`2;"os and zo match .z.o";{(.self.zo=.z.o) and .self.os=first string .z.o}]
    .qtx.shouldTrue[`3;"getCwd returns non-empty flat string";{(10h=type c) and 0<count c:.self.getCwd[]}]
    .qtx.shouldTrue[`4;"getUserTmp returns non-empty flat string";{(10h=type t) and 0<count t:.self.getUserTmp[]}]
    .qtx.shouldTrue[`5;"getHome honors btick2Home override and restores";{
      old:getenv`btick2Home;
      `btick2Home setenv "C:\\custom\\btick2Home\\";
      h:.self.getHome[];
      `btick2Home setenv old;
      h ~ "C:/custom/btick2Home"
      }]
    .qtx.shouldTrue[`6;"getHome falls back to OS home when btick2Home unset";{
      old:getenv`btick2Home;
      `btick2Home setenv "";
      h:.self.getHome[];
      `btick2Home setenv old;
      (10h=type h) and h like "*/.config/btick2"
      }]
    .qtx.shouldTrue[`7;"getHome0/getUserTmp0/getCwd0 support w, l, m branches";{
      all raze ("wlm" in key .self.getHome0; "wlm" in key .self.getUserTmp0; "wlm" in key .self.getCwd0)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
