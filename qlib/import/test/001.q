
.qtx.testSuiter[`import1;`repo`lib`file!`btick2`import`001;"test import multi-root resolution, require/module, summary, and config init"]
  .qtx.before[{
    .impt.savedRepoCon:.import.repository.con;
    .impt.savedRoots:.import.roots;
    .impt.savedModCon:.import.module0.con;
    .impt.savedJson:.import.json;
    .impt.savedHome:.self.home;
    .impt.savedCfg:.import.config;
    .impt.savedAllCfg:.import.allConfig;
    .impt.savedDocLib:.doc.conLib;
    .impt.savedDocFunc:.doc.conFunc;
    / build isolated temp workspace with temp repo (qlib + blib) and temp home
    .impt.tmp:.self.normPath[.self.userTmp],"/impt_",string[.z.i],"_",string "j"$.z.P;
    .impt.home:.impt.tmp,"/home";
    .impt.repo:.impt.tmp,"/tmprepo";
    (hsym `$.impt.repo,"/qlib/qmod/qmod.q") 0: (
      "d)lib %tmprepo%/qlib/qmod/qmod.q";
      " Temp qlib test module";
      " q) .impt.qmodVal";
      ".impt.qmodHits:1+$[`qmodHits in key `.impt;.impt.qmodHits;0];"
      );
    (hsym `$.impt.repo,"/qlib/qmod/sub/helper.q") 0: enlist ".impt.subLoaded:1b;";
    (hsym `$.impt.repo,"/blib/bmod/bmod.q") 0: (
      "d)lib %tmprepo%/blib/bmod/bmod.q";
      " Temp blib behaviour module";
      ".impt.bmodHits:1+$[`bmodHits in key `.impt;.impt.bmodHits;0];"
      );
    (hsym `$.impt.repo,"/qlib/dupmod/dupmod.q") 0: enlist ".impt.dupSrc:`qlib;";
    (hsym `$.impt.repo,"/blib/dupmod/dupmod.q") 0: enlist ".impt.dupSrc:`blib;";
    .import.repository.con[`tmprepo]:.impt.repo;
    }]
  .qtx.after[{
    .import.repository.con:.impt.savedRepoCon;
    .import.roots:.impt.savedRoots;
    .import.module0.con:.impt.savedModCon;
    .import.json:.impt.savedJson;
    .self.home:.impt.savedHome;
    .import.config:.impt.savedCfg;
    .import.allConfig:.impt.savedAllCfg;
    .doc.conLib:.impt.savedDocLib;
    .doc.conFunc:.impt.savedDocFunc;
    @[.os.hdel;hsym `$.impt.tmp;{()}];
    delete impt from `.;
    }]
  .qtx.testCase[`cpathMultiRoot;"resolve modules across qlib, blib, dict, template, and nested paths"][
    .qtx.shouldTrue[`0;"single sym resolves qlib";{(.impt.repo,"/qlib/qmod/qmod.q")~.import.cpath `qmod}]
    .qtx.shouldTrue[`1;"single sym resolves blib";{(.impt.repo,"/blib/bmod/bmod.q")~.import.cpath `bmod}]
    .qtx.shouldTrue[`2;"repo.mod resolves blib";{(.impt.repo,"/blib/bmod/bmod.q")~.import.cpath `tmprepo.bmod}]
    .qtx.shouldTrue[`3;"repo.root.mod explicit";{(.impt.repo,"/blib/dupmod/dupmod.q")~.import.cpath `tmprepo.blib.dupmod}]
    .qtx.shouldTrue[`4;"mod.sub.file resolves non-btick2 repo";{(.impt.repo,"/qlib/qmod/sub/helper.q")~.import.cpath `qmod.sub.helper}]
    .qtx.shouldTrue[`5;"repo.mod.sub.file resolves nested file";{(.impt.repo,"/qlib/qmod/sub/helper.q")~.import.cpath `tmprepo.qmod.sub.helper}]
    .qtx.shouldTrue[`6;"dict resolves blib root automatically";{(.impt.repo,"/blib/bmod/bmod.q")~.import.cpath `repository`module`file!(`tmprepo;`bmod;"bmod.q")}]
    .qtx.shouldTrue[`7;"dict honors explicit root";{(.impt.repo,"/blib/dupmod/dupmod.q")~.import.cpath `repository`root`module`file!(`tmprepo;`blib;`dupmod;"dupmod.q")}]
    .qtx.shouldTrue[`8;"template string interpolates repo";{(.impt.repo,"/blib/bmod/bmod.q")~.import.cpath "%tmprepo%/blib/bmod/bmod.q"}]
    .qtx.shouldTrue[`9;"empty arg returns repository.con";{.import.repository.con~.import.cpath `}]
    .qtx.shouldFail[`10;"unknown module throws clear error";"import_module_not_found*";{.import.cpath `definitelyMissingMod}]
    .qtx.shouldFail[`11;"unknown repo in dict throws clear error";"import_repo_not_found*";{.import.cpath `repository`module`file!(`noSuchRepo;`os;"os.q")}]
    .qtx.shouldFail[`12;"invalid arg type throws";"import_invalid_arg";{.import.cpath 12345}]
    .qtx.nil
    ]
  .qtx.testCase[`collisions;"detect qlib vs blib module name collisions"][
    .qtx.shouldTrue[`0;"checkCollisions reports dupmod in tmprepo";{
      c:0!.import.checkCollisions[];
      r:select from c where repo=`tmprepo,lib=`dupmod;
      (1=count r) and (`qlib`blib~first r`roots)
      }]
    .qtx.shouldEq[`1;"findMod prefers qlib over blib on collision";`repository`root!(`tmprepo;`qlib);{
      .import.findMod[`tmprepo;`dupmod]
      }]
    .qtx.nil
    ]
  .qtx.testCase[`loadRequireModule;"test require idempotency, module reload, dict arg, and error recording"][
    .qtx.shouldTrue[`0;"require loads once and skips second load; module reloads";{
      .impt.qmodHits:0;
      .import.require `qmod;
      h1:.impt.qmodHits;
      .import.require `qmod;
      h2:.impt.qmodHits;
      .import.module `qmod;
      h3:.impt.qmodHits;
      (1=h1) and (1=h2) and 2=h3
      }]
    .qtx.shouldTrue[`1;"require and module accept dict argument directly";{
      .impt.bmodHits:0;
      .import.require `repository`module`file!(`tmprepo;`bmod;"bmod.q");
      h1:.impt.bmodHits;
      .import.module `repository`module`file!(`tmprepo;`bmod;"bmod.q");
      h2:.impt.bmodHits;
      (1=h1) and 2=h2
      }]
    .qtx.shouldTrue[`2;"require missing module records error without crashing";{
      r:.import.require `noSuchModule999;
      (not null r`error) and (r[`error] like "import_module_not_found*")
      }]
    .qtx.shouldTrue[`3;"module[] and require[] return load history table";{
      (98h=type .import.module[]) and (98h=type .import.require[])
      }]
    .qtx.nil
    ]
  .qtx.testCase[`summaryMultiRoot;"test .import.summary scans both qlib and blib and exposes root column"][
    .qtx.shouldTrue[`0;"summary discovers both qmod (qlib) and bmod (blib)";{
      s:0!.import.summary `tmprepo;
      qRow:select from s where lib=`qmod;
      bRow:select from s where lib=`bmod;
      (1=count qRow) and (`qlib~first qRow`root) and
      (1=count bRow) and (`blib~first bRow`root)
      }]
    .qtx.shouldEq[`1;"summary on unknown repo returns empty conLib schema";0;{count .import.summary `unknownRepo999}]
    .qtx.nil
    ]
  .qtx.testCase[`configAndInit;"test getConfig, pconfig, circular dependsOn.config, malformed JSON, status"][
    .qtx.shouldEq[`0;"getConfig returns requested name and path";`custom;{(.import.getConfig `custom)`name}]
    .qtx.shouldTrue[`1;"pconfig casts typed leaf keys and handles empty dict";{
      r:.import.pconfig `port`host!(enlist[`J]!enlist "5000";enlist[`S]!enlist "localhost");
      (5000~r`port) and (`localhost~r`host) and (()!())~.import.pconfig ()!()
      }]
    .qtx.shouldTrue[`2;"init handles circular dependsOn.config and registers valid repos";{
      .self.home:.impt.home;
      .import.json:`cfgA;
      (hsym `$.impt.home,"/cfgA.json") 0: enlist .j.j `val`dependsOn!(1;`config`repository!(enlist[`cfgB]!enlist enlist[`path]!enlist "home"; enlist[`tmprepo]!enlist enlist[`path]!enlist .impt.repo));
      (hsym `$.impt.home,"/cfgB.json") 0: enlist .j.j `extra`dependsOn!(2;`config!(enlist[`cfgA]!enlist enlist[`path]!enlist "home"));
      .import.init[];
      (`tmprepo in key .import.repository.con) and (1=.import.config`val) and (2=.import.config`extra) and (2=count .import.allConfig)
      }]
    .qtx.shouldTrue[`3;"init survives malformed JSON without throwing";{
      .self.home:.impt.home;
      .import.json:`broken;
      (hsym `$.impt.home,"/broken.json") 0: enlist "{not valid json";
      .import.init[];
      `btick2 in key .import.repository.con
      }]
    .qtx.shouldEq[`4;"status returns healthy or error symbol";1b;{.import.status[] in `healthy`error}]
    .qtx.shouldTrue[`5;"getConfig and init accept direct JSON file paths outside btick2Home";{
      lf:.impt.tmp,"/local_cfg.json";
      (hsym `$lf) 0: enlist .j.j `localVal`dependsOn!(42;enlist[`repository]!enlist enlist[`tmprepo]!enlist enlist[`path]!enlist .impt.repo);
      gc:.import.getConfig lf;
      .import.json:`$lf;
      .import.init[];
      (`local_cfg~gc`name) and ((hsym `$lf)~gc`path) and (42=.import.config`localVal) and (`tmprepo in key .import.repository.con)
      }]
    .qtx.shouldTrue[`6;"init resolves config-relative paths (., ./sub, %configDir%) and lets root override child dependsOn.config repos";{
      r1:.impt.tmp,"/relrepo";
      r2:.impt.tmp,"/relrepo_override";
      (hsym `$r1,"/qlib/rmod/rmod.q") 0: enlist ".impt.relOk:1b;";
      (hsym `$r2,"/qlib/rmod/rmod.q") 0: enlist ".impt.relOk:2b;";
      baseCfg:r1,"/base.json";
      devCfg:r1,"/dev.json";
      ovCfg:r2,"/override.json";
      (hsym `$baseCfg) 0: enlist .j.j `pm2`dependsOn!(
        enlist[`default]!enlist `repo.s`plant.s!("relrepo";"sol");
        enlist[`repository]!enlist `relrepo`relsub!(enlist[`path]!enlist "."; enlist[`path]!enlist "%configDir%/qlib")
        );
      (hsym `$devCfg) 0: enlist .j.j `pm2`dependsOn!(
        enlist[`default]!enlist enlist[`plant.s]!enlist "dev";
        enlist[`config]!enlist enlist[`base]!enlist enlist[`path]!enlist "./base.json"
        );
      (hsym `$ovCfg) 0: enlist .j.j enlist[`dependsOn]!enlist `config`repository!(
        enlist[`base]!enlist enlist[`path]!enlist "../relrepo/base.json";
        enlist[`relrepo]!enlist enlist[`path]!enlist "."
        );
      .import.json:`$devCfg;
      .import.init[];
      okDev:(r1~.import.repository.con`relrepo) and ((r1,"/qlib")~.import.repository.con`relsub) and (`dev~.import.config . `pm2`default`plant) and (`relrepo~.import.config . `pm2`default`repo);
      .import.json:`$ovCfg;
      .import.init[];
      okOv:(r2~.import.repository.con`relrepo) and ((r1,"/qlib")~.import.repository.con`relsub);
      okBare:(.self.getCwd[]~.import.cfgDir `:bare.json);
      okDev and okOv and okBare
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
