
.qtx.testSuiter[`bt1;`repo`lib`file!`btick2`bt`001;"test bt behaviour engine, print formatting, timers, history, and debugging"]
  .qtx.before[{
    .btt.savedMaxHist:.bt.maxHistory;
    .btt.savedMaxTme:.bt.maxTme;
    .btt.savedTmeKeep:.bt.tmeKeepPayload;
    .btt.savedTrace:.bt.trace;
    .btt.savedOutTrace:.bt.outputTrace;
    .btt.savedShowTrace:.bt.showTrace;
    .btt.savedImpCfg:$[`config in key `.import;.import.config;(::)];
    .btt.syms:`$();
    .btt.reg:{[s] .btt.syms,:s; s};
    }]
  .qtx.after[{
    if[0<count .btt.syms;.bt.remove distinct .btt.syms];
    .bt.maxHistory:.btt.savedMaxHist;
    .bt.maxTme:.btt.savedMaxTme;
    .bt.tmeKeepPayload:.btt.savedTmeKeep;
    .bt.trace:.btt.savedTrace;
    .bt.outputTrace:.btt.savedOutTrace;
    .bt.showTrace:.btt.savedShowTrace;
    if[not (::)~.btt.savedImpCfg;.import.config:.btt.savedImpCfg];
    delete btt from `.;
    }]
  .qtx.testCase[`printNamed;"test .bt.print with named dict placeholders and %% escaping"][
    .qtx.shouldEq[`0;"basic named";"hello world!";{.bt.print["hello %name%!"] .bt.md[`name]"world"}]
    .qtx.shouldEq[`1;"multi named";"1+2=3";{.bt.print["%a%+%b%=%c%"] `a`b`c!(1;2;3)}]
    .qtx.shouldEq[`2;"no placeholders";"plain text";{.bt.print["plain text"] `a`b!1 2}]
    .qtx.shouldEq[`3;"empty dict no placeholders";"plain";{.bt.print["plain"] ()!()}]
    .qtx.shouldEq[`4;"escaped percent";"100% 42";{.bt.print["100%% %v%"] .bt.md[`v]42}]
    .qtx.shouldEq[`5;"char atom val";"c=X";{.bt.print["c=%c%"] .bt.md[`c]"X"}]
    .qtx.shouldEq[`6;"symbol val";"localhost:5000";{.bt.print["%host%:%port%"] `host`port!(`localhost;5000)}]
    .qtx.nil
    ]
  .qtx.testCase[`printPositional;"test .bt.print with positional placeholders and printf1"][
    .qtx.shouldEq[`0;"positional multi";"1 + 2 = 3";{.bt.print["%0 + %1 = %2"] (1;2;3)}]
    .qtx.shouldEq[`1;"positional single string";"hi alice!";{.bt.print["hi %0!"] "alice"}]
    .qtx.shouldEq[`2;"positional single sym";"os.q";{.bt.print["%0.q"] `os}]
    .qtx.shouldEq[`3;"positional single atom";"n=7";{.bt.print["n=%0"] 7}]
    .qtx.shouldEq[`4;"stray percent kept";"50% done 1";{.bt.print["50% done %0"] 1}]
    .qtx.shouldEq[`5;"trailing percent kept";"done 9%";{.bt.print["done %0%"] 9}]
    .qtx.shouldEq[`6;"printf1 string";"abc";{.bt.printf1 "abc"}]
    .qtx.shouldEq[`7;"printf1 char";enlist "a";{.bt.printf1 "a"}]
    .qtx.shouldEq[`8;"printf1 fn";"dyn";{.bt.printf1 {"dyn"}}]
    .qtx.shouldEq[`9;"printf1 list";enlist "5";{.bt.printf1 ("%0";5)}]
    .qtx.nil
    ]
  .qtx.testCase[`mdAndGuid;"test .bt.md, .bt.guid0, .bt.guid1, .bt.fmtLevel, defaults"][
    .qtx.shouldEq[`0;"md keys";``k;{key .bt.md[`k] 1 2 3}]
    .qtx.shouldEq[`1;"md val";1 2 3;{.bt.md[`k][1 2 3]`k}]
    .qtx.shouldEq[`2;"guid0 count";3;{count .bt.guid0 3}]
    .qtx.shouldEq[`3;"guid1 type";-2h;{type .bt.guid1[]}]
    .qtx.shouldEq[`4;"fmtLevel info";"INFO ";{.bt.fmtLevel `info}]
    .qtx.shouldEq[`5;"fmtLevel warn";"WARN ";{.bt.fmtLevel `warn}]
    .qtx.shouldEq[`6;"fmtLevel error";"ERROR";{.bt.fmtLevel `error}]
    .qtx.shouldEq[`7;"fmtLevel custom";"DEBUG";{.bt.fmtLevel `debug}]
    .qtx.shouldEq[`8;"no_delay default";`tipe`time!(`noDelay;0np);{.bt.no_delay ()!()}]
    .qtx.shouldEq[`9;"omit_error and do_nothing return generic null";1b;{((::)~.bt.omit_error[`err]) and (::)~.bt.do_nothing[()!()]}]
    .qtx.nil
    ]
  .qtx.testCase[`getArgAndExecute;"test .bt.getArg and .bt.execute on lambdas, projections, symbols"][
    .qtx.shouldEq[`0;"lambda args";`a`b;{.bt.getArg {[a;b] a+b}}]
    .qtx.shouldEq[`1;"projection args";enlist `b;{.bt.getArg ({[a;b;c] a+b+c}[1;;3])}]
    .qtx.shouldEq[`2;"projection tail";`b`c;{.bt.getArg ({[a;b;c] a+b+c}[1;])}]
    .qtx.shouldEq[`3;"symbol fn";`fnc`arg`scheduleIn;{.bt.getArg `.bt.scheduleIn}]
    .qtx.shouldEq[`4;"unmapped type fallback";enlist `;{.bt.getArg 42}]
    .qtx.shouldEq[`5;"execute named";42;{.bt.execute[{[a;b] a*b};`a`b!6 7]}]
    .qtx.shouldEq[`6;"execute allData";2;{.bt.execute[{[allData] count allData};`a`b!1 2]}]
    .qtx.nil
    ]
  .qtx.testCase[`behavioursChain;"test .bt.add, .bt.action, chaining, allData0, addOnlyBehaviour, rem, remove"][
    .qtx.shouldTrue[`0;"chain y/z/w via add, allData0, addOnlyBehaviour";{
      .btt.reg `.btt.a; .btt.reg `.btt.b; .btt.reg `.btt.c;
      .bt.add[`;`.btt.a]{[x] .bt.md[`y] x+1};
      .bt.add[`.btt.a;`.btt.b]{[y0] .bt.md[`z] y0*10};
      .bt.add[`;`.btt.c]{[z] .bt.md[`w] z+5};
      .bt.addOnlyBehaviour[`.btt.b;`.btt.c];
      r:.bt.action0[`.btt.a] .bt.md[`x] 3;
      (4~r`y) and (40~r`z) and 45~r`w
      }]
    .qtx.shouldEq[`1;"string sym + non-dict allData";1b;{
      .btt.reg `.btt.empty;
      .bt.add[`;`.btt.empty]{.bt.md[`ok] 1b};
      (.bt.action[".btt.empty"] (::))`ok
      }]
    .qtx.shouldTrue[`2;"rem removes single edge";{
      .bt.rem[`.btt.b;`.btt.c];
      not `w in key .bt.action[`.btt.a] .bt.md[`x] 3
      }]
    .qtx.shouldTrue[`3;"remove deletes list of syms from repo and behaviours";{
      .bt.remove `.btt.b`.btt.c;
      (0=count select from .bt.repository where sym in `.btt.b`.btt.c) and
      0=count select from .bt.behaviours where sym in `.btt.b`.btt.c
      }]
    .qtx.nil
    ]
  .qtx.testCase[`iffCatchThrow;"test addIff, wrong_type iff, addCatch, action vs actionThrow"][
    .qtx.shouldTrue[`0;"iff false skips and iff true runs";{
      .btt.reg `.btt.guarded;
      .bt.add[`;`.btt.guarded]{[n] .bt.md[`ran] 1b};
      .bt.addIff[`.btt.guarded]{[n] n>0};
      r0:.bt.action[`.btt.guarded] .bt.md[`n] -1;
      r1:.bt.action[`.btt.guarded] .bt.md[`n] 5;
      (r0~()!()) and 1b~r1`ran
      }]
    .qtx.shouldEq[`1;"wrong_type iff returns empty dict";()!();{
      .btt.reg `.btt.badiff;
      .bt.add[`;`.btt.badiff]{.bt.md[`ran] 1b};
      .bt.addIff[`.btt.badiff]{42};
      .bt.action[`.btt.badiff] ()!()
      }]
    .qtx.shouldFail[`2;"actionThrow signals wrong_type";"wrong_type";{.bt.actionThrow[`.btt.badiff] ()!()}]
    .qtx.shouldTrue[`3;"action captures error into .bt.errors";{
      .btt.reg `.btt.fail;
      .bt.add[`;`.btt.fail]{'boom};
      .bt.action[`.btt.fail] ()!();
      `.btt.fail in exec action from .bt.errors[]
      }]
    .qtx.shouldFail[`4;"actionThrow signals boom";"boom";{.bt.actionThrow[`.btt.fail] ()!()}]
    .qtx.shouldTrue[`5;"custom catch recovers in both action and actionThrow";{
      .btt.reg `.btt.caught;
      .bt.add[`;`.btt.caught]{'kaboom};
      .bt.addCatch[`.btt.caught]{[error] .bt.md[`recovered] error};
      r1:.bt.action[`.btt.caught] ()!();
      r2:.bt.actionThrow[`.btt.caught] ()!();
      (`kaboom~r1`recovered) and `kaboom~r2`recovered
      }]
    .qtx.nil
    ]
  .qtx.testCase[`delayAndTimers;"test addDelay, scheduleAt/In, ts error isolation, clearTme, pruneTme"][
    .qtx.shouldTrue[`0;"delayed behaviour defers until .bt.ts sym";{
      .btt.reg `.btt.root; .btt.reg `.btt.delayed;
      .btt.hits:0;
      .bt.add[`;`.btt.root]{[v] .bt.md[`v] v};
      .bt.addDelay[`.btt.delayed]{`tipe`time!(`in;01:00:00)};
      .bt.add[`.btt.root;`.btt.delayed]{[v] .btt.hits+:v; .bt.md[`done] 1b};
      .bt.action[`.btt.root] .bt.md[`v] 10;
      beforeHits:.btt.hits;
      .bt.ts `.btt.delayed;
      (0=beforeHits) and 10=.btt.hits
      }]
    .qtx.shouldTrue[`1;"timer error isolation, monotonic ids, and tmeKeepPayload:1b retains full res";{
      .bt.tmeKeepPayload:1b;
      .btt.okVal:0;
      idBad:.bt.scheduleAt[{[x] 'timer_boom};enlist 1;.z.P-00:00:01];
      idOk:.bt.scheduleAt[{[x] .btt.okVal:x+1; x+1};enlist 41;.z.P-00:00:01];
      idPend:.bt.scheduleIn[{[x] x};enlist 99;01:00:00];
      .btt.idPend:idPend; .btt.idOk:idOk;
      .bt.ts .z.P;
      badRes:first exec res from .bt.tme where id=idBad;
      okRes:first exec res from .bt.tme where id=idOk;
      .bt.tmeKeepPayload:0b;
      (idBad<idOk) and (idOk<idPend) and (42=.btt.okVal) and (`timer_boom~badRes`error) and 42~okRes`result
      }]
    .qtx.shouldTrue[`2;"clearTme keeps pending and removes completed";{
      .bt.clearTme[];
      (.btt.idPend in exec id from .bt.tme) and not .btt.idOk in exec id from .bt.tme
      }]
    .qtx.shouldTrue[`3;"pruneTme bounds tme while keeping pending; clearAllTme resets";{
      .bt.maxTme:3;
      {.bt.scheduleAt[{[x] x};enlist x;.z.P-00:00:01]} each til 5;
      .bt.ts .z.P;
      bounded:(count[.bt.tme]<=3) and .btt.idPend in exec id from .bt.tme;
      .bt.clearAllTme[];
      .bt.maxTme:.btt.savedMaxTme;
      bounded and 1=count .bt.tme
      }]
    .qtx.shouldTrue[`4;"tmeKeepPayload:0b keeps pending arg intact, strips ok completed rows, preserves error rows";{
      .bt.clearAllTme[];
      .bt.tmeKeepPayload:0b;
      .btt.reg `.btt.okLoop; .btt.reg `.btt.pendLoop;
      .bt.add[`;`.btt.okLoop]{[blob] .bt.md[`sz] count blob};
      .bt.add[`;`.btt.pendLoop]{[blob] .bt.md[`sz] count blob};
      bigPayload:`blob`meta!(10000#"X";(enlist `k)!enlist 1);
      idPend:.bt.scheduleIn[`.bt.action;(`.btt.pendLoop;bigPayload);01:00:00];
      idActOk:.bt.scheduleAt[`.bt.action;(`.btt.okLoop;bigPayload);.z.P-00:00:01];
      idFnOk:.bt.scheduleAt[{[p] count p};enlist bigPayload;.z.P-00:00:01];
      idFnErr:.bt.scheduleAt[{[p] 'tme_err_keep};enlist bigPayload;.z.P-00:00:01];
      / Pending row retains full payload and matches dedupe expression before execution
      pendRow0:first select from .bt.tme where id=idPend;
      dedupeHit:1=count select from .bt.tme where null runAt, fnc~\:`.bt.action, `.btt.pendLoop~/:{[a] @[{x 0};a;`]} each arg;
      .bt.ts .z.P;
      pendRow1:first select from .bt.tme where id=idPend;
      actRow:first select from .bt.tme where id=idActOk;
      fnOkRow:first select from .bt.tme where id=idFnOk;
      fnErrRow:first select from .bt.tme where id=idFnErr;
      .bt.clearAllTme[];
      dedupeHit and
      ((`.btt.pendLoop;bigPayload)~pendRow0`arg) and
      ((`.btt.pendLoop;bigPayload)~pendRow1`arg) and
      ((enlist `.btt.okLoop)~actRow`arg) and
      ((enlist[`error]!enlist `)~actRow`res) and
      (()~fnOkRow`arg) and
      ((enlist[`error]!enlist `)~fnOkRow`res) and
      ((enlist bigPayload)~fnErrRow`arg) and
      (`tme_err_keep~fnErrRow[`res]`error)
      }]
    .qtx.nil
    ]
  .qtx.testCase[`historyAndDebug;"test maxHistory pruning, clearHistory, trace0/1/2, putAction/putArg/putResult"][
    .qtx.shouldTrue[`0;"clearHistory and maxHistory pruning";{
      .btt.reg `.btt.dbg;
      .bt.add[`;`.btt.dbg]{[bttP1] .bt.md[`bttRes1] bttP1*3};
      .bt.trace:.bt.trace0;
      .bt.clearHistory[];
      c0:count .bt.history;
      .bt.maxHistory:5;
      {.bt.action[`.btt.dbg] .bt.md[`bttP1] x} each til 10;
      (1=c0) and 5=count .bt.history
      }]
    .qtx.shouldTrue[`1;"putAction, putArg, putResult and missing guards";{
      .bt.putAction `.btt.dbg;
      pVal:get `bttP1;
      lastSeq:max exec seq from .bt.history where action=`.btt.dbg,mode=`behaviour;
      .bt.putResult lastSeq;
      rVal:get `bttRes1;
      delete bttP1, bttRes1, allData from `.;
      (9~pVal) and (27~rVal) and
      ((0#`)~.bt.putAction `.btt.doesNotExist) and
      ((0#`)~.bt.putArg -999) and
      ((0#`)~.bt.putResult -999)
      }]
    .qtx.shouldTrue[`2;"trace0/1/2 record expected result and arg";{
      .bt.clearHistory[];
      .bt.maxHistory:100;
      .bt.trace:.bt.trace0;
      .bt.action[`.btt.dbg] .bt.md[`bttP1] 3;
      r0:last .bt.history;
      .bt.trace:.bt.trace1;
      .bt.action[`.btt.dbg] .bt.md[`bttP1] 4;
      r1:last .bt.history;
      .bt.trace:.bt.trace2;
      .bt.action[`.btt.dbg] .bt.md[`bttP1] 5;
      r2:last .bt.history;
      (9~r0[`result]`bttRes1) and
      (100h=type r1`result) and ("{}"~string r1`result) and
      (100h=type r2`arg) and ("{}"~string r2`arg) and
      (100h=type r2`result) and ("{}"~string r2`result)
      }]
    .qtx.shouldTrue[`3;"outputTrace0 skips non-matching actions silently";{
      .bt.showTrace:`$();
      ()~.bt.outputTrace0 `action`error!(`.btt.dbg;`)
      }]
    .qtx.shouldTrue[`4;"traceErr strips healthy payloads, retains error payloads, and supports putArg on errors";{
      .bt.clearHistory[];
      .bt.maxHistory:100;
      .bt.trace:.bt.traceErr;
      .btt.reg `.btt.errDbg;
      .bt.add[`;`.btt.errDbg]{[bttP2] if[bttP2<0;'neg_val]; .bt.md[`bttRes2] bttP2*2};
      .bt.action[`.btt.errDbg] .bt.md[`bttP2] 5;
      okRow:last .bt.history;
      .bt.action[`.btt.errDbg] .bt.md[`bttP2] -7;
      errRow:last select from .bt.history where action=`.btt.errDbg, mode=`behaviour, not null error;
      .bt.putArg errRow`seq;
      restored:get `bttP2;
      delete bttP2, allData from `.;
      (null okRow`error) and (100h=type okRow`arg) and (100h=type okRow`result) and
      (`neg_val~errRow`error) and (-7~restored)
      }]
    .qtx.shouldTrue[`5;".bt.init merges .bt.defaultConfig with .import.config[`bt] via deepMerge (missing, partial, full, unknown)";{
      .bt.clearHistory[]; .bt.clearAllTme[];
      / 1. No user bt config -> falls back to prod-safe .bt.defaultConfig
      .bt.trace:.bt.trace0; .bt.tmeKeepPayload:1b; .bt.maxTme:9999j; .bt.maxHistory:9999j;
      .import.config:()!();
      .bt.action[`.import.init] ()!();
      okDef:(.bt.trace~.bt.traceErr) and (0b~.bt.tmeKeepPayload) and (1000j~.bt.maxTme) and (2000j~.bt.maxHistory);
      / 2. Partial user bt config -> user keys override defaults while unspecified keys keep defaultConfig
      .import.config:enlist[`bt]!enlist `trace`maxTme!(`trace0;500j);
      .bt.init[];
      okPart:(.bt.trace~.bt.trace0) and (0b~.bt.tmeKeepPayload) and (500j~.bt.maxTme) and (2000j~.bt.maxHistory);
      / 3. Full user bt config
      .import.config:enlist[`bt]!enlist `trace`tmeKeepPayload`maxTme`maxHistory`outputTrace`showTrace!(`traceErr;0b;123j;456j;`outputTrace1;`foo`bar);
      .bt.action[`.import.init] ()!();
      ok1:(.bt.trace~.bt.traceErr) and (0b~.bt.tmeKeepPayload) and (123j~.bt.maxTme) and (456j~.bt.maxHistory) and (.bt.outputTrace~.bt.outputTrace1) and (`foo`bar~.bt.showTrace);
      / 4. Unknown trace/outputTrace warn & leave current handlers intact
      .import.config:enlist[`bt]!enlist `trace`tmeKeepPayload`maxTme`maxHistory`outputTrace!(`bogusTrace;1b;999f;888f;`bogusOut);
      .bt.init[];
      ok2:(.bt.trace~.bt.traceErr) and (1b~.bt.tmeKeepPayload) and (999j~.bt.maxTme) and (888j~.bt.maxHistory) and (.bt.outputTrace~.bt.outputTrace1);
      .bt.outputTrace:.bt.outputTrace0;
      okDef and okPart and ok1 and ok2
      }]
    .qtx.shouldTrue[`6;"10k-tick recurring timer soak with 130KB allData stays under 2MB serialized";{
      .bt.clearHistory[]; .bt.clearAllTme[];
      .bt.tmeKeepPayload:0b;
      .bt.trace:.bt.traceErr;
      .bt.maxTme:1000j;
      .bt.maxHistory:2000j;
      .btt.reg `.btt.soak;
      .bt.add[`;`.btt.soak]{[allData] .bt.md[`tick] 1j};
      .bt.addDelay[`.btt.soak]{`tipe`time!(`in;00:00:00)};
      .bt.addOnlyBehaviour[`.btt.soak;`.btt.soak];
      bigData:`blob`extra!(130000#"A";`a`b!(1;2));
      .bt.scheduleAt[`.bt.action;(`.btt.soak;bigData);.z.P-00:00:01];
      / Execute 10,000 recurring ticks
      do[10000; .bt.ts .z.P];
      tmeBytes:count -8!.bt.tme;
      histBytes:count -8!.bt.history;
      .bt.clearAllTme[]; .bt.clearHistory[];
      (tmeBytes + histBytes) < 2000000j
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
