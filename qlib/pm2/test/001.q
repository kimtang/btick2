
.qtx.testSuiter[`pm21;`repo`lib`file!`btick2`pm2`001;"test pm2 cross-platform commands, pm3-backed addAlive, schema file edits, and sbl output"]
  .qtx.before[{
    lr:.import.module`pm2;
    .import.require`plant;
    .pm2t.tmp:.self.normPath[.self.userTmp],"/pm2t_",string[.z.i],"_",string "j"$.z.P;
    .pm2t.jfile:hsym `$.pm2t.tmp,"/plant/demo.json";
    jobj:`global`dev!(
      enlist[`dev]!enlist `host.s`basePort!("localhost";"32000");
      `process`schema!(
        `tick`rdb!(
          `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.j]!enlist 32001f);
          `lib`arg!("setPort";enlist[`setPort]!enlist enlist[`port.j]!enlist 32002f)
          );
        enlist[`trade]!enlist `column`tipe`storage.s!("time,sym,prx";"psf";"partition")
        )
      );
    .pm2t.jfile 1: "x"$.j.j jobj;
    .pm2t.arg:`repo`plant`root`jfile`jobj!(`btick2;`demo;`$.pm2t.tmp;.pm2t.jfile;.j.k "c"$read1 .pm2t.jfile);
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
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
    .qtx.shouldTrue[`5;"pm2.init builds .pm2.parseArg1 and summary lists public functions";{
      .bt.action[`.pm2.init] ()!();
      parsed:.pm2.parseArg1 ("-env";"dev";"start";"tick");
      (type[.pm2.parseArg1] in 104 105h) and (`dev~parsed`env) and (`start~parsed`cmd) and (`tick~parsed`proc) and (`addAlive in .pm2.summary[])
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
