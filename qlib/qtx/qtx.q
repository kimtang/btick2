
d)lib %btick2%/qlib/qtx/qtx.q
 Library for testing. It supports parameter injection.
 q).import.module`qtx 
 q).import.module`btick2.qtx
 q).import.module"%btick2%/qlib/qtx/qtx.q"


.qtx.con:1!flip`auid`repo`root`lib`file`tag`uid`desc0`argument`before`after`testCase_uid`testCase_desc0`testCase_argument`testCase_before`testCase_after`testCase_test_mode`testCase_test_uid`testCase_test_desc0`testCase_test_data!();

.qtx.res:flip`sha`auid`pass`status`stime`etime`dtime`error`result`arg`body`used`heap`peak`wmax`mmap`mphy`syms`symw!();

.qtx.loadErrors:flip`repo`root`lib`file`fullPath`error!();

if[()~key `.qtx.autoRun;.qtx.autoRun:1b];
if[()~key `.qtx.updateData;.qtx.updateData:0b];

.qtx.reset:{
 .qtx.con:0#.qtx.con;
 .qtx.res:0#.qtx.res;
 .qtx.loadErrors:0#.qtx.loadErrors;
 }

d).qtx.reset
 Reset registered test suites, results, and load errors.
 q) .qtx.reset[]

.qtx.roots:{$[`roots in key `.import;get `.import.roots;enlist`qlib]}

d).qtx.roots
 Return active module root directories (defaults to enlist `qlib until .import.roots is set)
 q) .qtx.roots[]

.qtx.summary1:{[repoName;rootName]
 base:`$.bt.print[":%path%/%root%"] `path`root!(.import.repository.con repoName;rootName);
 if[()~key base;:()];
 allFolder:.os.treen[1]base;
 allFolder:select from allFolder where not sym in (`.dignore,base);
 allFolder:raze {update lib:x[`sym] from select from .os.treen[1;x`fullPath] where sym=`test}@'allFolder;
 allFolder:raze {update lib:x`lib from select from .os.treen[1;x`fullPath] where sym like "*.q"}@'allFolder;
 if[(0=count allFolder) or ()~allFolder;:()];
 select repo:repoName,root:rootName,lib,file:{first ` vs x}@'sym,fullPath:`$1_/:string fullPath from allFolder
 }

.qtx.summary0:{[x]
 r:raze .qtx.summary1[x;]@'.qtx.roots[];
 if[0=count r;:flip`repo`root`lib`file`fullPath!"sssss"$\:()];
 r
 }

.qtx.summary:{[x]
 if[max x~/:(`;::);x:()];
 if[10h=type x;x:.util.parsec x];
 allFolder:raze .qtx.summary0@'key .import.repository.con;
 if[0=count allFolder;:flip`repo`root`lib`file`fullPath!"sssss"$\:()];
 ?[allFolder;x;0b;()!()]
 }

d).qtx.summary
 Give a summary of available test files
 q) .qtx.summary "repo=`btick2,lib=`os"
 q) .qtx.summary[]


.qtx.module:{[filter] .qtx.module0 .qtx.summary filter }


d).qtx.module
 Load the given tests and record any load errors in .qtx.loadErrors
 q) .qtx.module "repo=`btick2,lib=`os"


.qtx.module0:{[x]
 if[0=count x;:.qtx.con];
 {[row]
   row:(`repo`root`lib`file`fullPath!``qlib```),row;
   r:@[{system x;`ok`error!(1b;`)};.bt.print["l %fullPath%"]row;{`ok`error!(0b;`$x)}];
   if[not r`ok;
     `.qtx.loadErrors insert `repo`root`lib`file`fullPath`error!(row`repo;row`root;row`lib;row`file;row`fullPath;r`error);
     ];
   }@'x;
 .qtx.con
 }

d).qtx.module0
 Load test files from a summary table and capture load errors into .qtx.loadErrors
 q) .qtx.module0 .qtx.summary "repo=`btick2,lib=`qtx"


.qtx.getCwd:{c:.self.getCwd[]; $[0h=type c;first c;c]}

.qtx.setCwd:{[d] if[0=count d;:()]; @[system;.bt.print["cd %0"] enlist d;{()}]}

.qtx.flat:{[testSuite]
 tc:testSuite`testCase;
 if[(0=count tc) or ()~tc;:0#0!.qtx.con];
 tc:select from tc where 0<count@'test;
 if[0=count tc;:0#0!.qtx.con];
 cls:`$"testCase_",/: string cols testCase:raze(delete test from tc){x,/:y}'{(`$"test_",/:string cols x) xcol x}@'tc`test;
 `auid xcols update auid:.Q.dd'[uid;flip (testCase_uid;testCase_test_uid)] from (delete testCase from testSuite),/: cls xcol testCase
 }

.qtx.testSuiter:{[uid;metaData;desc0;tail]
 r:.qtx.testSuite[uid;metaData;desc0;tail];
 if[not .qtx.autoRun;:r];
 .qtx.rsummary0 .qtx.execute[r] lj 1!r
 }

d).qtx.testSuiter
 Register a test suite into .qtx.con and auto-execute it when .qtx.autoRun is 1b (interactive REPL)
 q) .qtx.testSuiter[`s1;`repo`lib`file!`btick2`qtx`001;"suite"].qtx.testCase[`tc1;"tc1"][.qtx.shouldTrue[`0;"ok";{1b}].qtx.nil].qtx.nil

