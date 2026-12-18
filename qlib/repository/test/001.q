
.qtx.testSuiter[`repository1;`repo`lib`file!`btick2`repository`001;"test repository scaffolding (repo, qlib, blib, cpp) and saveConfig modes"]
  .qtx.before[{
    .rept.savedHome:.self.home;
    .rept.savedRepoCon:.import.repository.con;
    .rept.tmp:.self.normPath[.self.userTmp],"/rept_",string[.z.i],"_",string "j"$.z.P;
    .self.home:.rept.tmp,"/home";
    .bt.md[`loadResult] .import.module`repository
    }]
  .qtx.after[{
    .self.home:.rept.savedHome;
    .import.repository.con:.rept.savedRepoCon;
    .os.hdel .rept.tmp;
    delete rept from `.;
    }]
  .qtx.testCase[`repoCore;"load, summary, showAllRepository, createDefaultConfig"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary returns .import.allConfig";{.import.allConfig~.repository.summary[]}]
    .qtx.shouldTrue[`2;"showAllRepository returns table with expected columns";{all `from0`name`path in cols .repository.showAllRepository[]}]
    .qtx.shouldTrue[`3;"createDefaultConfig returns dict";{99h=type .repository.createDefaultConfig[]}]
    .qtx.nil
    ]
  .qtx.testCase[`scaffolding;"createRepository, createLib, createBlib, and error guards"][
    .qtx.shouldTrue[`0;"createRepository creates qlib template files";{
      rpath:.rept.tmp,"/myrepo";
      .repository.createRepository[`myrepo;rpath];
      f:hsym `$rpath,"/qlib/myrepo/myrepo.q";
      f~key f
      }]
    .qtx.shouldTrue[`1;"createLib works with direct hsym path and creates q, md, test";{
      rpath:hsym `$.rept.tmp,"/myrepo";
      .repository.createLib[rpath;`alpha];
      (all {x~key x}@'(hsym `$.rept.tmp,"/myrepo/qlib/alpha/alpha.q"; hsym `$.rept.tmp,"/myrepo/qlib/alpha/alpha.md"; hsym `$.rept.tmp,"/myrepo/qlib/alpha/test/001.q"))
      }]
    .qtx.shouldTrue[`2;"createBlib works with registered repo and creates blib plugin";{
      .import.repository.con[`myrepo]:.rept.tmp,"/myrepo";
      .repository.createBlib[`myrepo;`myplug];
      f:hsym `$.rept.tmp,"/myrepo/blib/myplug/myplug.q";
      (f~key f) and any (read0 f) like "*.action.init*"
      }]
    .qtx.shouldFail[`3;"createLib fails when repo path does not exist";".repository.not.found";{
      .repository.createLib[hsym `$.rept.tmp,"/doesNotExist";`beta]
      }]
    .qtx.shouldFail[`4;"createLib fails when lib already exists";".repository.lib.exists";{
      .repository.createLib[`myrepo;`alpha]
      }]
    .qtx.shouldTrue[`5;"initProject creates qlib, blib, plant, local config JSON, and optional btick2Home link";{
      p:.rept.tmp,"/fullproj";
      res:.repository.initProject[`fullproj;p;`basePort`register!(37000;1b)];
      qOk:(hsym `$p,"/qlib/fullproj/fullproj.q")~key hsym `$p,"/qlib/fullproj/fullproj.q";
      bOk:(hsym `$p,"/blib/fullproj_proc/fullproj_proc.q")~key hsym `$p,"/blib/fullproj_proc/fullproj_proc.q";
      pOk:(res`plant)~key res`plant;
      cOk:(res`config)~key res`config;
      defCfg:.j.k "c"$read1 hsym `$.self.home,"/default.json";
      rOk:`fullproj in key defCfg[`dependsOn]`config;
      blocked:@[{.repository.initProject[`fullproj;x;()!()]; 0b};p;{1b}];
      qOk and bOk and pOk and cOk and rOk and blocked and res`registered
      }]
    .qtx.nil
    ]
  .qtx.testCase[`saveConfig;"saveConfig writes directly under .self.home with new, replace, deepMerge modes"][
    .qtx.shouldTrue[`0;"new writes directly to .self.home/<name>.json without duplicated .config/btick2";{
      .repository.saveConfig[`cfg1;`a`b!(1;`x`y!10 20);.bt.md[`mode]`new];
      f:hsym `$.self.home,"/cfg1.json";
      bad:hsym `$.self.home,"/.config/btick2/cfg1.json";
      (f~key f) and ()~key bad
      }]
    .qtx.shouldFail[`1;"new fails when config already exists";".repository.mode.config.exists";{
      .repository.saveConfig[`cfg1;`a`b!1 2;.bt.md[`mode]`new]
      }]
    .qtx.shouldTrue[`2;"default deepMerge merges into existing config";{
      .repository.saveConfig[`cfg1;`b`c!(`y`z!99 30;3);()!()];
      d:.j.k "c"$read1 hsym `$.self.home,"/cfg1.json";
      (1f~d`a) and (10f~d[`b]`x) and (99f~d[`b]`y) and (30f~d[`b]`z) and 3f~d`c
      }]
    .qtx.shouldTrue[`3;"replace overwrites existing config completely";{
      .repository.saveConfig[`cfg1;enlist[`only]!enlist 1;.bt.md[`mode]`replace];
      d:.j.k "c"$read1 hsym `$.self.home,"/cfg1.json";
      (enlist[`only]~key d) and 1f~d`only
      }]
    .qtx.shouldFail[`4;"invalid mode throws";".repository.mode.notfound";{
      .repository.saveConfig[`cfg1;enlist[`a]!enlist 1;.bt.md[`mode]`bogus]
      }]
    .qtx.shouldFail[`5;"non-dict config throws";".repository.config.notDictionary";{
      .repository.saveConfig[`cfg1;123;()!()]
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
