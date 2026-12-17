
.qtx.testSuiter[`os1;`repo`lib`file!`btick2`os`001;"test os tree traversal, ignore patterns, depth limit, and recursive hdel"]
  .qtx.before[{
    loadResult:.import.module`os;
    tmpFolder:.util.genTmpFolder[];
    newFile:{x 1: "x"$"HelloWorld\nHelloWorld"}@' `$.bt.print[;tmpFolder]@'(":%path%/a/b/c.q";":%path%/a/d/e.q";":%path%/f.q");
    tmpFolder,`newFile`loadResult!(newFile;loadResult)
    }]
  .qtx.after[{[path]
    .os.hdel path;
    }]
  .qtx.testCase[`osLoad;"load os module"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.nil
    ]
  .qtx.testCase[`osTree;"tree, treeIgnore, treen, treeIgnoren, and hdel"][
    .qtx.should[`0;"tree lists root and all nested dirs/files";{[path]
      r:.bt.md[`allFiles]allFiles:.os.tree path;
      `return`test!enlist[r;] 7=count allFiles
      }]
    .qtx.shouldTrue[`1;"tree contains all expected symbols";{[allFiles]
      all `a`f.q`b`d`c.q`e.q in allFiles`sym
      }]
    .qtx.shouldTrue[`2;"treeIgnore excludes subtree by full path";{[allData;path]
      2=count .os.treeIgnore[.bt.print["%path%/a"]allData] path
      }]
    .qtx.shouldTrue[`3;"treeIgnore excludes wildcard pattern";{[path]
      6=count .os.treeIgnore["*/f.q"] path
      }]
    .qtx.shouldTrue[`4;"treeIgnore handles list of patterns including empty string";{[path]
      5=count .os.treeIgnore[("";"*/f.q";"*/e.q")] path
      }]
    .qtx.shouldTrue[`5;"treen limits recursion depth";{[path]
      3=count .os.treen[1] path
      }]
    .qtx.shouldTrue[`6;"treeIgnoren limits depth and applies ignore patterns";{[path]
      2=count .os.treeIgnoren["*/f.q";1] path
      }]
    .qtx.shouldTrue[`7;"tree and treen return empty table on non-existent path";{[path]
      missing:path,"/does_not_exist_xyz";
      (0=count .os.tree missing) and 0=count .os.treen[2] missing
      }]
    .qtx.shouldTrue[`8;"hdel removes full tree and is idempotent on missing path";{[path]
      .os.hdel path;
      r2:.os.hdel path;
      (()~key hsym `$path) and (0#`)~r2
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