.qtx.testSuite:{[uid;metaData;desc0;tail]
 `.qtx.con upsert r:.qtx.testSuite0[uid;metaData;desc0;tail];
 :r
 }

d).qtx.testSuite
 Register a test suite into .qtx.con without executing it
 q) .qtx.testSuite[`s1;`repo`lib`file!`btick2`qtx`001;"suite"].qtx.testCase[`tc1;"tc1"][.qtx.shouldTrue[`0;"ok";{1b}].qtx.nil].qtx.nil

.qtx.testSuite0:{[uid;metaData;desc0;tail] .qtx.flat .qtx.testSuite1[uid;metaData;desc0;tail]}

d).qtx.testSuite0
 Build a flattened test suite table purely without mutating .qtx.con
 q) .qtx.testSuite0[`s1;`repo`lib`file!`btick2`qtx`001;"suite"].qtx.testCase[`tc1;"tc1"][.qtx.shouldTrue[`0;"ok";{1b}].qtx.nil].qtx.nil

.qtx.testSuite1:{[uid;metaData;desc0;tail]
 tail:flip[`type`data!(`argument`before`after;(()!();::;::))],tail;
 testCase:raze{enlist x }@' exec data from ?[tail;enlist(=;`type;enlist `testCase);0b;]();
 argument:raze exec data from ?[tail;enlist(=;`type;enlist`argument);0b;]();
 before:last exec data from ?[tail;enlist(=;`type;enlist`before);0b;](); 
 after:last exec data from ?[tail;enlist(=;`type;enlist`after);0b;]();
 metaData:(`repo`root`lib`file`tag!(`;`qlib;`;`;`unit)),metaData;
 :metaData,`uid`desc0`testCase`argument`before`after!(uid;desc0;testCase;argument;before;after)
 }

.qtx.testCase:{[uid;desc0;innerTail;outerTail]
 innerTail:flip[`type`data!(`argument`before`after;(()!();::;::))],innerTail;
 test:raze{enlist x }@' exec data from ?[innerTail;enlist(=;`type;enlist `test);0b;]();
 argument:raze exec data from ?[innerTail;enlist(=;`type;enlist`argument);0b;]();
 before:last exec data from ?[innerTail;enlist(=;`type;enlist`before);0b;](); 
 after:last exec data from ?[innerTail;enlist(=;`type;enlist`after);0b;]();  
 t:`type`data!enlist[`testCase;] `uid`desc0`test`argument`before`after!(uid;desc0;test;argument;before;after); 
 enlist[t],outerTail 
 }

d).qtx.testCase
 Define a test case grouping assertions, hooks, and scoped arguments inside a test suite
 q) .qtx.testCase[`tc1;"check math"][.qtx.shouldEq[`0;"add";2;{1+1}].qtx.nil].qtx.nil


.qtx.nil:flip`type`data!()

.qtx.out:{[ret;pass] `return`test!(ret;pass)}

d).qtx.out
 Build return dictionary for .qtx.should assertions
 q) .qtx.out[`a`b!1 2;1b]

.qtx.skipNow:{[reason] '`$.bt.print["qtx.skip:%0"] enlist $[10h=type reason;reason;string reason]}

d).qtx.skipNow
 Signal a runtime skip from inside a test assertion body
 q) .qtx.skipNow"pykx not installed"

