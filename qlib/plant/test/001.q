
.qtx.testSuiter[`plant1;`repo`lib`file!`btick2`plant`001;"test plant topology, schema parsing, dataDir, cFile, and empty JSON guards"]
  .qtx.before[{
    lr:.import.module`plant;
    .plnt.tmp:.self.normPath[.self.userTmp],"/plnt_",string[.z.i],"_",string "j"$.z.P;
    .plnt.jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";"31000");
      `process`schema!(
        `tick`rdb!(
          `lib`arg!("setPort,tick";enlist[`setPort]!enlist enlist[`port.j]!enlist 31001f);
          `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.j]!enlist 31002f)
          );
        enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,price,size";"psfj";"partition")
        )
      );
    .plnt.arg:`repo`plant`root`jobj!(`btick2;`demo;`$ .plnt.tmp;.plnt.jobj);
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .os.hdel .plnt.tmp;
    delete plnt from `.;
    }]
  .qtx.testCase[`plantCore;"process, schema, dataDir, cFile, and empty JSON safety"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary lists public functions";{all `process`schema`dataDir`cFile in .plant.summary[]}]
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
    .qtx.nil
    ]
  .qtx.nil
  ;
