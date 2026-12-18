
.qtx.testSuiter[`pm21;`repo`lib`file!`btick2`pm2`001;"test pm2 cross-platform commands, pm3-backed addAlive, schema file edits, sbl output, and live plant start/stop"]
  .qtx.before[{
    lr:.import.module`pm2;
    .import.require`plant;
    .pm2t.tmp:.self.normPath[.self.userTmp],"/pm2t_",string[.z.i],"_",string "j"$.z.P;
    .pm2t.livePort:43000 + (.z.i mod 500);
    .pm2t.jfile:hsym `$.pm2t.tmp,"/plant/demo.json";
    jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";.pm2t.livePort);
      `process`schema!(
        `bus`rdb!(
          `lib`arg!("randomSeed,setPort,bus.server";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 1");
          `lib`arg!("randomSeed,setPort";enlist[`setPort]!enlist enlist[`port.q]!enlist "%basePort% + 2")
          );
        enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,prx";"psf";"partition")
        )
      );
    .pm2t.jfile 1: "x"$.j.j jobj;
    .pm2t.arg:`repo`plant`root`jfile`jobj!(`btick2;`demo;`$.pm2t.tmp;.pm2t.jfile;.plant.load `root`plant!(`$.pm2t.tmp;`demo));
    .pm2t.liveHdl:0ni;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    if[not null .pm2t.liveHdl;@[neg .pm2t.liveHdl;"exit 0";{()}];@[hclose;.pm2t.liveHdl;{()}]];
    @[.bt.action[`.pm2.action];.pm2t.arg,`cmd`proc`env!(`stop;`all;`);{()}];
    delete from `.bt.tme where null runAt, fnc=`.bt.action, `.pm2.start.check~/:{[a] @[{x 0};a;`]} each arg;
    .os.hdel .pm2t.tmp;
    delete pm2t from `.;
    }]
  .qtx.testCase[`pm2Core;"load, cross-platform commands, addAlive via pm3, schema CRUD, and sbl"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"startcmd0 and killcmd0 support w, l, m and format commands";{
      p:.plant.process .pm2t.arg;
      sc:.pm2.startcmd p;
      kc:.pm2.killcmd update zi:1234i from p;
      (all "wlm" in key .pm2.startcmd0) and (all "wlm" in key .pm2.killcmd0) and
      (2=count sc) and (all sc like "*action.q*") and (2=count kc) and (all kc like "*1234*")
      }]
    .qtx.shouldTrue[`2;"addAlive detects live current PID vs dead PID via pm3.summary";{
      p:.plant.process .pm2t.arg;
      p0:p 0; p1:p 1;
      (p0`pm2File) set p0,`time`zi!(.z.P;.z.i);
      (p1`pm2File) set p1,`time`zi!(.z.P;999999i);
      res:.pm2.addAlive p;
      a0:first exec alive from res where proc=p0`proc;
      a1:first exec alive from res where proc=p1`proc;
      z1:first exec zi from res where proc=p1`proc;
      @[hdel;p0`pm2File;{()}];
      @[hdel;p1`pm2File;{()}];
      a0 and (not a1) and (null z1) and (0=count .pm2.addAlive 0#p)
      }]
    .qtx.shouldTrue[`3;"addSchemaToFile and removeSchemaFromFile update plant JSON cleanly";{
      sch:select column:`time`sym`qty,tipe:"psj" from ([]);
      .pm2.addSchemaToFile[.pm2t.arg;`dev;`orderbook;sch];
      j1:.j.k "c"$read1 .pm2t.jfile;
      hasAdded:`orderbook in key j1[`dev]`schema;
      .pm2.removeSchemaFromFile[.pm2t.arg;`dev;`orderbook];
      j2:.j.k "c"$read1 .pm2t.jfile;
      hasAdded and not `orderbook in key j2[`dev]`schema
      }]
    .qtx.shouldTrue[`4;"pm2.action with cmd `sbl and path writes system.sbl";{
      r:.bt.action[`.pm2.action] .pm2t.arg,`cmd`proc`env`path!(`sbl;`all;`;`$.pm2t.tmp);
      sbl:hsym `$.pm2t.tmp,"/cfg/system.sbl";
      (sbl~key sbl) and (2=count read0 sbl)
      }]
    .qtx.shouldTrue[`5;"pm2.init builds .pm2.parseArg1, falls back to btick2 on unknown config default repo, and summary lists public functions";{
      savedCfg:.import.config;
      .import.config:enlist[`pm2]!enlist enlist[`default]!enlist `repo`plant!(`stale_missing_repo;`oldplant);
      .bt.action[`.pm2.init] ()!();
      fallback:.pm2.parseArg1 ();
      .import.config:savedCfg;
      .bt.action[`.pm2.init] ()!();
      parsed:.pm2.parseArg1 ("-env";"dev";"-debug";enlist"1";"start";"bus");
      (`btick2~fallback`repo) and (null fallback`plant) and
      (type[.pm2.parseArg1] in 104 105h) and (`dev~parsed`env) and (parsed`debug) and (`start~parsed`cmd) and (`bus~parsed`proc) and (all `addAlive`resolveTarget`qconTarget in .pm2.summary[])
      }]
    .qtx.shouldTrue[`6;"resolveTarget matches uid, luid, unique proc; rejects missing/ambiguous; qconTarget formats host:port[:u:p]";{
      p:.plant.process .pm2t.arg;
      rUid:.pm2.resolveTarget[p;`;first p`uid];
      rLuid:.pm2.resolveTarget[p;`;`dev.rdb];
      rProc:.pm2.resolveTarget[p;`;`bus];
      tPlain:.pm2.qconTarget rProc;
      tAuth:.pm2.qconTarget @[rProc;`arg;:;`user`passwd!(`alice;"secret")];
      missOk:@[{.pm2.resolveTarget[x;`;`noSuchProc]; 0b};p;{1b}];
      pDup:p,update env:`prod,luid:`prod.bus,uid:`dup.prod.bus from 1#p;
      ambOk:@[{.pm2.resolveTarget[x;`;`bus]; 0b};pDup;{1b}];
      envOk:`prod.bus~(.pm2.resolveTarget[pDup;`prod;`bus])`luid;
      qRes:.bt.action[`.pm2.action] .pm2t.arg,`cmd`proc`env`uid!(`qcon;`dev.bus;`;`);
      (`bus~rUid`proc) and (`rdb~rLuid`proc) and (`bus~rProc`proc) and
      (tPlain~.bt.print["localhost:%0"] enlist string .pm2t.livePort + 1) and
      (tAuth~.bt.print["localhost:%0:alice:secret"] enlist string .pm2t.livePort + 1) and
      missOk and ambOk and envOk and (tPlain~qRes`target)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`pm2LivePlant;"end-to-end live plant start -> IPC healthcheck -> stop via action.q and pm2"][
    .qtx.shouldTrue[`0;"pm2 starts demo bus process via action.q, connects via IPC, verifies .bus.con, and stops cleanly";{
      rStart:.bt.action[`.pm2.action] .pm2t.arg,`cmd`proc`env!(`start;`bus;`dev);
      delete from `.bt.tme where null runAt, fnc=`.bt.action, `.pm2.start.check~/:{[a] @[{x 0};a;`]} each arg;
      hp:`$.bt.print[":localhost:%0"] enlist string .pm2t.livePort + 1;
      tries:0; h:0ni;
      while[(null h) and tries<30; h:@[hopen;(hp;500);0ni]; tries+:1];
      if[null h;:0b];
      .pm2t.liveHdl:h;
      aliveTable:.pm2.addAlive .plant.process .pm2t.arg;
      okAlive:first exec alive from aliveTable where proc=`bus;
      busKeys:h "key .bus";
      okBus:`con in busKeys;
      @[hclose;h;{()}];
      .pm2t.liveHdl:0ni;
      .bt.action[`.pm2.action] .pm2t.arg,`cmd`proc`env!(`stop;`bus;`dev);
      afterStop:.pm2.addAlive .plant.process .pm2t.arg;
      okStopped:not first exec alive from afterStop where proc=`bus;
      okAlive and okBus and okStopped
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;