.qtx.isSkipErr:{[err] if[10h=type err;:err like "qtx.skip:*"]; if[not -11h=type err;:0b]; (not null err) and (string err) like "qtx.skip:*"}

.qtx.skipReason:{[err] 9_string err}

.qtx.skip:{[uid;desc0;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`skip;uid;desc0;(1#`reason)!enlist desc0);
 enlist[t],tail
 }

d).qtx.skip
 Unconditionally skip a test assertion with a reason
 q) .qtx.skip[`0;"not supported on Linux"] .qtx.nil

.qtx.shouldTrue:{[uid;desc0;fnc;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`shouldTrue;uid;desc0;(1#`fnc)!1#fnc);
 enlist[t],tail
 }

d).qtx.shouldTrue
 Assert that fnc evaluates to boolean 1b (non-boolean result errors with wrong_type)
 q) .qtx.shouldTrue[`0;"1 equals 1";{1=1}].qtx.nil

.qtx.shouldEq:{[uid;desc0;expectedResult;fnc;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`shouldEq;uid;desc0;`fnc`expectedResult!(fnc;expectedResult));
 enlist[t],tail
 }

d).qtx.shouldEq
 Assert that fnc returns a value matching expectedResult (~)
 q) .qtx.shouldEq[`0;"sum";3;{1+2}].qtx.nil

.qtx.should:{[uid;desc0;fnc;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`should;uid;desc0;(1#`fnc)!1#fnc);
 enlist[t],tail
 }

d).qtx.should
 Assert using a function returning .qtx.out[ret;pass]; when pass is 1b and ret is a dict it merges into subsequent args
 q) .qtx.should[`0;"produce arg";{.qtx.out[`x`y!1 2;1b]}].qtx.nil

.qtx.shouldFail:{[uid;desc0;failMessage;fnc;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`shouldFail;uid;desc0;`fnc`failMessage!(fnc;failMessage));
 enlist[t],tail
 }

d).qtx.shouldFail
 Assert that fnc throws an error matching failMessage (exact symbol, wildcard string, or ` for any error)
 q) .qtx.shouldFail[`0;"throws boom";`boom;{'`boom}].qtx.nil

.qtx.shouldData:{[uid;desc0;dataPath;fnc;tail]
 t:`type`data!enlist[`test;] `mode`uid`desc0`data!(`shouldData;uid;desc0;`fnc`dataPath!(fnc;dataPath));
 enlist[t],tail
 }

d).qtx.shouldData
 Assert that fnc output matches a single-file -8!/-9! golden snapshot at dataPath (created/updated only when .qtx.updateData is 1b)
 q) .qtx.shouldData[`0;"snapshot";"%btick2%/qlib/baum/testData/baum1/1";{[d] d}].qtx.nil

.qtx.argument:{[arg;tail]
 t:`type`data!enlist[`argument;] arg;
 enlist[t],tail  
 }

d).qtx.argument
 Attach a dictionary of injected arguments to a test suite or test case
 q) .qtx.argument[`a`b!1 2].qtx.nil

.qtx.before:{[fnc;tail]
 t:`type`data!enlist[`before;] fnc;
 enlist[t],tail    
 }

d).qtx.before
 Register a setup hook that runs before a suite or test case; returned dict merges into injected args
 q) .qtx.before[{`x`y!10 20}].qtx.nil

.qtx.after:{[fnc;tail]
 t:`type`data!enlist[`after;] fnc;
 enlist[t],tail    
 }

d).qtx.after
 Register a teardown hook that runs after a suite or test case
 q) .qtx.after[{[tmp] .os.hdel tmp`path}].qtx.nil

.qtx.toSha1:{`$ 10#raze string .Q.sha1 string x }


.qtx.joinTbl:{[t1;t2]
 if[0=count t1;:t2];
 if[0=count t2;:t1];
 c:cols t1;
 flip c!{[a;b] $[type[a]=type b;a,b;1_((enlist(::)),a),b]}'[t1 c;t2 c]
 }

.qtx.execute:{[con]
  r:.qtx.execute0[con];
  if[0<count r;.qtx.res:.qtx.joinTbl[.qtx.res;r]];
  r
 }

d).qtx.execute
 Execute a test suite table and append results to .qtx.res
 q) .qtx.execute .qtx.con

.qtx.toGen:{1_(enlist(::)),x}

