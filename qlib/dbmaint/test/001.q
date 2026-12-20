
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
  .qtx.nil
  ;
