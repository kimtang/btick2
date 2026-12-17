/ Zero-dependency raw-q bootstrap verifier for qtx.
/ Run from btick2/src: q qlib/qtx/bootstrap.q

.self.mode:`proc;
\l qlib.q
.import.require`qtx`os`util;

.qtx.autoRun:0b;
.qtx.updateData:0b;

.bs.pass:0;
.bs.fail:0;

.bs.assert:{[name;cond]
 if[cond~1b;.bs.pass+:1;:()];
 .bs.fail+:1;
 -2 .bt.print["BOOTSTRAP FAIL: %0"] enlist name;
 }

.bs.row:{[res;id] first select from res where auid=id}

/ 1. Assertion modes (pass, fail, error, skip)
s1:.qtx.testSuite0[`bs1;`repo`lib`file!`btick2`qtx`bs;"bootstrap assertions"]
  .qtx.argument[`a`b!10 20]
  .qtx.testCase[`tc1;"core assertions"][
    .qtx.shouldTrue[`t_pass;"true passes";{[a] a=10}]
    .qtx.shouldTrue[`t_fail;"false fails";{[a] a=99}]
    .qtx.shouldTrue[`t_type;"non-bool errors";{42}]
    .qtx.shouldTrue[`t_err;"throw errors";{'`boom}]
    .qtx.shouldEq[`eq_pass;"eq passes";30;{[a;b] a+b}]
    .qtx.shouldEq[`eq_fail;"eq mismatch fails";99;{[a;b] a+b}]
    .qtx.shouldEq[`eq_err;"eq throw errors";30;{'`eqboom}]
    .qtx.shouldFail[`f_exact;"fail exact";`myerr;{'`myerr}]
    .qtx.shouldFail[`f_wrong;"fail wrong err";`myerr;{'`other}]
    .qtx.shouldFail[`f_any;"fail any";`;{'`anything}]
    .qtx.shouldFail[`f_like;"fail wildcard";"my*";{'`myerr123}]
    .qtx.shouldFail[`f_none;"fail no throw";`myerr;{1+1}]
    .qtx.should[`sh_pass;"should passes and propagates";{.qtx.out[`a`c!99 7;1b]}]
    .qtx.shouldEq[`sh_prop;"propagated override visible";106;{[a;c] a+c}]
    .qtx.should[`sh_fail;"should false fails";{.qtx.out[`c!999;0b]}]
    .qtx.shouldEq[`sh_noprop;"failed should does not propagate";7;{[c] c}]
    .qtx.should[`sh_bad1;"should non-dict errors";{123}]
    .qtx.should[`sh_bad2;"should keyed table errors";{([k:1 2] v:3 4)}]
    .qtx.should[`sh_bad3;"should non-bool test errors";{.qtx.out[()!();123]}]
    .qtx.skip[`sk_static;"static skip reason"]
    .qtx.shouldTrue[`sk_dyn;"dynamic skip";{.qtx.skipNow"runtime skip"}]
    .qtx.shouldFail[`sk_dyn_fail;"dynamic skip in shouldFail";`myerr;{.qtx.skipNow"skip fail"}]
    .qtx.nil
    ]
  .qtx.nil;

r1:.qtx.execute0 s1;

.bs.assert["shouldTrue pass"; (1b;`pass;`) ~ (.bs.row[r1;`bs1.tc1.t_pass])`pass`status`error];
.bs.assert["shouldTrue fail"; (0b;`fail;`) ~ (.bs.row[r1;`bs1.tc1.t_fail])`pass`status`error];
.bs.assert["shouldTrue wrong_type"; (0b;`error;`wrong_type) ~ (.bs.row[r1;`bs1.tc1.t_type])`pass`status`error];
.bs.assert["shouldTrue throw"; (0b;`error;`boom) ~ (.bs.row[r1;`bs1.tc1.t_err])`pass`status`error];

.bs.assert["shouldEq pass"; (1b;`pass;`;30) ~ (.bs.row[r1;`bs1.tc1.eq_pass])`pass`status`error`result];
.bs.assert["shouldEq fail"; (0b;`fail;`;30) ~ (.bs.row[r1;`bs1.tc1.eq_fail])`pass`status`error`result];
.bs.assert["shouldEq error"; (0b;`error;`eqboom) ~ (.bs.row[r1;`bs1.tc1.eq_err])`pass`status`error];

.bs.assert["shouldFail exact"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.f_exact])`pass`status];
.bs.assert["shouldFail wrong"; (0b;`fail) ~ (.bs.row[r1;`bs1.tc1.f_wrong])`pass`status];
.bs.assert["shouldFail any"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.f_any])`pass`status];
.bs.assert["shouldFail wildcard"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.f_like])`pass`status];
.bs.assert["shouldFail no throw"; (0b;`fail) ~ (.bs.row[r1;`bs1.tc1.f_none])`pass`status];

.bs.assert["should pass"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.sh_pass])`pass`status];
.bs.assert["should propagate override"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.sh_prop])`pass`status];
.bs.assert["should fail"; (0b;`fail) ~ (.bs.row[r1;`bs1.tc1.sh_fail])`pass`status];
.bs.assert["should fail no propagate"; (1b;`pass) ~ (.bs.row[r1;`bs1.tc1.sh_noprop])`pass`status];
.bs.assert["should non-dict error"; (0b;`error;`wrong_type) ~ (.bs.row[r1;`bs1.tc1.sh_bad1])`pass`status`error];
.bs.assert["should keyed table error"; (0b;`error;`wrong_type) ~ (.bs.row[r1;`bs1.tc1.sh_bad2])`pass`status`error];
.bs.assert["should non-bool test error"; (0b;`error;`wrong_type) ~ (.bs.row[r1;`bs1.tc1.sh_bad3])`pass`status`error];

.bs.assert["skip static"; (0b;`skip;`;"static skip reason") ~ (.bs.row[r1;`bs1.tc1.sk_static])`pass`status`error`result];
.bs.assert["skip dynamic"; (0b;`skip;`;"runtime skip") ~ (.bs.row[r1;`bs1.tc1.sk_dyn])`pass`status`error`result];
.bs.assert["skip dynamic in shouldFail"; (0b;`skip;`;"skip fail") ~ (.bs.row[r1;`bs1.tc1.sk_dyn_fail])`pass`status`error`result];

/ 2. Summary & failures helpers
sum1:first 0!.qtx.rsummary0 r1 lj 1!s1;
.bs.assert["rsummary0 cnt"; 22 = sum1`cnt];
.bs.assert["rsummary0 skip"; 3 = sum1`skip];
.bs.assert["rsummary0 pass+fail+skip=cnt"; sum1[`cnt] = sum1[`pass] + sum1[`fail] + sum1`skip];
f1:.qtx.failures0[r1;s1];
.bs.assert["failures0 count matches fail"; sum1[`fail] = count f1];

/ 3. shouldData (single-file -8!/-9!, updateData gate, corrupt protection)
tmp:.bt.md[`path] .bt.print["%tmp%/qtx_bs_%pid%_%ts%"] `tmp`pid`ts!(ssr[.self.userTmp;"\\";"/"];.z.i;"j"$.z.P);
(`$.bt.print[":%path%/.keep"] tmp) 1: 0x;
gfile:.bt.print["%path%/nested/snap1"] tmp;
nestedVal:`t`p!(([]a:`x`y;b:(1 2;3 4 5));parse "select sum x by y from t");

sData:.qtx.testSuite0[`bsData;`repo`lib`file!`btick2`qtx`bs;"bootstrap shouldData"]
  .qtx.testCase[`tc1;"shouldData"][
    .qtx.shouldData[`d0;"nested snap";gfile;{[v] v}]
    .qtx.nil
    ]
  .qtx.argument[.bt.md[`v] nestedVal]
  .qtx.nil;

.qtx.updateData:0b;
rd0:.bs.row[.qtx.execute0 sData;`bsData.tc1.d0];
.bs.assert["shouldData missing fails when updateData=0b"; (0b;`fail;`missing_data) ~ rd0`pass`status`error];
.bs.assert["shouldData missing did not create file"; () ~ key hsym `$gfile];

.qtx.updateData:1b;
rd1:.bs.row[.qtx.execute0 sData;`bsData.tc1.d0];
.bs.assert["shouldData creates & passes when updateData=1b"; (1b;`pass;`) ~ rd1`pass`status`error];
.bs.assert["shouldData creates single file without # sidecar"; (enlist `snap1) ~ key `$.bt.print[":%path%/nested"] tmp];

.qtx.updateData:0b;
rd2:.bs.row[.qtx.execute0 sData;`bsData.tc1.d0];
.bs.assert["shouldData matches existing file"; (1b;`pass;`) ~ rd2`pass`status`error];

sDataBad:.qtx.testSuite0[`bsData2;`repo`lib`file!`btick2`qtx`bs;"mismatch"]
  .qtx.testCase[`tc1;"mismatch"][
    .qtx.shouldData[`d0;"mismatch";gfile;{123}]
    .qtx.nil
    ]
  .qtx.nil;
rd3:.bs.row[.qtx.execute0 sDataBad;`bsData2.tc1.d0];
.bs.assert["shouldData mismatch fails cleanly"; (0b;`fail;`) ~ rd3`pass`status`error];

(hsym `$gfile) 1: 0xdeadbeef;
rd4:.bs.row[.qtx.execute0 sData;`bsData.tc1.d0];
.bs.assert["shouldData corrupt file errors cleanly without crash"; (0b;`error) ~ rd4`pass`status];

/ 4. module0 loadErrors & autoRun
badScript:.bt.print["%path%/broken_test.q"] tmp;
(hsym `$badScript) 0: enlist "1 + `badtype";
.qtx.reset[];
.qtx.module0 enlist `repo`lib`file`fullPath!(`btick2;`qtx;`broken;`$badScript);
.bs.assert["module0 captures load error"; 1 = count .qtx.loadErrors];
.bs.assert["module0 error is type"; `type = first .qtx.loadErrors`error];

.qtx.reset[];
.qtx.autoRun:0b;
.qtx.testSuiter[`bsAuto;`repo`lib`file!`btick2`qtx`bs;"autoRun off"]
  .qtx.testCase[`tc1;"tc1"][.qtx.shouldTrue[`0;"ok";{1b}] .qtx.nil] .qtx.nil;
.bs.assert["autoRun=0b registers without executing"; (1 = count .qtx.con) and 0 = count .qtx.res];

.qtx.autoRun:1b;
.qtx.testSuiter[`bsAuto2;`repo`lib`file!`btick2`qtx`bs;"autoRun on"]
  .qtx.testCase[`tc1;"tc1"][.qtx.shouldTrue[`0;"ok";{1b}] .qtx.nil] .qtx.nil;
.bs.assert["autoRun=1b registers and executes"; 1 = count .qtx.res];

/ 5. Hybrid coverage tracker verification
.import.require`qtx.coverage;
.covdemo.f1:{[a] a+1};
.covdemo.f2:{[a;b] a*b};
.covdemo.unused:{[x] x};
.covdemo.p1:.covdemo.f2[10];
.bt.add[`;`.covdemo.act]{[x] .bt.md[`y] x+1};
.bt.add[`;`.covdemo.unusedAct]{};

sCov:.qtx.testSuite0[`bsCov;`repo`lib`file!`btick2`covdemo`bs;"cov demo"]
  .qtx.testCase[`tc1;"cov"][
    .qtx.shouldEq[`0;"f1";6;{.covdemo.f1 5}]
    .qtx.shouldEq[`1;"f2";6;{.covdemo.f2[2;3]}]
    .qtx.shouldEq[`2;"p1";30;{.covdemo.p1 3}]
    .qtx.shouldEq[`3;"bt act";11;{(.bt.action[`.covdemo.act] .bt.md[`x]10)`y}]
    .qtx.nil] .qtx.nil;

rc:.qtx.cov.run[`covdemo;sCov];
covRow:first rc`coverage;
.bs.assert["cov all tests pass"; all rc[`res]`pass];
.bs.assert["cov fn_total=4"; 4 = covRow`fn_total];
.bs.assert["cov fn_hit=3"; 3 = covRow`fn_hit];
.bs.assert["cov fn_pct=75"; 75f = covRow`fn_pct];
.bs.assert["cov bt_total=2"; 2 = covRow`bt_total];
.bs.assert["cov bt_hit=1"; 1 = covRow`bt_hit];
.bs.assert["cov bt_pct=50"; 50f = covRow`bt_pct];
.bs.assert["cov uncovered exact"; all `.covdemo.unused`.covdemo.unusedAct in covRow`uncovered];
.bs.assert["cov restored originals"; not (.Q.s1 .covdemo.f1) like "*.qtx.cov.hit*"];
.bs.assert["cov restored .import.loadFile"; not .qtx.cov.running];
.bt.remove`.covdemo.act;
.bt.remove`.covdemo.unusedAct;
delete covdemo from `.;

/ 6. CLI black-box verification (exit codes, load errors, auid filter, -isolate 1)
cliRoot:.bt.print["%path%/clirepo"] tmp;
cliHome:.bt.print["%path%/clihome"] tmp;
cliCfgJson:.bt.print["{\"dependsOn\":{\"repository\":{\"tmprepo\":{\"path\":\"%root%\"}},\"config\":{\"dontcare\":{\"path\":\"home\"}}}}"] .bt.md[`root] ssr[cliRoot;"\\";"/"];
(`$.bt.print[":%0/clitest.json"] enlist cliHome) 1: "x"$cliCfgJson;

(`$.bt.print[":%0/qlib/passlib/test/001.q"] enlist cliRoot) 0: (
  ".qtx.testSuiter[`pass1;`repo`lib`file!`tmprepo`passlib`001;\"pass\"]";
  "  .qtx.testCase[`tc1;\"tc1\"][";
  "    .qtx.shouldEq[`a0;\"a0\";2;{1+1}]";
  "    .qtx.shouldEq[`a1;\"a1\";4;{2+2}]";
  "    .qtx.nil]";
  "  .qtx.nil;"
  );
(`$.bt.print[":%0/qlib/faillib/test/001.q"] enlist cliRoot) 0: (
  ".qtx.testSuiter[`fail1;`repo`lib`file!`tmprepo`faillib`001;\"fail\"]";
  "  .qtx.testCase[`tc1;\"tc1\"][";
  "    .qtx.shouldEq[`a0;\"bad\";99;{1+1}]";
  "    .qtx.nil]";
  "  .qtx.nil;"
  );
(`$.bt.print[":%0/qlib/brokenlib/test/001.q"] enlist cliRoot) 0: enlist "1 + `broken";

.bs.runCli:{[tmp;cliHome;argsStr]
 lf:.bt.print["%path%/cli_%ts%.log"] tmp,.bt.md[`ts] "j"$.z.P;
 osLf:$["w"~.self.os;ssr[lf;"/";"\\"];lf];
 osHome:$["w"~.self.os;ssr[cliHome;"/";"\\"];cliHome];
 cmd:.bt.print[$["w"~.self.os;
   "cmd /c \"set btick2Home=%home%&& q qtx.q -config clitest -repo tmprepo %args% > \"%lf%\" 2>&1\"";
   "sh -c 'btick2Home=\"%home%\" q qtx.q -config clitest -repo tmprepo %args% > \"%lf%\" 2>&1'"
   ]] `home`args`lf!(osHome;argsStr;osLf);
 ok:@[{system x;1b};cmd;{0b}];
 lfSym:hsym `$lf;
 out:$[lfSym ~ key lfSym;"\n" sv read0 lfSym;""];
 `ok`out!(ok;out)
 };

cPass:.bs.runCli[tmp;cliHome;"-lib passlib test all"];
.bs.assert["CLI pass exits 0"; cPass`ok];

cFail:.bs.runCli[tmp;cliHome;"-lib faillib test all"];
.bs.assert["CLI fail exits 1"; not cFail`ok];
.bs.assert["CLI fail prints FAILURES section"; 0 < count ss[cFail`out;"=== FAILURES ==="]];

cBroken:.bs.runCli[tmp;cliHome;"-lib brokenlib test all"];
.bs.assert["CLI load error exits 1"; not cBroken`ok];
.bs.assert["CLI load error prints LOAD ERRORS"; 0 < count ss[cBroken`out;"=== LOAD ERRORS ==="]];

cAuid:.bs.runCli[tmp;cliHome;"-lib passlib test pass1.tc1.a0"];
.bs.assert["CLI auid filter exits 0"; cAuid`ok];
.bs.assert["CLI auid filter runs only 1 test"; (0 < count ss[cAuid`out;"pass1"]) and 0 < count ss[cAuid`out;"1   1"]];

cIsoPass:.bs.runCli[tmp;cliHome;"-lib passlib -isolate 1 test all"];
.bs.assert["CLI isolate pass exits 0"; cIsoPass`ok];
.bs.assert["CLI isolate prints summary"; 0 < count ss[cIsoPass`out;"=== ISOLATED SUMMARY ==="]];
.bs.assert["CLI isolate prints child suite output"; 0 < count ss[cIsoPass`out;"pass1"]];

cIsoFail:.bs.runCli[tmp;cliHome;"-lib passlib,faillib -isolate 1 test all"];
.bs.assert["CLI isolate mixed exits 1"; not cIsoFail`ok];

cPoolPass:.bs.runCli[tmp;cliHome;"-lib passlib -workers 2 -timeout 20 test all"];
.bs.assert["CLI workers pass exits 0"; cPoolPass`ok];
.bs.assert["CLI workers prints summary"; 0 < count ss[cPoolPass`out;"=== WORKER POOL SUMMARY ==="]];
.bs.assert["CLI workers prints suite output"; 0 < count ss[cPoolPass`out;"pass1"]];

cPoolFail:.bs.runCli[tmp;cliHome;"-lib passlib,faillib -workers 2 -timeout 20 test all"];
.bs.assert["CLI workers mixed exits 1"; not cPoolFail`ok];
.bs.assert["CLI workers mixed prints FAILURES"; 0 < count ss[cPoolFail`out;"=== FAILURES ==="]];

cEmpty:.bs.runCli[tmp;cliHome;"-lib nonexistentlib test all"];
.bs.assert["CLI zero-match exits 1 by default"; not cEmpty`ok];

cEmptyOk:.bs.runCli[tmp;cliHome;"-lib nonexistentlib -allowEmpty 1 test all"];
.bs.assert["CLI zero-match exits 0 with -allowEmpty 1"; cEmptyOk`ok];

.os.hdel tmp`path;

-1 .bt.print["qtx bootstrap: %pass% passed, %fail% failed"] `pass`fail!(.bs.pass;.bs.fail);
exit $[0<.bs.fail;1;0];