.qtx.execute0:{[con]
  if[0=count con;:0#.qtx.res];
  sha:.qtx.toSha1 .z.P;
  r:raze {`sha`auid`pass`status`stime`etime`dtime`error`result`arg`body`used`heap`peak`wmax`mmap`mphy`syms`symw#/:.qtx.execute1 x}@'0!`uid xgroup update sha from con;
  r:update result:.qtx.toGen result,arg:.qtx.toGen arg,body:.qtx.toGen body from r;
  `sha`auid`pass`status xcols r
 }

d).qtx.execute0
 Execute a test suite table purely without mutating .qtx.res
 q) .qtx.execute0 .qtx.con


.qtx.e:{[sha;auid;fnc;arg]
  stime:.z.P;r:.[{[fnc;arg] `result`error!(.bt.execute[fnc]arg ;`) };(fnc;arg);{`result`error!(();`$x)}];etime:.z.P;
  ok:null r`error;
  st:$[.qtx.isSkipErr r`error;`skip;ok;`pass;`error];
  err:$[st=`skip;`;r`error];
  res:$[st=`skip;.qtx.skipReason r`error;r`result];
  (`sha`auid`pass`status`stime`etime`dtime`error`result`arg`body!(sha;auid;ok;st;stime;etime;etime - stime;err;res;arg;fnc)),.Q.w[]
 }

.qtx.execute1:{[con0]
  oldCwd:.qtx.getCwd[];
  con0:flip con0;m:con0 0;arg:$[99h=type m`argument;m`argument;()!()];r:();
  if[not (::)~fnc:m`before;r,:enlist s:.qtx.e[m`sha;.Q.dd[m`uid;`before];fnc;arg]; if[(null s`error) & 99h=type s`result;arg:arg,s`result;];];
  r:r,raze first @'t:.qtx.execute2[;arg]@'0!`uid`testCase_uid xgroup update sha from con0;
  arg:arg,raze t[;1];
  if[not (::)~fnc:m`after;r,:enlist s:.qtx.e[m`sha;.Q.dd[m`uid;`after];fnc;arg]; if[(null s`error) & 99h=type s`result;arg:arg,s`result;];];
  .qtx.setCwd oldCwd;
  r 
 }


.qtx.execute2:{[con1;arg]
  con1:flip con1;m:con1 0;
  if[99h=type m`testCase_argument;arg:arg,m`testCase_argument];
  r:();
  if[not (::)~fnc:m`testCase_before;r,:enlist s:.qtx.e[m`sha;.Q.dd[m`uid;`testCase_before];fnc;arg]; if[(null s`error) & 99h=type s`result;arg:arg,s`result; ]; ];  
  r:r,first t:{[x;y] r:.qtx.should_[y;arg:x 1];if[(99h=type r`result) & r`pass; if[not 98h=type key r`result;arg:arg,r`result];]; :(x[0],enlist r;arg)  } over (enlist[(();arg)]),con1;
  arg:arg,t 1;
  if[not (::)~fnc:m`testCase_after;r,:enlist s:.qtx.e[m`sha;.Q.dd[m`uid;`testCase_after];fnc;arg]; if[(null s`error) & 99h=type s`result;arg:arg,s`result; ]; ];
  :(r;arg)
 } 

.qtx.should_:{[con2;arg]
  :.qtx.should0[con2`testCase_test_mode][con2;arg]
 }

.qtx.execTest:{[con2;arg;fnc]
 stime:.z.P;
 r:.[{[fnc;arg] `result`error!(.bt.execute[fnc]arg ;`) };(fnc;arg);{`result`error!(();`$x)}];
 etime:.z.P;
 isSkip:.qtx.isSkipErr r`error;
 err:$[isSkip;`;r`error];
 res:$[isSkip;.qtx.skipReason r`error;r`result];
 st:$[isSkip;`skip;null err;`fail;`error];
 (`sha`auid`pass`status`stime`etime`dtime`error`result`arg`body!(con2`sha;con2`auid;0b;st;stime;etime;etime - stime;err;res;arg;fnc)),.Q.w[]
 }

.qtx.should0:()!()

.qtx.should0[`skip]:{[con2;arg]
 stime:.z.P;test:con2`testCase_test_data;
 (`sha`auid`pass`status`stime`etime`dtime`error`result`arg`body!(con2`sha;con2`auid;0b;`skip;stime;stime;0Dn;`;test`reason;arg;{})),.Q.w[]
 }

