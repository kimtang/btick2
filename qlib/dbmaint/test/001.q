
.qtx.testSuiter[`dbmaint1;`repo`lib`file!`btick2`dbmaint`001;"test dbmaint file helpers, save layouts, sorting, compression, and error guards"]
  .qtx.before[{
    tmpRoot:ssr[.self.userTmp;"\\";"/"],"/qtx_dbmaint_",string[.z.i],"_",string "j"$.z.P;
    `loadResult`tmpRoot!(.import.module`dbmaint;tmpRoot)
    }]
  .qtx.after[{[tmpRoot]
    if[not ()~key hsym `$tmpRoot;.os.hdel tmpRoot];
    }]
  .qtx.testCase[`dbmaint1;"load, summary, and Unix file helpers"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary lists public functions";{all `ls`touch`mkdir`rm`cp`head`tail`save`sortOnly in .dbmaint.summary[]}]
    .qtx.shouldTrue[`2;"mkdir, touch, ls, cp, head, tail, rm work end-to-end";{[tmpRoot]
      d:tmpRoot,"/uhelpers";
      .dbmaint.mkdir d;
      f1:d,"/a.txt"; f2:d,"/b.txt";
      .dbmaint.touch f1;
      (hsym `$f1) 0: {"line_",string x} each 1+til 15;
      .dbmaint.cp[f1;f2];
      lst:.dbmaint.ls d;
      h3:.dbmaint.head0[f1;3];
      h10:.dbmaint.head f1;
      t4:.dbmaint.tail0[f2;4];
      t10:.dbmaint.tail f2;
      .dbmaint.rm d;
      rMiss:.dbmaint.rm d;
      (2=count select from lst where mode=`file) and
      (("line_1";"line_2";"line_3")~h3) and (10=count h10) and
      (("line_12";"line_13";"line_14";"line_15")~t4) and (10=count t10) and
      (()~key hsym `$d) and (()~rMiss) and (()~.dbmaint.head0[f1;3]) and (()~.dbmaint.tail0[f1;3])
      }]
    .qtx.shouldFail[`3;"save rejects missing required keys";".dbmaint.save.missing_arg";{.dbmaint.save[enlist[`dir]!enlist `:x;([]a:1 2)]}]
    .qtx.shouldFail[`4;"save rejects unknown storage type";".dbmaint.save.wrong_arg";{.dbmaint.save[`dir`tblName`storage!(`:x;`t;enlist[`type]!enlist `bogus);([]a:1 2)]}]
    .qtx.shouldTrue[`5;"save and sortOnly return template dict on non-dict arg";{(99h=type .dbmaint.save[`;()]) and 99h=type .dbmaint.sortOnly[`;()]}]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint2;"test dbmaint partition + sortOnly"][
    .qtx.before[{[tmpRoot]
      data:`date`sym`time xasc([]date:.z.D + 10#til 3; time:10?.z.T;sym:10?`aaa`bbb`ccc;prx:10?100.0;qty:10?100);
      arg:`dir`tblName`symFile`gz!(`$.bt.print[":%0/db1"] enlist tmpRoot;`trade;`sym1;17 1 0);
      arg:arg,.bt.md[`storage]`type`mode`partitionCol`partAttrCol`sortCol!`partition`auto`date`sym`time;
      :`data`arg!(data;arg)
      }]
    .qtx.should[`0;"create partition db";{[arg;data]
      createdFiles:.dbmaint.save[arg]data;
      :`test`return!enlist[12=count createdFiles;](1#`createdFiles)!enlist createdFiles
      }]
    .qtx.shouldTrue[`1;"Load directory and check symFile";{[arg]
      t ~ key t:.Q.dd . arg`dir`symFile
      }]
    .qtx.should[`2;"check date";{[data;arg]
      d:d where not null d:"D"$string key arg`dir;
      `test`return!(all data[`date] in d;.bt.md[`dates] d)
      }]
    .qtx.should[`3;"check sym column";{[dates;data;arg]
      allFiles:.os.tree arg`dir;
      allFiles:select from allFiles where not child in parent;
      allFiles:select from allFiles where {x~key x}@'fullPath;
      `return`test!enlist[.bt.md[`allFiles] allFiles;] min arg[`symFile]~'{key get x}@'exec fullPath from allFiles where sym like "*sym"
      }]
    .qtx.shouldTrue[`4;"check p attribute";{[allFiles]
      min `p~'{attr get x}@'exec fullPath from allFiles where sym like "*sym"
      }]
    .qtx.shouldTrue[`5;"check compression and sortOnly";{[allFiles;arg;data]
      t:select sym,fullPath from allFiles where fullPath like "*trade*",not sym=`.d;
      t:update compression:{(-21!x)`logicalBlockSize`algorithm`zipLevel}@'fullPath from t;
      .dbmaint.sortOnly[arg] select date from data;
      0=sum sqrt sum s*s:arg[`gz] -/:t`compression
      }]
    .qtx.after[{[arg] .dbmaint.rm arg`dir; if[`dir in key arg`storage;.dbmaint.rm arg[`storage]`dir]}]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint3;"test dbmaint splay + sortOnly"][
    .qtx.before[{[tmpRoot]
      data:`date`sym`time xasc([]date:.z.D + 10#til 3; time:10?.z.T;sym:10?`aaa`bbb`ccc;prx:10?100.0;qty:10?100);
      arg:`dir`tblName`symFile`gz!(`$.bt.print[":%0/db2"] enlist tmpRoot;`trade;`sym2;17 1 0);
      arg:arg,.bt.md[`storage] storage:`type`mode`partitionCol`partAttrCol`sortCol!`splay`auto`date`sym`time;
      :`data`arg!(data;arg)
      }]
    .qtx.should[`0;"create splay db";{[arg;data]
      createdFiles:.dbmaint.save[arg]data;
      :`test`return!enlist[12=count createdFiles;](1#`createdFiles)!enlist createdFiles
      }]
    .qtx.shouldTrue[`1;"Load directory and check symFile";{[arg]
      t ~ key t:.Q.dd . arg`dir`symFile
      }]
    .qtx.should[`2;"check date";{[data;arg]
      d:d where not null d:"D"$string key .Q.dd[arg`dir;`trade];
      `test`return!(all data[`date] in d;.bt.md[`dates] d)
      }]
    .qtx.should[`3;"check sym column";{[dates;data;arg]
      allFiles:.os.tree arg`dir;
      allFiles:select from allFiles where not child in parent;
      allFiles:select from allFiles where {x~key x}@'fullPath;
      `return`test!enlist[.bt.md[`allFiles] allFiles;] min arg[`symFile]~'{key get x}@'exec fullPath from allFiles where sym like "*sym"
      }]
    .qtx.shouldTrue[`4;"check p attribute";{[allFiles]
      min `p~'{attr get x}@'exec fullPath from allFiles where sym like "*sym"
      }]
    .qtx.shouldTrue[`5;"check compression and sortOnly";{[allFiles;arg;data]
      t:select sym,fullPath from allFiles where fullPath like "*trade*",not sym=`.d;
      t:update compression:{(-21!x)`logicalBlockSize`algorithm`zipLevel}@'fullPath from t;
      .dbmaint.sortOnly[arg] select date from data;
      0=sum sqrt sum s*s:arg[`gz] -/:t`compression
      }]
    .qtx.after[{[arg] .dbmaint.rm arg`dir; if[`dir in key arg`storage;.dbmaint.rm arg[`storage]`dir]}]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint4;"test dbmaint flat + sortOnly"][
    .qtx.before[{[tmpRoot]
      data:`date`sym`time xasc([]date:.z.D + 10#til 3; time:10?.z.T;sym:10?`aaa`bbb`ccc;prx:10?100.0;qty:10?100);
      arg:`dir`tblName`symFile`gz!(`$.bt.print[":%0/db3"] enlist tmpRoot;`obk;`sym3;17 1 0);
      arg:arg,.bt.md[`storage] storage:`type`mode`partAttrCol`sortCol!`flat`auto`sym`time;
      :`data`arg!(data;arg)
      }]
    .qtx.should[`0;"create flat db";{[arg;data]
      createdFiles:.dbmaint.save[arg]data;
      :`test`return!enlist[1=count createdFiles;](1#`createdFiles)!enlist createdFiles
      }]
    .qtx.shouldTrue[`1;"Load directory and check symFile";{[arg]
      t ~ key t:.Q.dd . arg`dir`symFile
      }]
    .qtx.should[`2;"check table";{[arg]
      `return`test!enlist[.bt.md[`localData] localData:get t;] {x~key x} t:.Q.dd . arg`dir`tblName
      }]
    .qtx.shouldTrue[`3;"check sorted contents match";{[arg;data;localData]
      all all (`sym`time xasc data) = localData
      }]
    .qtx.shouldTrue[`4;"check p attribute and enum symFile";{[localData;arg]
      (`p~attr localData`sym) and arg[`symFile]~key@\:localData`sym
      }]
    .qtx.shouldTrue[`5;"check compression and sortOnly";{[arg;data]
      z:-21! .Q.dd . arg`dir`tblName;
      .dbmaint.sortOnly[arg] data;
      0=sum sqrt sum s*s:arg[`gz] - z`logicalBlockSize`algorithm`zipLevel
      }]
    .qtx.after[{[arg] .dbmaint.rm arg`dir; if[`dir in key arg`storage;.dbmaint.rm arg[`storage]`dir]}]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint5;"test dbmaint par + sortOnly"][
    .qtx.before[{[tmpRoot]
      data:`date`sym`time xasc([]date:.z.D + 10#til 3; time:10?.z.T;sym:10?`aaa`bbb`ccc;prx:10?100.0;qty:10?100);
      arg:`dir`tblName`symFile`gz!(`$.bt.print[":%0/db4"] enlist tmpRoot;`trade;`sym;17 1 0);
      arg:arg,.bt.md[`storage]storage:`type`mode`dir`partitionCol`partAttrCol`sortCol!(`par;`auto;`$.bt.print[":%0/db5"] enlist tmpRoot;`date;`sym;`time);
      :`data`arg!(data;arg)
      }]
    .qtx.should[`0;"create par db";{[arg;data]
      createdFiles:.dbmaint.save[arg]data;
      :`test`return!enlist[12=count createdFiles;](1#`createdFiles)!enlist createdFiles
      }]
    .qtx.shouldTrue[`1;"Load directory and check symFile";{[arg]
      t ~ key t:.Q.dd . arg`dir`symFile
      }]
    .qtx.shouldTrue[`2;"check par.txt exists";{[arg]
      t~key t:.Q.dd . arg[`dir],`par.txt
      }]
    .qtx.shouldTrue[`3;"check par.txt points to storage dir";{[arg]
      (enlist arg[`storage]`dir) ~ hsym `$read0 .Q.dd . arg[`dir],`par.txt
      }]
    .qtx.shouldTrue[`4;"check partitions exist under storage dir";{[arg;data]
      all data[`date] in "D"$string key arg[`storage]`dir
      }]
    .qtx.shouldTrue[`5;"check compression and sortOnly";{[arg;createdFiles;data]
      t:select from ([]fullPath:createdFiles) where not fullPath like "*.d";
      t:update compression:{(-21!x)`logicalBlockSize`algorithm`zipLevel}@'fullPath from t;
      .dbmaint.sortOnly[arg] select date from data;
      0=sum sqrt sum s*s:arg[`gz] -/:t`compression
      }]
    .qtx.after[{[arg] .dbmaint.rm arg`dir; if[`dir in key arg`storage;.dbmaint.rm arg[`storage]`dir]}]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint6;"generic partition helpers (.dbmaint.part.*) for date, month, year, and int"][
    .qtx.shouldTrue[`0;"valid, cast, dirName, today, and error guards work for date/month/year/int";{
      okValid:(all .dbmaint.part.valid each `date`month`year`int) and not .dbmaint.part.valid `week;
      okCast:(2026.12.19~.dbmaint.part.cast[`date;2026.12.19]) and
             (2026.12m~.dbmaint.part.cast[`month;2026.12m]) and
             (2026.12m~.dbmaint.part.cast[`month;2026.12.19]) and
             (2026j~.dbmaint.part.cast[`year;2026i]) and
             (2026j~.dbmaint.part.cast[`year;2026.12.19]) and
             (2026j~.dbmaint.part.cast[`year;2026.12m]) and
             (42j~.dbmaint.part.cast[`int;42i]);
      okDir:(`2026.12.19~.dbmaint.part.dirName[`date;2026.12.19]) and
            (`2026.12~.dbmaint.part.dirName[`month;2026.12m]) and
            (`2026~.dbmaint.part.dirName[`year;2026]) and
            (`42~.dbmaint.part.dirName[`int;42]);
      okToday:(.z.D~.dbmaint.part.today `date) and (("m"$.z.D)~.dbmaint.part.today `month) and
              (("j"$`year$.z.D)~.dbmaint.part.today `year) and null .dbmaint.part.today `int;
      badT:@[{.dbmaint.part.cast[`bogus;1]};::;{`$x}];
      badY:@[{.dbmaint.part.cast[`year;99]};::;{`$x}];
      badD:@[{.dbmaint.part.cast[`date;0nd]};::;{`$x}];
      okValid and okCast and okDir and okToday and
      (`.dbmaint.part.invalid_type=badT) and (`.dbmaint.part.invalid_value=badY) and (`.dbmaint.part.invalid_value=badD)
      }]
    .qtx.shouldTrue[`1;"part.write (replace + append) and part.read work for month and year HDBs";{[tmpRoot]
      tipeT:2!([]tname:3#`trade;column:`time`sym`px;tipe:"psf");
      hattrT:2!([]tname:3#`trade;column:`time`sym`px;hattr:"Sp*");
      / month HDB: write 2026.12 via date coercion, then append second day
      mhdb:tmpRoot,"/mhdb";
      t1:([]time:2026.12.01D09:30:00.0 2026.12.01D09:31:00.0;sym:`GOOG`AAPL;px:200.0 100.0);
      t2:([]time:enlist 2026.12.02D10:00:00.0;sym:enlist `MSFT;px:enlist 300.0);
      mArg:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir!(mhdb;`month;2026.12.01;`trade;`time`sym`px;tipeT;hattrT;`msym;17 1 0;`replace;tmpRoot,"/marc");
      c1:.dbmaint.part.write[mArg;t1];
      c2:.dbmaint.part.write[mArg,`part`mode!(2026.12.02;`append);t2];
      mPath:.dbmaint.part.path[mhdb;`month;2026.12m;`trade];
      mRead:.dbmaint.part.read[mhdb;`month;2026.12m;`trade;`time`sym`px;get .Q.dd[hsym `$mhdb;`msym]];
      / year HDB: write 2026 via date coercion, verify directory name `2026`
      yhdb:tmpRoot,"/yhdb";
      yArg:`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode!(yhdb;`year;2026.12.19;`trade;`time`sym`px;tipeT;hattrT;`ysym;17 1 0;`replace);
      cy:.dbmaint.part.write[yArg;t1];
      yPath:.dbmaint.part.path[yhdb;`year;2026;`trade];
      yRead:.dbmaint.part.read[yhdb;`year;2026;`trade;`time`sym`px;get .Q.dd[hsym `$yhdb;`ysym]];
      delete msym, ysym from `.;
      (2=c1) and (3=c2) and (`2026.12 in key hsym `$mhdb) and (not ()~key mPath) and (`AAPL`GOOG`MSFT~mRead`sym) and
      (2=cy) and (`2026 in key hsym `$yhdb) and (not ()~key yPath) and (`AAPL`GOOG~yRead`sym)
      }]
    .qtx.shouldTrue[`2;"table.write supports unpartitioned splay & flat (replace/append/enum/hattr) and table.rm cleanly removes each layout";{[tmpRoot]
      tipeT:2!([]tname:(3#`splay_t),3#`flat_t;column:`sym`val`note`sym`val`note;tipe:"sf*sf*");
      hattrT:2!([]tname:(3#`splay_t),3#`flat_t;column:`sym`val`note`sym`val`note;hattr:"p**p**");
      uhdb:tmpRoot,"/uhdb";
      uarc:tmpRoot,"/uarc";
      r1:([]sym:`BBB`AAA;val:2.0 1.0;note:("second";"first"));
      r2:([]sym:enlist `CCC;val:enlist 3.0;note:enlist "third");
      / unpartitioned splay: replace then append
      sArg:`storage`hdbDir`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir!(`splay;uhdb;`splay_t;`sym`val`note;tipeT;hattrT;`usym;17 1 0;`replace;uarc);
      sc1:.dbmaint.table.write[sArg;r1];
      sc2:.dbmaint.table.write[sArg,(enlist `mode)!enlist `append;r2];
      sDir:.Q.dd[hsym `$uhdb;`splay_t];
      sSyms:(get .Q.dd[hsym `$uhdb;`usym]) `long$get .Q.dd[sDir;`sym];
      sAttr:attr get .Q.dd[sDir;`sym];
      / unpartitioned flat: replace then append
      fArg:`storage`hdbDir`tname`cols`tipe`hattr`symFile`gz`mode`archiveDir!(`flat;uhdb;`flat_t;`sym`val`note;tipeT;hattrT;`usym;17 1 0;`replace;uarc);
      fc1:.dbmaint.table.write[fArg;r1];
      fc2:.dbmaint.table.write[fArg,(enlist `mode)!enlist `append;r2];
      fPath:.Q.dd[hsym `$uhdb;`flat_t];
      fTbl:.dbmaint.table.flatRead[fPath;`sym`val`note;get .Q.dd[hsym `$uhdb;`usym]];
      fAttr:attr (get fPath)`sym;
      / partitioned table alongside splay_t/flat_t, then table.rm must only remove target
      pTipe:2!([]tname:2#`part_t;column:`sym`val;tipe:"sf");
      pHattr:2!([]tname:2#`part_t;column:`sym`val;hattr:"p*");
      pArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;uhdb;`date;2026.01.02;`part_t;`sym`val;pTipe;pHattr;`usym;17 1 0;`replace;0b);
      .dbmaint.table.write[pArg;([]sym:`X`Y;val:1.0 2.0)];
      .dbmaint.table.write[pArg,(enlist `part)!enlist 2026.01.03;([]sym:enlist `Z;val:enlist 3.0)];
      rmP:.dbmaint.table.rm[uhdb;`partition;`date;`part_t];
      splayStillThere:not ()~key sDir;
      rmS:.dbmaint.table.rm[uhdb;`splay;`date;`splay_t];
      rmF:.dbmaint.table.rm[uhdb;`flat;`date;`flat_t];
      badSt:@[{.dbmaint.table.write[enlist[`storage]!enlist `bogus;([]a:1 2)]};::;{`$x}];
      delete usym from `.;
      (2=sc1) and (3=sc2) and (`AAA`BBB`CCC~sSyms) and (`p=sAttr) and
      (2=fc1) and (3=fc2) and (`AAA`BBB`CCC~fTbl`sym) and (("first";"second";"third")~fTbl`note) and (`p=fAttr) and
      (2=count rmP) and splayStillThere and (1=count rmS) and (()~key sDir) and (1=count rmF) and (()~key fPath) and
      (`.dbmaint.invalid_storage=badSt)
      }]
    .qtx.shouldTrue[`3;"hardening: isPartDir guards table.rm from non-partition dirs, lowercase 's' secondary hattr sorts cleanly, and replace handles splay<->flat transitions";{[tmpRoot]
      okPd:(.dbmaint.part.isPartDir[`date;`2026.12.20]) and (not .dbmaint.part.isPartDir[`date;`archive]) and
           (.dbmaint.part.isPartDir[`month;`2026.12]) and (not .dbmaint.part.isPartDir[`month;`2026.12.20]) and
           (.dbmaint.part.isPartDir[`year;`2026]) and (not .dbmaint.part.isPartDir[`year;`99]) and
           (.dbmaint.part.isPartDir[`int;`42]) and (not .dbmaint.part.isPartDir[`int;`tmp]);
      hh:tmpRoot,"/hhdb";
      / create a non-partition subfolder `archive/t1` that must NOT be deleted by table.rm[`partition]
      .dbmaint.mkdir hh,"/archive/t1";
      (hsym `$hh,"/archive/t1/keep.txt") 0: enlist "keep";
      tipeT:2!([]tname:3#`t1;column:`time`sym`px;tipe:"psf");
      hattrLowS:2!([]tname:3#`t1;column:`time`sym`px;hattr:"sp*");
      pArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hh;`date;2026.02.01;`t1;`time`sym`px;tipeT;hattrLowS;`hsym1;17 1 0;`replace;0b);
      / unsorted timestamps within same sym -> lowercase 's' must secondary-sort by time ascending
      .dbmaint.table.write[pArg;([]time:2026.02.01D10:00:00.0 2026.02.01D09:00:00.0;sym:`AAA`AAA;px:2.0 1.0)];
      rSort:.dbmaint.part.read[hh;`date;2026.02.01;`t1;`time`sym`px;get .Q.dd[hsym `$hh;`hsym1]];
      rmHit:.dbmaint.table.rm[hh;`partition;`date;`t1];
      arcSurvived:not ()~key hsym `$hh,"/archive/t1/keep.txt";
      / flat -> replace as splay -> replace back as flat on same tname
      fArg:`storage`hdbDir`tname`cols`tipe`hattr`symFile`gz`mode!(`flat;hh;`t1;`time`sym`px;tipeT;hattrLowS;`hsym1;17 1 0;`replace);
      .dbmaint.table.write[fArg;([]time:enlist 2026.02.01D09:00:00.0;sym:enlist `AAA;px:enlist 1.0)];
      .dbmaint.table.write[fArg,(enlist `storage)!enlist `splay;([]time:enlist 2026.02.01D09:00:00.0;sym:enlist `BBB;px:enlist 2.0)];
      isSplayNow:11h=type key .Q.dd[hsym `$hh;`t1];
      .dbmaint.table.write[fArg;([]time:enlist 2026.02.01D09:00:00.0;sym:enlist `CCC;px:enlist 3.0)];
      isFlatAgain:(.Q.dd[hsym `$hh;`t1])~key .Q.dd[hsym `$hh;`t1];
      delete hsym1 from `.;
      okPd and (1.0 2.0~rSort`px) and (1=count rmHit) and arcSurvived and isSplayNow and isFlatAgain
      }]
    .qtx.nil
    ]
  .qtx.testCase[`dbmaint7;"schema evolution: type casting, mem.alter, col.*/table.alter across partition/splay/flat, convertStorage, inspect & rollback"][
    .qtx.shouldTrue[`0;"smart caster handles string parsing, bool, sym, custom fn, overflow detection, safeWiden, and onError fail/null/default";{
      okNull:(0n~.dbmaint.type.nullVal "f") and (""~.dbmaint.type.nullVal "*") and ((`$())~.dbmaint.type.nullVal "S");
      okWiden:(.dbmaint.type.safeWiden["i";"j"]) and (.dbmaint.type.safeWiden["j";"f"]) and (.dbmaint.type.safeWiden["d";"p"]) and (not .dbmaint.type.safeWiden["f";"j"]);
      cStrF:.dbmaint.type.castCol["*";"f";("1.5";"";"2.5");()!()];
      cBadFail:.dbmaint.type.castCol["*";"f";("1.5";"bad";"2.5");enlist[`onError]!enlist `fail];
      cBadNull:.dbmaint.type.castCol["*";"f";("1.5";"bad";"2.5");enlist[`onError]!enlist `null];
      cBadDef:.dbmaint.type.castCol["*";"f";("1.5";"bad";"2.5");`onError`default!(`default;-1.0)];
      cBool:.dbmaint.type.castCol["*";"b";("true";"0";"1b";"false");()!()];
      cBoolFail:.dbmaint.type.castCol["*";"b";("true";"maybe");enlist[`onError]!enlist `fail];
      cToStr:.dbmaint.type.castCol["j";"*";10 20j;()!()];
      cSymS:.dbmaint.type.castCol["s";"S";`a`b;()!()];
      cFn:.dbmaint.type.castCol["f";"j";1.2 2.8;enlist[`fn]!enlist {floor x*10}];
      cOvFail:.dbmaint.type.castCol["j";"h";10 999999j;enlist[`onError]!enlist `fail];
      cOvDef:.dbmaint.type.castCol["j";"h";10 999999j;`onError`default!(`default;-1h)];
      okNull and okWiden and
      (cStrF`ok) and (1.5 0n 2.5~cStrF`vec) and (0=cStrF`coerced) and
      (not cBadFail`ok) and (cBadNull`ok) and (1.5 0n 2.5~cBadNull`vec) and (1=cBadNull`coerced) and
      (cBadDef`ok) and (1.5 -1.0 2.5~cBadDef`vec) and (1=cBadDef`coerced) and
      (cBool`ok) and (1010b~cBool`vec) and (not cBoolFail`ok) and
      (cToStr`ok) and (("10";"20")~cToStr`vec) and
      (cSymS`ok) and ((enlist `a;enlist `b)~cSymS`vec) and
      (cFn`ok) and (12 28j~cFn`vec) and
      (not cOvFail`ok) and (cOvDef`ok) and (10 -1h~cOvDef`vec)
      }]
    .qtx.shouldTrue[`1;"mem.alter applies addCol, renameCol, castCol, copyCol, fnCol, setDefault(fillNulls), setAttr, reorderCols, and dropCol";{
      t0:([]time:2026.01.01D09:00:00.0 2026.01.01D09:01:00.0;sym:`AAA`BBB;px:("10.5";"20.0");qty:10 0Nj);
      ops:(
        `op`col`tipe`default`after!(`addCol;`fee;"f";0.01;`px);
        `op`oldCol`newCol!(`renameCol;`px;`price);
        `op`col`tipe!(`castCol;`price;"f");
        `op`srcCol`dstCol!(`copyCol;`price;`raw_price);
        `op`col`fn!(`fnCol;`price;{x*2.0});
        `op`col`default`fillNulls!(`setDefault;`qty;5j;1b);
        `op`col`rattr!(`setAttr;`sym;"g");
        `op`cols!(`reorderCols;`time`sym`price`raw_price`fee`qty);
        `op`col!(`dropCol;`raw_price)
        );
      res:.dbmaint.mem.alter[t0;ops;()!()];
      t1:res`tbl; m1:res`meta;
      (`time`sym`price`fee`qty~cols t1) and (21.0 40.0~t1`price) and (0.01 0.01~t1`fee) and
      (10 5j~t1`qty) and (`g=attr t1`sym) and (1=res`coerced) and (0.01~m1[`defaults]`fee) and (5j~m1[`defaults]`qty)
      }]
    .qtx.shouldTrue[`2;"table.alter and col.* migrate partitioned, splayed, and flat HDB tables atomically with dryRun, parts filter, and inspect";{[tmpRoot]
      ehdb:tmpRoot,"/evhdb";
      tipeT:2!([]tname:(3#`p_t),(3#`s_t),3#`f_t;column:`time`sym`px`time`sym`px`time`sym`px;tipe:"ps*ps*ps*");
      hattrT:2!([]tname:(3#`p_t),(3#`s_t),3#`f_t;column:`time`sym`px`time`sym`px`time`sym`px;hattr:"Sp*Sp*Sp*");
      r1:([]time:2026.03.01D09:00:00.0 2026.03.01D09:01:00.0;sym:`AAPL`GOOG;px:("100.5";"bad"));
      r2:([]time:enlist 2026.03.02D09:00:00.0;sym:enlist `MSFT;px:enlist "300.0");
      / write 2 partitions, 1 splay, 1 flat
      pArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;ehdb;`date;2026.03.01;`p_t;`time`sym`px;tipeT;hattrT;`evsym;17 1 0;`replace;0b);
      .dbmaint.table.write[pArg;r1];
      .dbmaint.table.write[pArg,(enlist `part)!enlist 2026.03.02;r2];
      sArg:`storage`hdbDir`tname`cols`tipe`hattr`symFile`gz`mode!(`splay;ehdb;`s_t;`time`sym`px;tipeT;hattrT;`evsym;17 1 0;`replace);
      .dbmaint.table.write[sArg;r1];
      fArg:`storage`hdbDir`tname`cols`tipe`hattr`symFile`gz`mode!(`flat;ehdb;`f_t;`time`sym`px;tipeT;hattrT;`evsym;17 1 0;`replace);
      .dbmaint.table.write[fArg;r1];
      / pre-flight fail must NOT modify any partition on disk!
      failCast:@[{.dbmaint.col.cast[x;`px;"f";enlist[`onError]!enlist `fail]};pArg;{`$x}];
      insPre:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ehdb;`partition;`date;`p_t;`evsym);
      / partial structural alter must be rejected on partitioned table
      partGuard:@[{.dbmaint.table.alter[x;enlist `op`col`tipe!(`addCol;`extra;"j");enlist[`parts]!enlist enlist 2026.03.01]};pArg;{`$x}];
      / dryRun preview leaves disk untouched
      dr:.dbmaint.table.alter[pArg;(`op`col`tipe`default!(`addCol;`fee;"f";0.002);`op`col`tipe`onError`default!(`castCol;`px;"f";`default;0.0));enlist[`dryRun]!enlist 1b];
      insAfterDry:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ehdb;`partition;`date;`p_t;`evsym);
      / real batch alter on partitioned table (addCol + castCol with default + renameCol + copyCol + reorder + dropCol)
      opsP:(
        `op`col`tipe`default!(`addCol;`fee;"f";0.002);
        `op`col`tipe`onError`default!(`castCol;`px;"f";`default;0.0);
        `op`oldCol`newCol!(`renameCol;`px;`price);
        `op`srcCol`dstCol!(`copyCol;`price;`orig_price);
        `op`cols!(`reorderCols;`time`sym`price`fee`orig_price);
        `op`col!(`dropCol;`orig_price)
        );
      raP:.dbmaint.table.alter[pArg;opsP;()!()];
      / data-only fnCol with parts filter on 2026.03.02 only!
      pArg2:pArg,`cols`tipeStr`hattrStr!(`time`sym`price`fee;"psff";"Sp**");
      rfP:.dbmaint.col.fn[pArg2;`fee;{x*10.0};enlist[`parts]!enlist enlist 2026.03.02];
      symV:get .Q.dd[hsym `$ehdb;`evsym];
      rd1:.dbmaint.part.read[ehdb;`date;2026.03.01;`p_t;`time`sym`price`fee;symV];
      rd2:.dbmaint.part.read[ehdb;`date;2026.03.02;`p_t;`time`sym`price`fee;symV];
      / alter splay and flat tables too + setAttr + fill
      .dbmaint.col.add[sArg;`venue;"s";`poly];
      sArg2:sArg,`cols`tipeStr`hattrStr!(`time`sym`px`venue;"ps*s";"Sp**");
      .dbmaint.col.cast[sArg2;`px;"f";`onError`default!(`null;0n)];
      sArg3:sArg2,(enlist `tipeStr)!enlist "psfs";
      .dbmaint.col.fill[sArg3;`px;99.0];
      .dbmaint.col.setAttr[sArg3;`venue;"g"];
      .dbmaint.col.copy[sArg3,(enlist `hattrStr)!enlist "Sp*g";`px;`px_copy];
      sArg4:sArg3,`cols`tipeStr`hattrStr!(`time`sym`px`venue`px_copy;"psfsf";"Sp*g*");
      .dbmaint.col.rename[sArg4;`px_copy;`px_bak];
      sArg5:sArg4,(enlist `cols)!enlist `time`sym`px`venue`px_bak;
      .dbmaint.col.reorder[sArg5;`time`sym`venue`px`px_bak];
      sArg6:sArg5,`cols`tipeStr`hattrStr!(`time`sym`venue`px`px_bak;"pssff";"Spg**");
      .dbmaint.col.drop[sArg6;`px_bak];
      sRead:flip `time`sym`venue`px!{.dbmaint.part.readCol[x;.Q.dd[y;z]]}[get .Q.dd[hsym `$ehdb;`evsym];.Q.dd[hsym `$ehdb;`s_t];] each `time`sym`venue`px;
      sVenueAttr:attr get .Q.dd[hsym `$ehdb;(`s_t;`venue)];
      / alter flat table
      .dbmaint.table.alter[fArg;(`op`col`tipe`onError`default!(`castCol;`px;"f";`default;-1.0);`op`oldCol`newCol!(`renameCol;`px;`price);`op`col`tipe`default!(`addCol;`flag;"b";1b));()!()];
      fRead:.dbmaint.table.flatRead[.Q.dd[hsym `$ehdb;`f_t];`time`sym`price`flag;get .Q.dd[hsym `$ehdb;`evsym]];
      / inspect verifies consistency & no leftover .dbmaint_bak
      insAfter:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ehdb;`partition;`date;`p_t;`evsym);
      noBak:()~key .Q.dd[hsym `$ehdb;`.dbmaint_bak];
      delete evsym from `.;
      (`.dbmaint.cast_failed=failCast) and ("ps*"~insPre`tipes) and (`.dbmaint.partial_structural_alter=partGuard) and
      (dr`dryRun) and (1=dr`coercedRows) and (3=dr`rowsAffected) and ("ps*"~insAfterDry`tipes) and
      (raP`ok) and (2=count raP`partsAffected) and (1=raP`coercedRows) and (1=count rfP`partsAffected) and
      (100.5 0.0~rd1`price) and (0.002 0.002~rd1`fee) and (300.0~first rd2`price) and (0.02~first rd2`fee) and
      (100.5 99.0~sRead`px) and (`poly`poly~sRead`venue) and (`g=sVenueAttr) and
      (100.5 -1.0~fRead`price) and (11b~fRead`flag) and
      (insAfter`consistent) and (`time`sym`price`fee~insAfter`cols) and ("psff"~insAfter`tipes) and noBak
      }]
    .qtx.shouldTrue[`3;"convertStorage migrates partition -> splay (keepPartCol) -> flat -> partition (partCol & partVal) cleanly";{[tmpRoot]
      chdb:tmpRoot,"/convhdb";
      tipeT:2!([]tname:3#`ct;column:`time`sym`px;tipe:"psf");
      hattrT:2!([]tname:3#`ct;column:`time`sym`px;hattr:"Sp*");
      pArg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;chdb;`date;2026.04.01;`ct;`time`sym`px;tipeT;hattrT;`csym;17 1 0;`replace;0b);
      .dbmaint.table.write[pArg;([]time:enlist 2026.04.01D09:00:00.0;sym:enlist `A;px:enlist 10.0)];
      .dbmaint.table.write[pArg,(enlist `part)!enlist 2026.04.02;([]time:enlist 2026.04.02D09:00:00.0;sym:enlist `B;px:enlist 20.0)];
      / 1. partition -> splay (preserving date column)
      c1:.dbmaint.table.convertStorage[pArg;`splay;enlist[`keepPartCol]!enlist 1b];
      ins1:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(chdb;`splay;`date;`ct;`csym);
      oldPartsGone:0=count .dbmaint.table.partDirs[chdb;`date;`ct];
      / 2. splay -> flat
      sArg:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`symFile`gz!(`splay;chdb;`date;`ct;`date`time`sym`px;"dpsf";"*Sp*";`csym;17 1 0);
      c2:.dbmaint.table.convertStorage[sArg;`flat;()!()];
      ins2:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(chdb;`flat;`date;`ct;`csym);
      / 3. flat -> partition (auto-deriving from date col & dropping date col from partition schema)
      fArg:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`symFile`gz!(`flat;chdb;`date;`ct;`date`time`sym`px;"dpsf";"*Sp*";`csym;17 1 0);
      c3:.dbmaint.table.convertStorage[fArg;`partition;enlist[`partCol]!enlist `date];
      ins3:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(chdb;`partition;`date;`ct;`csym);
      flatGone:()~key .Q.dd[hsym `$chdb;`ct];
      / 4. partition -> flat (keepPartCol:0b) -> partition via partCol:`time (timestamp -> date!)
      c4:.dbmaint.table.convertStorage[pArg;`flat;enlist[`keepPartCol]!enlist 0b];
      fArg2:`storage`hdbDir`ptype`tname`cols`tipeStr`hattrStr`symFile`gz!(`flat;chdb;`date;`ct;`time`sym`px;"psf";"Sp*";`csym;17 1 0);
      c5:.dbmaint.table.convertStorage[fArg2;`partition;enlist[`partCol]!enlist `time];
      ins5:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(chdb;`partition;`date;`ct;`csym);
      delete csym from `.;
      (c1`ok) and (`date`time`sym`px~ins1`cols) and (2=ins1`totalRows) and oldPartsGone and
      (c2`ok) and (`flat=ins2`storage) and (2=ins2`totalRows) and
      (c3`ok) and (`2026.04.01`2026.04.02~ins3`parts) and (`time`sym`px~ins3`cols) and flatGone and
      (c4`ok) and (c5`ok) and (`2026.04.01`2026.04.02~ins5`parts) and (2=ins5`totalRows)
      }]
    .qtx.shouldTrue[`4;"hardening: castAtom char/bool/list guards, 0-row S-col .Q.chk inspect, combined alter+convertStorage dryRun & rollback, and safe unsorted mem setAttr";{[tmpRoot]
      / 1. castAtom edge cases: char "0" -> 0b (not 1b!), enlist "1" -> 1b, list/multi-char fail
      okBoolAtom:(0b~.dbmaint.type.castAtom["b";"0"]) and (1b~.dbmaint.type.castAtom["b";"1"]) and (1b~.dbmaint.type.castAtom["b";enlist "1"]) and (0b~.dbmaint.type.castAtom["b";enlist "0"]);
      badListCast:@[{.dbmaint.type.castAtom["j";1 2j]};::;{`$x}];
      badCharCast:@[{.dbmaint.type.castAtom["c";"ab"]};::;{`$x}];
      badOpsErr:@[{.dbmaint.mem.alter[([]a:1 2j);enlist `notADict;()!()]};::;{`$x}];
      badOpErr:@[{.dbmaint.mem.alter[([]a:1 2j);(`notADict;`op`col`tipe!(`addCol;`b;"j"));()!()]};::;{`$x}];
      / 2. unsorted mem setAttr `s#/`u# does not crash
      unsortRes:.dbmaint.mem.alter[([]k:3 1 1j);enlist `op`col`rattr!(`setAttr;`k;"s");()!()];
      / 3. 0-row .Q.chk partition with 'S' column must NOT trigger false-positive drift in inspect
      shdb:tmpRoot,"/shdb";
      sTipe:2!([]tname:2#`st_s;column:`sym`tags;tipe:"sS");
      sHattr:2!([]tname:2#`st_s;column:`sym`tags;hattr:"p*");
      p1Arg:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;shdb;`date;2026.05.01;`st_s;`sym`tags;sTipe;sHattr;`ssym;17 1 0;`replace;0b);
      .dbmaint.table.write[p1Arg;([]sym:`A`B;tags:(`x`y;enlist `z))];
      / second partition with 0 rows (simulating .Q.chk)
      .dbmaint.table.write[p1Arg,(enlist `part)!enlist 2026.05.02;([]sym:`$();tags:())];
      insS:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(shdb;`partition;`date;`st_s;`ssym);
      / 4. combined alter (addCol + renameCol) + convertStorage: dryRun, failed rollback, and live success
      ch2:tmpRoot,"/combhdb";
      cTipe:2!([]tname:2#`comb;column:`dt`px;tipe:"df");
      cHattr:2!([]tname:2#`comb;column:`dt`px;hattr:"**");
      cArg:`storage`hdbDir`ptype`tname`cols`tipe`hattr`symFile`gz`mode!(`splay;ch2;`date;`comb;`dt`px;cTipe;cHattr;`csym2;17 1 0;`replace);
      .dbmaint.table.write[cArg;([]dt:2026.06.01 2026.06.02;px:10.0 20.0)];
      combOps:(`op`col`tipe`default!(`addCol;`fee;"f";0.5);`op`oldCol`newCol!(`renameCol;`px;`price);`op`storage`partCol!(`convertStorage;`partition;`dt));
      / dryRun succeeds without touching disk!
      cDry:.dbmaint.table.alter[cArg;combOps;enlist[`dryRun]!enlist 1b];
      insBeforeLive:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ch2;`splay;`date;`comb;`csym2);
      / bad convertStorage (nonexistent partCol) must fail cleanly before mutating disk!
      badCombOps:(`op`col`tipe`default!(`addCol;`fee;"f";0.5);`op`storage`partCol!(`convertStorage;`partition;`no_such_col));
      badCombErr:.[{[a;b] .dbmaint.table.alter[a;b;()!()]};(cArg;badCombOps);{`$x}];
      insAfterFail:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ch2;`splay;`date;`comb;`csym2);
      / live combined alter + convertStorage succeeds!
      cLive:.dbmaint.table.alter[cArg;combOps;()!()];
      insAfterLive:.dbmaint.table.inspect `hdbDir`storage`ptype`tname`symFile!(ch2;`partition;`date;`comb;`csym2);
      noBakLeft:()~key .Q.dd[hsym `$ch2;`.dbmaint_bak];
      delete ssym, csym2 from `.;
      okBoolAtom and (`.dbmaint.cast_failed=badListCast) and (`.dbmaint.cast_failed=badCharCast) and (`.dbmaint.invalid_ops=badOpsErr) and (`.dbmaint.invalid_op=badOpErr) and
      (3=count unsortRes`tbl) and (insS`consistent) and ("sS"~insS`tipes) and
      (cDry`dryRun) and (`partition=cDry`storageAfter) and (`dt`px~insBeforeLive`cols) and
      (`.dbmaint.unknown_column=badCombErr) and (`dt`px~insAfterFail`cols) and
      (cLive`ok) and (`partition=cLive`storageAfter) and (`2026.06.01`2026.06.02~insAfterLive`parts) and (`dt`price`fee~insAfterLive`cols) and noBakLeft
      }]
    .qtx.shouldTrue[`5;"streaming writeFromSplay matches part.write bit-for-bit (sym+time sort, S-list, p-attr, gz, 0-row)";{[tmpRoot]
      / Build unsorted multi-column staging splay with out-of-order time & sym plus nested S column
      n:200;
      raw:([]time:2026.12.23D00:00:00.0 + 1000000000j * (n?50); sym:n?`SOL`BTC`ETH`USDC; px:n?100f; qty:n?1000j; tags:{(1+x mod 2)?`t1`t2`t3} each til n);
      stDir:tmpRoot,"/st_splay";
      stArg:`dir`tblName`symFile`gz!(`$.bt.print[":%0"] enlist stDir;`bbo;`stsym;17 1 0);
      stArg:stArg,.bt.md[`storage]`type`mode!`splay`auto;
      .dbmaint.save[stArg] raw;
      stSym:get .Q.dd[hsym `$stDir;`stsym];
      cs:`time`sym`px`qty`tags;
      tTipe:2!([]tname:5#`bbo;column:cs;tipe:"psfjS");
      tHattr:2!([]tname:5#`bbo;column:cs;hattr:"sp***");
      hdbA:tmpRoot,"/hdb_mem"; hdbB:tmpRoot,"/hdb_stream";
      wA:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hdbA;`date;2026.12.23;`bbo;cs;tTipe;tHattr;`symA;17 1 0;`replace;0b);
      wB:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hdbB;`date;2026.12.23;`bbo;cs;tTipe;tHattr;`symB;17 1 0;`replace;0b);
      / Write via classic part.write vs new streaming writeFromSplay
      nA:.dbmaint.part.write[wA;raw];
      nB:.dbmaint.part.writeFromSplay[wB;.Q.dd[hsym `$stDir;`bbo];stSym];
      symA:get .Q.dd[hsym `$hdbA;`symA];
      symB:get .Q.dd[hsym `$hdbB;`symB];
      tA:.dbmaint.part.read[hdbA;`date;2026.12.23;`bbo;cs;symA];
      tB:.dbmaint.part.read[hdbB;`date;2026.12.23;`bbo;cs;symB];
      pAttrB:attr get .Q.dd[hsym `$hdbB;(`2026.12.23;`bbo;`sym)];
      gzB:(-21! .Q.dd[hsym `$hdbB;(`2026.12.23;`bbo;`px)])`logicalBlockSize`algorithm`zipLevel;
      / Also verify 0-row staging splay succeeds cleanly
      st0Dir:tmpRoot,"/st0_splay";
      .dbmaint.save[`dir`tblName`symFile`gz`storage!(`$.bt.print[":%0"] enlist st0Dir;`bbo;`stsym0;17 1 0;`type`mode!`splay`auto)] 0#raw;
      n0:.dbmaint.part.writeFromSplay[wB,(enlist `part)!enlist 2026.12.24;.Q.dd[hsym `$st0Dir;`bbo];get .Q.dd[hsym `$st0Dir;`stsym0]];
      delete stsym, stsym0, symA, symB from `.;
      (nA=n) and (nB=n) and (tA~tB) and (`p=pAttrB) and (17 1 0i~gzB) and (n0=0j)
      }]
    .qtx.shouldTrue[`6;"int-partitioned staging chunks: listChunks numeric order, readChunks, and writeFromChunks match part.write bit-for-bit (incl. empty chunk, * and S cols, append mode)";{[tmpRoot]
      n:180;
      raw:([]time:2026.12.24D00:00:00.0 + 1000000000j * (n?60); sym:n?`SOL`BTC`ETH`USDC; px:n?100f; note:{ "n_",string x } each til n; tags:{(1+x mod 2)?`a`b`c} each til n);
      cs:`time`sym`px`note`tags;
      tTipe:2!([]tname:5#`bbo;column:cs;tipe:"psf*S");
      tHattr:2!([]tname:5#`bbo;column:cs;hattr:"sp***");
      stDir:tmpRoot,"/st_chunks/2026.12.24";
      / Write 3 chunks with non-lexicographic numbers (0, 2, 10) including an empty middle chunk 2
      wC:`hdbDir`ptype`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(stDir;`int;`bbo;cs;tTipe;tHattr;`csym;17 1 0;`replace;0b);
      .dbmaint.part.write[wC,(enlist `part)!enlist 0j; 90#raw];
      .dbmaint.part.write[wC,(enlist `part)!enlist 2j; 0#raw];
      .dbmaint.part.write[wC,(enlist `part)!enlist 10j; 90_raw];
      chList:.dbmaint.part.listChunks[stDir;`bbo];
      stSym:get .Q.dd[hsym `$stDir;`csym];
      srcDirs:{[sd;c] .Q.dd[hsym `$sd;(c;`bbo)]}[stDir;] each chList;
      rc:.dbmaint.part.readChunks[srcDirs;cs;stSym];
      / Compare streaming writeFromChunks vs direct part.write
      hdbA:tmpRoot,"/hdb_c_mem"; hdbB:tmpRoot,"/hdb_c_stream";
      wA:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hdbA;`date;2026.12.24;`bbo;cs;tTipe;tHattr;`symCA;17 1 0;`replace;0b);
      wB:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hdbB;`date;2026.12.24;`bbo;cs;tTipe;tHattr;`symCB;17 1 0;`replace;0b);
      nA:.dbmaint.part.write[wA;raw];
      nB:.dbmaint.part.writeFromChunks[wB;srcDirs;stSym];
      tA:.dbmaint.part.read[hdbA;`date;2026.12.24;`bbo;cs;get .Q.dd[hsym `$hdbA;`symCA]];
      tB:.dbmaint.part.read[hdbB;`date;2026.12.24;`bbo;cs;get .Q.dd[hsym `$hdbB;`symCB]];
      pAttrB:attr get .Q.dd[hsym `$hdbB;(`2026.12.24;`bbo;`sym)];
      / Verify append mode on writeFromChunks
      nApp:.dbmaint.part.writeFromChunks[wB,(enlist `mode)!enlist `append;enlist first srcDirs;stSym];
      delete csym, symCA, symCB from `.;
      (`0`2`10~chList) and (n=count rc) and (nA=n) and (nB=n) and (tA~tB) and (`p=pAttrB) and (nApp=270j)
      }]
    .qtx.shouldTrue[`7;"defaultZd, parseZd, physBytes, and atomic hdb.recompress preserve scalar and nested (#) data and attributes";{
      zd:.dbmaint.defaultZd[];
      p1:.dbmaint.parseZd["17 5 1";17 1 0];
      p2:.dbmaint.parseZd[17 5 3f;17 1 0];
      pBad:.dbmaint.parseZd["99 9 9";17 1 0];
      / Build a date-partitioned table with 17 1 0 (qipc) incl. nested string (*) column (note + note#) and recompress to defaultZd
      tmpRoot:.self.normPath[.self.userTmp],"/dbmaint_recomp_",string[.z.i],"_",string "j"$.z.P;
      hdbR:tmpRoot,"/hdb";
      cs:`time`sym`px`sz`note;
      tTipe:2!([]tname:5#`bbo;column:cs;tipe:"psff*");
      tHattr:2!([]tname:5#`bbo;column:cs;hattr:"sp***");
      n:20000j;
      raw:([]time:2026.12.24D00:00:00.000000000 + 1000000000j*til n; sym:n#`AAA`BBB`CCC; px:100f + 0.01f*til n; sz:10f + (til n) mod 50; note:{"trade_id_payload_",string x} each til n);
      w0:`storage`hdbDir`ptype`part`tname`cols`tipe`hattr`symFile`gz`mode`runChk!(`partition;hdbR;`date;2026.12.24;`bbo;cs;tTipe;tHattr;`symRC;17 1 0;`replace;0b);
      .dbmaint.part.write[w0;raw];
      beforeTbl:.dbmaint.part.read[hdbR;`date;2026.12.24;`bbo;cs;get .Q.dd[hsym `$hdbR;`symRC]];
      dry:.dbmaint.hdb.recompress[hdbR;`zd`dryRun!(zd;1b)];
      r1:.dbmaint.hdb.recompress[hdbR;`zd`minBytes!(zd;1024j)];
      r2:.dbmaint.hdb.recompress[hdbR;`zd`minBytes!(zd;1024j)];
      afterTbl:.dbmaint.part.read[hdbR;`date;2026.12.24;`bbo;cs;get .Q.dd[hsym `$hdbR;`symRC]];
      pAttr:attr get .Q.dd[hsym `$hdbR;(`2026.12.24;`bbo;`sym)];
      phys:.dbmaint.io.physBytes .Q.dd[hsym `$hdbR;(`2026.12.24;`bbo;`time)];
      noTmp:0=count (key .Q.dd[hsym `$hdbR;(`2026.12.24;`bbo)]) where (string key .Q.dd[hsym `$hdbR;(`2026.12.24;`bbo)]) like "*.recomp.tmp*";
      hashAlgo:(-21! .Q.dd[hsym `$hdbR;(`2026.12.24;`bbo;`$"note#")])`algorithm;
      delete symRC from `.;
      .dbmaint.rm tmpRoot;
      (3=count zd) and (17 5 1~p1) and (17 5 3~p2) and (17 1 0~pBad) and
      (all r1`ok) and (0<count dry) and (beforeTbl~afterTbl) and (`p=pAttr) and (0<phys) and noTmp and
      ($[5=zd 1;(5i=hashAlgo) and (0<count select from r1 where action=`recompress) and (0=count select from r2 where action=`recompress);1b])
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
