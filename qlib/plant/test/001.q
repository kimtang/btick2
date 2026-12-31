
.qtx.testSuiter[`plant1;`repo`lib`file!`btick2`plant`001;"test plant topology, extends inheritance, external schemas, multi-instance, validate, list, create, and cFile"]
  .qtx.before[{
    lr:.import.module`plant;
    .plnt.tmp:.self.normPath[.self.userTmp],"/plnt_",string[.z.i],"_",string "j"$.z.P;
    .plnt.jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";31000);
      `process`schema!(
        `tick`rdb!(
          `lib`arg!("setPort,tick";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1");
          `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 2")
          );
        enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,price,size";"psfj";"partition")
        )
      );
    .plnt.arg:`repo`plant`root`jobj!(`btick2;`demo;`$.plnt.tmp;.plnt.jobj);
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .os.hdel .plnt.tmp;
    delete plnt from `.;
    }]
  .qtx.testCase[`plantCore;"process, schema, dataDir, cFile, and empty JSON safety"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary lists all public functions and getProcs returns connection table";{
      gp:.plant.getProcs `repo`plant!(`btick2;`dev);
      (all `load`list`validate`create`process`schema`dataDir`cFile`getProcs in .plant.summary[]) and
      (2=count gp) and (`uid`host`port`user`passwd~cols gp) and (all `dev.bus`dev.tick in gp`uid)
      }]
    .qtx.shouldTrue[`2;"process parses envs, procs, libs, ports, hosts, paths";{
      p:.plant.process .plnt.arg;
      (2=count p) and (all `tick`rdb in p`proc) and
      (31001j~first exec port from p where proc=`tick) and
      (`localhost~first exec host from p where proc=`rdb) and
      ((`setPort`tick)~first exec lib from p where proc=`tick)
      }]
    .qtx.shouldTrue[`3;"schema expands defaults for storage, rattr/hattr, and routing";{
      s:0!.plant.schema .plnt.arg;
      r:first s;
      (1=count s) and (`trade~r`tname) and (`time`sym`price`size~r`column) and
      (`partition~(r`storage)`type) and (`dev.tick~first r`tick) and (`dev.rdb~first r`rdb)
      }]
    .qtx.shouldTrue[`4;"cFile creates stub files and does not overwrite existing content";{
      files:.plant.cFile .plnt.arg;
      (first files) 0: enlist "/ custom";
      .plant.cFile .plnt.arg;
      (2=count files) and (all {x~key x}@'files) and (enlist "/ custom")~read0 first files
      }]
    .qtx.shouldTrue[`5;"empty jobj without global or schema handled safely";{
      eArg:`repo`plant`root`jobj!(`btick2;`empty;`$.plnt.tmp;()!());
      (0=count .plant.process eArg) and (0=count .plant.schema eArg) and (0=count .plant.dataDir ()!())
      }]
    .qtx.shouldTrue[`6;"dataDir.s expands %root%, %plant%, %env% while preserving literal paths";{
      r:`$.plnt.tmp;
      dj:`global`envA`envB`envC!(
        `envA`envB`envC!(`basePort`host.s!(31100;"localhost");`basePort`host.s!(31200;"localhost");`basePort`host.s!(31300;"localhost"));
        `dataDir.s`process!("%root%/data";enlist[`bus]!enlist `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1"));
        `dataDir.s`process!("%root%/custom_%plant%_%env%";enlist[`bus]!enlist `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1"));
        `dataDir.s`process!(.plnt.tmp,"/literal_data";enlist[`bus]!enlist `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1"))
        );
      p:.plant.process `repo`plant`root`jobj!(`btick2;`mypl;r;dj);
      ((`$.plnt.tmp,"/data")~first exec dataDir from p where env=`envA) and
      ((`$.plnt.tmp,"/custom_mypl_envB")~first exec dataDir from p where env=`envB) and
      ((`$.plnt.tmp,"/literal_data")~first exec dataDir from p where env=`envC)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`plantExtendsAndMulti;"extends inheritance, cycle check, external schemas, and multi-instance"][
    .qtx.shouldTrue[`0;"load resolves extends, overrides basePort, merges external schemas, and expands multi-instance with %id%";{
      r:`$.plnt.tmp;
      baseJ:`global`admin!(
        enlist[`admin]!enlist `basePort`host.s!(30000;"localhost");
        `process`schema!(
          `bus`tick!(
            `lib`arg!("randomSeed,setPort,bus.server";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1");
            `lib`arg!("randomSeed,setPort,bus.client,tick.stream";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 2")
            );
          enlist[`heartbeat]!enlist `column`tipe!("time,sym,pid";"psi")
          )
        );
      childJ:`extends`global`admin!(
        "base";
        enlist[`admin]!enlist enlist[`basePort]!enlist 34000;
        enlist[`process]!enlist enlist[`hdb]!enlist `lib`instance`arg!("randomSeed,setPort,bus.client";3;enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 20 + %id%")
        );
      (hsym `$.plnt.tmp,"/plant/base.json") 1: "x"$.j.j baseJ;
      (hsym `$.plnt.tmp,"/plant/child.json") 1: "x"$.j.j childJ;
      / external schema file under plant/child/schemas/admin/quote.json with typed defaults
      extSch:`tname`column`tipe`defaults!("quote";"time,sym,bid,ask,note";"psff*";`bid.f`ask.f`sym.s`note!(0.0;0.0;"UNK";"n/a"));
      (hsym `$.plnt.tmp,"/plant/child/schemas/admin/quote.json") 1: "x"$.j.j extSch;
      jobj:.plant.load `root`plant!(r;`child);
      p:.plant.process `repo`plant`root`jobj!(`btick2;`child;r;jobj);
      s:0!.plant.schema `repo`plant`root`jobj!(`btick2;`child;r;jobj);
      qRow:first select from s where tname=`quote;
      qDef:qRow`defaults;
      hdbPorts:asc exec port from p where proc like "hdb*";
      (5=count p) and (all `bus`tick`hdb0`hdb1`hdb2 in p`proc) and
      (34001j~first exec port from p where proc=`bus) and
      (34020 34021 34022j~hdbPorts) and
      (all `heartbeat`quote in s`tname) and
      (0.0~qDef`bid) and (`UNK~qDef`sym) and ("n/a"~qDef`note) and
      (`base`child~.plant.list r)
      }]
    .qtx.shouldFail[`1;"load detects circular extends";"*plant.cycle*";{
      r:`$.plnt.tmp;
      (hsym `$.plnt.tmp,"/plant/cycA.json") 1: "x"$.j.j enlist[`extends]!enlist "cycB";
      (hsym `$.plnt.tmp,"/plant/cycB.json") 1: "x"$.j.j enlist[`extends]!enlist "cycA";
      .plant.load `root`plant!(r;`cycA)
      }]
    .qtx.shouldTrue[`2;"load supports cross-repo extends syntax (btick2:base)";{
      r:`$.plnt.tmp;
      xJ:`extends`global!("btick2:base";enlist[`admin]!enlist enlist[`basePort]!enlist 38000);
      (hsym `$.plnt.tmp,"/plant/xchild.json") 1: "x"$.j.j xJ;
      jobj:.plant.load `root`plant!(r;`xchild);
      p:.plant.process `repo`plant`root`jobj!(`btick2;`xchild;r;jobj);
      (5=count p) and (38001j~first exec port from p where proc=`bus)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`plantValidateCreate;"validate catches collisions/unknown libs/schema errors and create scaffolds plants"][
    .qtx.shouldTrue[`0;"validate passes on valid plant and detects port collisions, unknown libs, and schema mismatch";{
      okRes:.plant.validate .plnt.arg;
      badJ:`global`dev!(
        enlist[`dev]!enlist `host.s`basePort`partition.s!("localhost";33000;"week");
        `process`schema!(
          `p1`p2!(
            `lib`arg!("setPort,nonexistent_lib_xyz";enlist[`setPort]!enlist enlist[`port.j]!enlist 33001);
            `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.j]!enlist 33001)
            );
          enlist[`badtbl]!enlist `column`tipe!("time,sym,px";"ps")
          )
        );
      badRes:.plant.validate `repo`plant`root`jobj!(`btick2;`bad;`$.plnt.tmp;badJ);
      / valid month partition & utc clock propagate to process and schema storage.partitionCol
      monJ:`global`mon!(
        enlist[`mon]!enlist `host.s`basePort`partition.s`clock.s!("localhost";33100;"month";"utc");
        `process`schema!(
          enlist[`hdb]!enlist `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 33101);
          enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,px";"psf";"partition")
          )
        );
      monRes:.plant.validate `repo`plant`root`jobj!(`btick2;`monp;`$.plnt.tmp;monJ);
      badClkJ:`global`dev!(
        enlist[`dev]!enlist `host.s`basePort`clock.s!("localhost";33200;"mars");
        enlist[`process]!enlist enlist[`hdb]!enlist `lib`arg!("setPort,tick.hdb";enlist[`setPort]!enlist enlist[`port.j]!enlist 33201)
        );
      badClkRes:.plant.validate `repo`plant`root`jobj!(`btick2;`badclkp;`$.plnt.tmp;badClkJ);
      (okRes`ok) and (not badRes`ok) and (4<=count badRes`errors) and
      (monRes`ok) and (`month~first monRes[`process]`partition) and (`utc~first monRes[`process]`clock) and
      (`month~(first monRes[`schema]`storage)`partitionCol) and (not badClkRes`ok)
      }]
    .qtx.shouldTrue[`1;"create scaffolds standalone plant, enforces overwrite guard, and creates cFile stubs";{
      r:`$.plnt.tmp;
      f:.plant.create[r;`fresh;`extends`envs`cFile!(`;enlist[`dev]!enlist 36000;1b)];
      v:.plant.validate `repo`plant`root!(`btick2;`fresh;r);
      blocked:@[{.plant.create[x;`fresh;()!()]; 0b};r;{1b}];
      (f~key f) and (v`ok) and blocked and (`fresh in .plant.list r)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;