.qtx.should0[`should]:{[con2;arg]
 test:con2`testCase_test_data;
 m:.qtx.execTest[con2;arg;test`fnc];
 if[m[`status] in `skip`error;:m];
 rr:m`result;
 if[not (99h=type rr) and 11h=type key rr;
  :m,`error`status!(`wrong_type;`error)
  ];
 if[not all `test`return in key rr;
  :m,`error`status!(`wrong_type;`error)
  ];
 if[not -1h=type rr`test;
  :m,`error`status!(`wrong_type;`error)
  ];
 m,`pass`result`status!(rr`test;rr`return;`fail`pass rr`test)
 }

.qtx.should0[`shouldFail]:{[con2;arg]
 test:con2`testCase_test_data;
 m:.qtx.execTest[con2;arg;test`fnc];
 if[`skip~m`status;:m];
 if[null m`error;:m,`pass`status!(0b;`fail)];
 fm:test`failMessage;
 ok:$[fm~`;1b;10h=type fm;(string m`error) like fm;fm ~ m`error];
 m,`pass`status!(ok;`fail`pass ok)
 }

.qtx.should0[`shouldEq]:{[con2;arg]
 test:con2`testCase_test_data;
 m:.qtx.execTest[con2;arg;test`fnc];
 if[m[`status] in `skip`error;:m];
 ok:test[`expectedResult] ~ m`result;
 m,`pass`status!(ok;`fail`pass ok)
 }

.qtx.should0[`shouldTrue]:{[con2;arg]
 test:con2`testCase_test_data;
 m:.qtx.execTest[con2;arg;test`fnc];
 if[m[`status] in `skip`error;:m];
 if[not -1h=type m`result;:m,`error`status!(`wrong_type;`error)];
 ok:m`result;
 m,`pass`status!(ok;`fail`pass ok)
 }

.qtx.should0[`shouldData]:{[con2;arg]
 test:con2`testCase_test_data;
 m:.qtx.execTest[con2;arg;test`fnc];
 if[m[`status] in `skip`error;:m];
 dp:@[{`ok`path!(1b;.import.cpath x)};test`dataPath;{`ok`error!(0b;`$x)}];
 if[not dp`ok;:m,`error`status!(dp`error;`error)];
 dataPath:dp`path;
 if[not ":"=first dataPath;dataPath:":",dataPath];
 dataPath:`$dataPath;
 exists:dataPath ~ key dataPath;
 if[.qtx.updateData;
  wr:@[{[p;v] p 1: -8!v;`ok`error!(1b;`)}[dataPath];m`result;{`ok`error!(0b;`$x)}];
  if[not wr`ok;:m,`error`status!(wr`error;`error)];
  exists:1b;
  ];
 if[not exists;:m,`error`status!(`missing_data;`fail)];
 rd:@[{`ok`val!(1b;-9!read1 x)};dataPath;{`ok`error!(0b;`$x)}];
 if[not rd`ok;:m,`error`status!(rd`error;`error)];
 ok:rd[`val] ~ m`result;
 m,`pass`status!(ok;`fail`pass ok)
 }


.qtx.rsummary0:{[con]
 if[0=count con;:2!flip`sha`uid`cnt`pass`fail`skip`pass_ratio`stime`dtime!"ssjjjjfpn"$\:()];
 s:select cnt:count i,pass:sum pass,fail:sum status in `fail`error,skip:sum status=`skip,stime:min stime,dtime:sum dtime by sha,uid:auid^uid from con;
 `stime xdesc update pass_ratio:?[0=cnt-skip;1f;pass%(cnt-skip)] from s
 }

d).qtx.rsummary0
 Aggregate a joined results table by sha and suite uid with pass/fail/skip counts and pass_ratio
 q) .qtx.rsummary0 .qtx.res lj .qtx.con

.qtx.rsummary:{.qtx.rsummary0 .qtx.res lj .qtx.con}

d).qtx.rsummary
 Summarize all recorded test runs in .qtx.res joined with .qtx.con
 q) .qtx.rsummary[]

.qtx.shortReport:{
 s:.qtx.rsummary[];
 if[0=count s;:flip`cnt`pass`fail`skip`ratio`dtime!"jjjjfn"$\:()];
 r:select cnt:sum cnt,pass:sum pass,fail:sum fail,skip:sum skip,dtime:sum dtime from s;
 `cnt`pass`fail`skip`ratio`dtime xcols update ratio:?[0=cnt-skip;1f;pass%(cnt-skip)] from r
 }

d).qtx.shortReport
 Return single-row aggregate totals (cnt, pass, fail, skip, ratio, dtime) across .qtx.rsummary[]
 q) .qtx.shortReport[]

.qtx.failures0:{[res;con]
 if[0=count res;:flip`auid`status`mode`desc0`error`expected`result!()];
 f:select from (res lj 1!0!con) where status in `fail`error;
 if[0=count f;:flip`auid`status`mode`desc0`error`expected`result!()];
 select auid,status,mode:`hook^testCase_test_mode,desc0:testCase_test_desc0,error,expected:.qtx.toGen {$[99h=type x;$[`expectedResult in key x;x`expectedResult;`failMessage in key x;x`failMessage;`dataPath in key x;x`dataPath;(::)];(::)]}@'testCase_test_data,result:.qtx.toGen result from f
 }

d).qtx.failures0
 Return detailed failed/errored assertion rows from given result and suite tables
 q) .qtx.failures0[.qtx.res;.qtx.con]

.qtx.failures:{.qtx.failures0[.qtx.res;.qtx.con]}

d).qtx.failures
 Return detailed table of failed or errored assertions from .qtx.res
 q) .qtx.failures[]

.qtx.putArg:{[auid0]
 t0:first t:`stime xdesc select from .qtx.res where auid=auid0;
 if[0=count t;:()];
 arg:.bt.getArg[t0`body];
 if[(0=count arg) or (arg~enlist`) or arg~`;:()];
 arg set' t0[`arg]arg
 }

d).qtx.putArg
 Populate the root namespace with the injected argument values from the latest run of auid0 for interactive debugging
 q) .qtx.putArg`qtx1.assertions.0

.qtx.dbgArg:enlist[`]!enlist (()!())

.qtx.steps:{[uid0]
 s:0!select from .qtx.con where uid=uid0;
 select idx:i,auid,mode:testCase_test_mode,desc0:testCase_test_desc0 from s
 }

d).qtx.steps
 List all registered test steps (idx, auid, mode, desc0) for suite uid0
 q) .qtx.steps `sys_bus1

.qtx.runBefore:{[uid0]
 s:0!select from .qtx.con where uid=uid0;
 if[0=count s;'`.qtx.suite.notfound];
 r0:first s;
 arg:((1#`)!1#{}),$[99h=type r0`argument;r0`argument;()!()];
 res:.bt.execute[r0`before] arg;
 if[99h=type res;arg:arg,res];
 .qtx.dbgArg[uid0]:arg;
 arg
 }

d).qtx.runBefore
 Execute only the suite-level .qtx.before hook for uid0, caching injected args in .qtx.dbgArg[uid0] for interactive stepping
 q) .qtx.runBefore `sys_bus1

.qtx.runStep:{[auid0]
 s:0!select from .qtx.con where auid=auid0;
 if[0=count s;'`.qtx.step.notfound];
 r0:first s;
 uid0:r0`uid;
 arg:$[uid0 in key .qtx.dbgArg;.qtx.dbgArg uid0;((1#`)!1#{}),$[99h=type r0`argument;r0`argument;()!()]];
 if[99h=type r0`testCase_argument;arg:arg,r0`testCase_argument];
 td:r0`testCase_test_data;
 if[not 99h=type td;:(::)];
 if[not `fnc in key td;:(::)];
 .bt.execute[td`fnc] arg
 }

d).qtx.runStep
 Execute a single registered test assertion by auid using cached .qtx.dbgArg from .qtx.runBefore
 q) .qtx.runStep `sys_bus1.busSystemFlow.1

.qtx.runAfter:{[uid0]
 s:0!select from .qtx.con where uid=uid0;
 if[0=count s;'`.qtx.suite.notfound];
 r0:first s;
 arg:$[uid0 in key .qtx.dbgArg;.qtx.dbgArg uid0;((1#`)!1#{}),$[99h=type r0`argument;r0`argument;()!()]];
 res:.bt.execute[r0`after] arg;
 .qtx.dbgArg:uid0 _ .qtx.dbgArg;
 res
 }

d).qtx.runAfter
 Execute only the suite-level .qtx.after hook for uid0 and clear cached .qtx.dbgArg[uid0]
 q) .qtx.runAfter `sys_bus1
