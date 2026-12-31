
d)lib %btick2%/qlib/btviz/btviz.q
 Behaviour-graph extractor and Mermaid Markdown visualizer for btick2 (.bt.behaviours + .bt.repository + optional .bt.history overlay), supporting in-session, isolated per-blib plugin, and full plant.json per-process + cross-process bus choreography diagrams.
 q) .import.require `btviz

.import.require`plant;

.btviz.plumbingNs:`heartbeat`berror`setPort`randomSeed`import`bt

.btviz.summary:{ `extract`mermaid`inspectLibs`inspectPlant`plantChoreography`blibReport`plantReport }

d).btviz.summary
 Return the list of public functions provided by btviz
 q) .btviz.summary[]

.btviz.symNs:{[s]
 if[null s;:`];
 st:string s;
 if[0=count st;:`];
 if["."=first st;st:1_st];
 `$first "." vs st
 }

.btviz.isIdentChar:{[ch]
 (ch in .Q.a,.Q.A,.Q.n,"._")
 }

.btviz.scanDotSyms:{[txt]
 if[(not 10h=type txt) or 0=count txt;:0#`];
 idx:where txt="`";
 if[0=count idx;:0#`];
 n:count txt;
 out:{[txt;n;i]
  j:i+1;
  if[(j>=n) or not "."=txt j;:`];
  k:j+1;
  while[(k<n) and .btviz.isIdentChar txt k;k+:1];
  if[(k<=j+1);:`];
  tok:j _ k#txt;
  if["."=last tok;tok:-1_tok];
  if[2>count tok;:`];
  `$tok
  }[txt;n;] each idx;
 distinct out except `
 }

.btviz.scanTopicsFromFn:{[fnc;isBusPub]
 if[not (type fnc) in 100 104h;:0#`];
 txt:@[{string x};fnc;""];
 if[0=count txt;:0#`];
 hasTopicHint:isBusPub or (0<count ss[txt;"sendTweet"]) or (0<count ss[txt;"`topic"]) or (0<count ss[txt;"emitCdbReload"]);
 if[not hasTopicHint;:0#`];
 cands:.btviz.scanDotSyms txt;
 / Drop known non-topic framework helpers/actions
 drop:`.bt.action`.bt.md`.bt.print`.bt.stdOut`.bt.stdOut0`.bt.tme`.bt.history`.bt.behaviours`.bt.repository`.bt.execute`.bus.sendTweet`.bus.con`.bus.tcon`.bus.receiveBulk`.bus.server.con.handshake`.self.proc`.self.process`.self.schema`.self.arg`.hopen.add`.hopen.con`.Q.dd`.Q.chk`.Q.w`.Q.gc`.z.p`.z.P`.z.d`.z.D`.z.t`.z.T`.z.w`.z.W`.z.i`.tick.emitCdbReload`.tick.proc`.tick.hdbPath`.tick.symFile`.tick.zd`.tick.c`.tick.t`.tick.u`.tick.a`.tick.con`.tick.schemas`.tick.eod`.tick.files`.tick.l`.tick.L`.tick.d`.tick.i`.tick.j`.tick.nLogFile`.tick.logFiles`.tick.gw.con`.tick.cdb.date`.tick.cdb.dir`.tick.cdb.chunks`.tick.cdb.loadedTables`.tick.cdb.minDate`.tick.cdb.pendingDate`.tick.rdb.trimCfg`.tick.rdb.trimmed`.bf.jobs`.bf.schemas`.bf.con;
 if[0<count ss[txt;"`topic"];
  / Extract specifically backtick symbols appearing after `topic
  tpos:first ss[txt;"`topic"];
  seg:$[null tpos;txt;tpos _ txt];
  tCands:.btviz.scanDotSyms seg;
  tCands:tCands where (not tCands in drop) and 2<count each "." vs/:string tCands;
  if[(0<count ss[seg;"(`.tick.eod"]) or (0<count ss[seg;"`.tick.eod;"]);tCands:distinct tCands,`.tick.eod];
  if[(0<count ss[seg;"(`.tick.logFiles"]) or (0<count ss[seg;"`.tick.logFiles;"]);tCands:distinct tCands,`.tick.logFiles];
  :distinct tCands
  ];
 if[0<count ss[txt;"emitCdbReload"];:enlist `.cdb.reload];
 cands where (not cands in drop) and 2<count each "." vs/:string cands
 }

.btviz.scanHelperEmits:{[nss]
 nsList:(distinct (),nss) except `bt`btviz`qtx`doc`import`self`util`os`json`tidyq`plant`pm2`pm3`dbmaint`qlang`datetime`conem`repository`baum`proto`compute`remote`rlang`tp;
 if[0=count nsList;:flip`fn`ns`topic!"sss"$\:()];
 rows:raze {[ns]
  nsSym:`$".",string ns;
  ks:@[{key x};nsSym;0#`];
  if[(not 11h=type ks) or 0=count ks;:()];
  ks:ks except `;
  raze {[ns;nsSym;k]
   fSym:`$string[nsSym],".",string k;
   v:@[get;fSym;(::)];
   if[not (type v) in 100 104h;:()];
   ts:.btviz.scanTopicsFromFn[v;0b];
   if[0=count ts;:()];
   ([]fn:count[ts]#fSym;ns:count[ts]#ns;topic:ts)
   }[ns;nsSym;] each ks
  } each nsList;
 if[0=count rows;:flip`fn`ns`topic!"sss"$\:()];
 distinct rows
 }

.btviz.extract:{[opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 withHist:$[`withHistory in key o;1b~"b"$o`withHistory;0b];
 bTbl:select trigger,sym from 0!.bt.behaviours where (not null trigger), not null sym;
 rTbl:select sym,mode,fnc,arg from 0!.bt.repository where not null sym;
 allSyms:asc distinct (exec sym from rTbl),(exec trigger from bTbl),(exec sym from bTbl);
 busSendSrcs:exec distinct trigger from bTbl where sym=`.bus.sendTweet;
 hTbl:$[withHist and `history in key `.bt;
  select execCnt:count i, errCnt:sum not null error by action from .bt.history where (not null action), mode=`behaviour;
  1!flip`action`execCnt`errCnt!"sjj"$\:()];
 nodes:{[rTbl;bTbl;busSendSrcs;hTbl;s]
  rs:select from rTbl where sym=s;
  ms:exec mode from rs;
  behRows:select from rs where mode=`behaviour;
  hasBeh:0<count behRows;
  behFnc:$[hasBeh;first behRows`fnc;(::)];
  behArgs:$[hasBeh;(first behRows`arg) except `;0#`];
  isBusPub:s in busSendSrcs;
  emits:.btviz.scanTopicsFromFn[behFnc;isBusPub];
  isRoot:not s in bTbl`sym;
  hr:hTbl s;
  ec:$[null hr`execCnt;0j;hr`execCnt];
  erc:$[null hr`errCnt;0j;hr`errCnt];
  `sym`ns`hasBeh`hasIff`hasDelay`hasCatch`isRoot`isBusPub`args`emits`execCnt`errCnt!(
   s;.btviz.symNs s;hasBeh;`iff in ms;`delay in ms;`catch in ms;isRoot;isBusPub;behArgs;emits;ec;erc)
  }[rTbl;bTbl;busSendSrcs;hTbl;] each allSyms;
 nodesTbl:$[0=count nodes;
  flip`sym`ns`hasBeh`hasIff`hasDelay`hasCatch`isRoot`isBusPub`args`emits`execCnt`errCnt!(`$();`$();0#0b;0#0b;0#0b;0#0b;0#0b;0#0b;();();0#0j;0#0j);
  nodes];
 / For pass-through .bus.sendTweet forwarders with empty emits (e.g. .tick.send.cdb.reload), inherit emits from direct upstream trigger(s)
 if[0<count nodesTbl;
  emMap:exec sym!emits from nodesTbl;
  nodesTbl:update emits:{[bTbl;emMap;s;isP;em]
   if[(not isP) or 0<count em;:em];
   ups:exec distinct trigger from bTbl where sym=s;
   distinct raze (),/:emMap ups
   }[bTbl;emMap]'[sym;isBusPub;emits] from nodesTbl;
  ];
 nodeMap:1!select sym,hasIff,hasDelay from nodesTbl;
 edgesTbl:update hasIff:0b^hasIff, hasDelay:0b^hasDelay, isSelf:trigger=sym, isBusSend:sym=`.bus.sendTweet from bTbl lj nodeMap;
 scanNss:$[`scanNs in key o;(),o`scanNs;distinct (exec ns from nodesTbl),`bf`tick`bus`heartbeat`berror`ctrl`hk`watch`sched];
 helperEmits:.btviz.scanHelperEmits scanNss;
 / Drop helperEmits whose fn is already a registered behaviour node
 helperEmits:select from helperEmits where not fn in allSyms;
 `nodes`edges`helperEmits`withHistory!(nodesTbl;edgesTbl;helperEmits;withHist)
 }

d).btviz.extract
 Extract the current session's behaviour graph (nodes, edges, helperEmits) from .bt.behaviours, .bt.repository, and optionally .bt.history
 q) .btviz.extract ()!()
 q) .btviz.extract enlist[`withHistory]!enlist 1b

.btviz.escLabel:{[s]
 ssr[ssr[s;enlist "\"";enlist "'"];enlist "\n";enlist " "]
 }

.btviz.filterGraph:{[g;plumb;ownNs]
 nodes:g`nodes; edges:g`edges;
 hEmits:$[`helperEmits in key g;g`helperEmits;flip`fn`ns`topic!"sss"$\:()];
 hideNs:.btviz.plumbingNs except ownNs;
 if[plumb=`hide;
  keepSyms:exec sym from nodes where not ns in hideNs;
  nodes:select from nodes where sym in keepSyms;
  edges:select from edges where (trigger in keepSyms), sym in keepSyms;
  hEmits:select from hEmits where not ns in hideNs;
  connSyms:distinct (exec trigger from edges),(exec sym from edges);
  if[0<count nodes;
   nodes:select from nodes where (sym in connSyms) or (not ns in `action`hopen`bus) or (ns in ownNs);
   ];
  ];
 `nodes`edges`helperEmits`hideNs!(nodes;edges;hEmits;hideNs)
 }

.btviz.mermaid:{[g;opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 dir:$[`dir in key o;$[10h=type o`dir;o`dir;string o`dir];"TD"];
 plumb:$[`plumbing in key o;$[10h=type o`plumbing;`$o`plumbing;o`plumbing];`hide];
 ownNs:$[`ownNs in key o;(),o`ownNs;0#`];
 showArgs:$[`showArgs in key o;1b~"b"$o`showArgs;0b];
 withHist:$[`withHistory in key o;1b~"b"$o`withHistory;1b~g`withHistory];
 showHelpers:$[`showHelpers in key o;1b~"b"$o`showHelpers;1b];
 fg:.btviz.filterGraph[g;plumb;ownNs];
 nodes:fg`nodes; edges:fg`edges; hEmits:fg`helperEmits; hideNs:fg`hideNs;
 syms:exec sym from nodes;
 idMap:syms!{`$"n",string x} each til count syms;
 lines:enlist "flowchart ",dir;
 / Emit node declarations (optionally splitting plumbing into compact subgraph)
 mkNodeLine:{[idMap;showArgs;withHist;r]
  nid:string idMap r`sym;
  badges:();
  if[r`hasIff;badges,:enlist "iff"];
  if[r`hasDelay;badges,:enlist "delay"];
  if[r`hasCatch;badges,:enlist "catch"];
  lbl:string r`sym;
  if[0<count badges;lbl:lbl," [",(", " sv badges),"]"];
  if[showArgs and 0<count r`args;lbl:lbl," (",(", " sv string r`args),")"];
  if[withHist;lbl:lbl," {x",string[r`execCnt],$[0<r`errCnt;", err:",string r`errCnt;""],"}"];
  lbl:.btviz.escLabel lbl;
  cls:$[withHist;$[0<r`errCnt;"histErr";0<r`execCnt;"histOk";"histSkip"];
        r[`sym]=`.bus.sendTweet;"busSink";
        r`isRoot;"root";
        r`hasDelay;"timer";
        r`hasIff;"guarded";
        r`hasCatch;"catchNode";
        "normal"];
  shape:$[r`isRoot;"([\"",lbl,"\"])";
          r[`sym]=`.bus.sendTweet;"[[\"",lbl,"\"]]";
          "[\"",lbl,"\"]"];
  "  ",nid,shape,":::",cls
  };
 $[plumb=`compact;
  [mainN:select from nodes where not ns in hideNs;
   plumbN:select from nodes where ns in hideNs;
   lines:lines,mkNodeLine[idMap;showArgs;withHist;] each mainN;
   if[0<count plumbN;
    lines:lines,enlist "  subgraph plumbing[\"Ops Plumbing\"]";
    lines:lines,("  ",/:mkNodeLine[idMap;showArgs;withHist;] each plumbN);
    lines:lines,enlist "  end";
    ];
   ];
  lines:lines,mkNodeLine[idMap;showArgs;withHist;] each nodes];
 / Emit imperative API helper publisher nodes (e.g. .bf.commit -> .bus.sendTweet)
 if[showHelpers and 0<count hEmits;
  hGrp:0!select topics:distinct topic by fn from hEmits;
  hasBusSink:`.bus.sendTweet in syms;
  if[not hasBusSink;
   busId:"nbus";
   lines:lines,enlist "  ",busId,"[[\".bus.sendTweet\"]]:::busSink";
   ];
  busId:$[hasBusSink;string idMap `.bus.sendTweet;"nbus"];
  hIdx:0;
  while[hIdx<count hGrp;
   hr:hGrp hIdx;
   hid:"h",string hIdx;
   hlbl:.btviz.escLabel (string hr`fn)," [api]";
   lines:lines,enlist "  ",hid,"[\"",hlbl,"\"]:::apiPub";
   tlbl:.btviz.escLabel ", " sv string (),hr`topics;
   lines:lines,enlist "  ",hid," -. \"",tlbl,"\" .-> ",busId;
   hIdx+:1;
   ];
  ];
 / Emit edges
 nodeEmits:exec sym!emits from nodes;
 eLines:{[idMap;nodeEmits;r]
  if[not (r[`trigger] in key idMap) and r[`sym] in key idMap;:""];
  src:string idMap r`trigger;
  dst:string idMap r`sym;
  elbl:"";
  if[r`isBusSend;
   ts:(),nodeEmits r`trigger;
   if[0<count ts;elbl:", " sv string ts];
   ];
  if[(0=count elbl) and r`hasDelay;elbl:$[r`isSelf;"loop (delay)";"delay"]];
  if[(0=count elbl) and r`hasIff;elbl:"iff"];
  elbl:.btviz.escLabel elbl;
  arrow:$[(r`hasDelay) or r`isBusSend;
   $[0<count elbl;" -. \"",elbl,"\" .-> ";" -.-> "];
   $[0<count elbl;" -->|\"",elbl,"\"| ";" --> "]];
  "  ",src,arrow,dst
  }[idMap;nodeEmits;] each edges;
 lines:lines,eLines where 0<count each eLines;
 / Class definitions
 lines:lines,(
  "  classDef root fill:#e8f1fb,stroke:#2b6cb0,stroke-width:2px,color:#1a365d";
  "  classDef guarded fill:#fefcbf,stroke:#b7791f,stroke-width:1.5px,color:#744210";
  "  classDef timer fill:#f3e8ff,stroke:#6b46c1,stroke-width:1.5px,color:#44337a";
  "  classDef catchNode fill:#e6fffa,stroke:#2c7a7b,stroke-width:1.5px,color:#234e52";
  "  classDef busSink fill:#edf2f7,stroke:#4a5568,stroke-width:2px,color:#1a202c";
  "  classDef apiPub fill:#f0fff4,stroke:#2f855a,stroke-dasharray:4 2,color:#22543d";
  "  classDef normal fill:#ffffff,stroke:#718096,color:#1a202c"
  );
 if[withHist;
  lines:lines,(
   "  classDef histOk fill:#c6f6d5,stroke:#2f855a,stroke-width:2px,color:#22543d";
   "  classDef histErr fill:#fed7d7,stroke:#c53030,stroke-width:2px,color:#742a2a";
   "  classDef histSkip fill:#f7fafc,stroke:#cbd5e0,color:#718096"
   );
  ];
 "\n" sv lines
 }

d).btviz.mermaid
 Render an extracted behaviour graph dict as a Mermaid flowchart (TD or LR) with semantic badges, plumbing filtering (`hide|`compact|`show), and optional .bt.history overlay
 q) .btviz.mermaid[.btviz.extract ()!(); `plumbing`dir!(`hide;`TD)]

.btviz.qExe:{[]
 qh:getenv `QHOME;
 if[(0<count qh) and "w"=first string .z.o;
  p:.self.normPath[qh],"/w64/q.exe";
  if[(hsym `$p)~key hsym `$p;:p];
  ];
 if[(0<count qh) and not "w"=first string .z.o;
  p:.self.normPath[qh],"/",string[.z.o],"/q";
  if[(hsym `$p)~key hsym `$p;:p];
  ];
 "q"
 }

.btviz.inspectLibs:{[libs;opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 libList:$[10h=type libs;`${"," vs x} libs;(),libs];
 libList:libList where not null libList;
 extraFiles:$[`extraFiles in key o;o`extraFiles;()];
 cfgJson:$[`json in key o;o`json;.import.json];
 tag:"btviz_",string[.z.i],"_",string "j"$.z.P;
 tmpDir:.self.normPath[.self.userTmp];
 specFile:tmpDir,"/",tag,"_spec.dat";
 outFile:tmpDir,"/",tag,"_out.dat";
 spec:`libs`extraFiles`json`opts!(libList;extraFiles;cfgJson;o);
 (hsym `$specFile) 1: -8!spec;
 qexe:.btviz.qExe[];
 wScript:.self.btick2,"/qlib/btviz/worker.q";
 qCmd:$["w"=first string .z.o;
  "\"\"",qexe,"\" \"",wScript,"\" -spec \"",specFile,"\" -out \"",outFile,"\" -q\"";
  "\"",qexe,"\" \"",wScript,"\" -spec \"",specFile,"\" -out \"",outFile,"\" -q"];
 @[system;qCmd;{()}];
 res:$[(hsym `$outFile)~key hsym `$outFile;-9!read1 hsym `$outFile;`ok`error!(0b;"worker_no_output")];
 @[hdel;hsym `$specFile;{()}];
 @[hdel;hsym `$outFile;{()}];
 if[(99h=type res) and 1b~res`ok;:res`graph];
 .bt.stdOut0[`error;`btviz] .bt.print["worker failed for libs=%0: %1"] ("," sv string libList;$[(99h=type res) and `error in key res;res`error;"unknown"]);
 '`.btviz.worker_failed
 }

d).btviz.inspectLibs
 Spawn a clean isolated q subprocess to load libs (and optional extraFiles) without running .action.init, returning the extracted behaviour graph
 q) .btviz.inspectLibs[`bus.client`tick.cdb; ()!()]

.btviz.collapseInstances:{[procTbl]
 / Group multi-instance processes (e.g. hdb0/hdb1, cdb0/cdb1) that share env + lib + base name
 if[0=count procTbl;:update instCnt:0#0j, dispProc:0#` from procTbl];
 baseOf:{[p] s:string p; while[(1<count s) and (last s) in .Q.n;s:-1_s]; `$s};
 p1:update baseProc:baseOf each proc, libKey:{"," sv string x} each lib from procTbl;
 grp:0!select instCnt:count i, firstRow:first i by env, baseProc, libKey from p1;
 rows:p1 grp`firstRow;
 update instCnt:grp`instCnt, dispProc:{[bp;p;n] $[n>1;bp;p]}'[grp`baseProc;proc;grp`instCnt] from rows
 }

.btviz.inspectPlant:{[arg0;opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 a:arg0;
 if[not `jobj in key a;a:.plant.dset[a;`jobj;.plant.load a]];
 if[not `root in key a;a:.plant.dset[a;`root;.plant.resolveRoot $[`repo in key a;a`repo;`btick2]]];
 if[not `repo in key a;a:.plant.dset[a;`repo;`btick2]];
 procTbl:.plant.process a;
 if[`env in key o;
  ef:o`env;
  if[(not null ef) and not ef=`all;procTbl:select from procTbl where env=ef];
  ];
 if[`proc in key o;
  pf:o`proc;
  if[(not null pf) and not pf=`all;procTbl:select from procTbl where (proc=pf) or luid=pf];
  ];
 expand:$[`expandInstances in key o;1b~"b"$o`expandInstances;0b];
 rows:$[expand;update instCnt:count[i]#1j, dispProc:proc from procTbl;.btviz.collapseInstances procTbl];
 cfgJson:$[`json in key o;o`json;.import.json];
 items:{[cfgJson;o;r]
  fdir:key r`fileDir;
  fdir:$[11h=type fdir;asc fdir where fdir like "*.q";0#`];
  eFiles:$[0=count fdir;();{ (1_string x),"/",string y }[r`fileDir;] each fdir];
  g:.btviz.inspectLibs[r`lib;(`json`extraFiles!(cfgJson;eFiles)),o];
  `env`proc`dispProc`luid`instCnt`lib`graph!(r`env;r`proc;r`dispProc;r`luid;r`instCnt;r`lib;g)
  }[cfgJson;o;] each rows;
 `plant`repo`items!(a`plant;a`repo;items)
 }

d).btviz.inspectPlant
 Inspect every process in a plant.json via isolated subprocesses (loading each proc's lib list + fileDir/*.q without running .action.init)
 q) .btviz.inspectPlant[`repo`plant!(`btick2;`cdb); ()!()]

.btviz.plantChoreography:{[plantRes;opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 dir:$[`dir in key o;$[10h=type o`dir;o`dir;string o`dir];"LR"];
 plumb:$[`plumbing in key o;$[10h=type o`plumbing;`$o`plumbing;o`plumbing];`hide];
 items:plantRes`items;
 if[0=count items;:"flowchart ",dir,"\n  empty[\"No processes\"]"];
 / Build per-process subscribed root topics and emitted topics
 pInfo:{[plumb;it]
  g:it`graph;
  nsFilter:$[plumb=`hide;.btviz.plumbingNs;0#`];
  subRoots:exec distinct sym from g[`nodes] where isRoot, hasBeh, not ns in nsFilter, not ns in `action`hopen`bus;
  behEmits:distinct raze exec emits from g[`nodes] where not ns in nsFilter;
  hEmits:exec distinct topic from g[`helperEmits] where not ns in nsFilter;
  allEmits:(distinct behEmits,hEmits) except `;
  lbl:string[it`env],".",string[it`dispProc],$[1<it`instCnt;" (x",string[it`instCnt],")";""];
  `key`env`lbl`subs`emits!(it`luid;it`env;lbl;subRoots;allEmits)
  }[plumb;] each items;
 / Match emitters -> subscribers (same env, or cross-env if topic matches)
 pKeys:pInfo`key;
 pidMap:pKeys!{`$"p",string x} each til count pKeys;
 allSubs:distinct raze pInfo`subs;
 links:raze {[pInfo;allSubs;src]
  em:src[`emits] inter allSubs;
  if[0=count em;:()];
  raze {[src;dst]
   if[src[`key]=dst`key;:()];
   if[not src[`env]=dst`env;:()];
   shared:src[`emits] inter dst`subs;
   if[0=count shared;:()];
   ([]src:count[shared]#src`key;dst:count[shared]#dst`key;topic:shared)
   }[src;] each pInfo
  }[pInfo;allSubs;] each pInfo;
 lines:enlist "flowchart ",dir;
 / Emit process nodes grouped by env
 envs:distinct pInfo`env;
 eIdx:0;
 while[eIdx<count envs;
  ev:envs eIdx;
  evRows:select from pInfo where env=ev;
  lines:lines,enlist "  subgraph env_",string[ev],"[\"env: ",string[ev],"\"]";
  lines:lines,{[pidMap;r] "    ",string[pidMap r`key],"[\"",.btviz.escLabel[r`lbl],"\"]:::procNode"}[pidMap;] each evRows;
  lines:lines,enlist "  end";
  eIdx+:1;
  ];
 / Group links by (src, dst) for clean edge labels
 if[0<count links;
  lGrp:0!select topics:asc distinct topic by src, dst from links;
  lines:lines,{[pidMap;r]
   "  ",string[pidMap r`src]," -->|\"",.btviz.escLabel[", " sv string (),r`topics],"\"| ",string pidMap r`dst
   }[pidMap;] each lGrp;
  ];
 lines:lines,enlist "  classDef procNode fill:#ebf8ff,stroke:#2b6cb0,stroke-width:2px,color:#1a365d";
 "\n" sv lines
 }

d).btviz.plantChoreography
 Render a cross-process Mermaid flowchart linking every process's emitted bus topics to subscribing processes in the same plant
 q) .btviz.plantChoreography[.btviz.inspectPlant[`repo`plant!(`btick2;`cdb); ()!()]; ()!()]

.btviz.blibCatalog:{[]
 ([]
  name:`tick.stream`tick.hft`tick.sub`tick.replay`tick.cdb`tick.hdb`tick.gw`tick.legacy`bf`ctrl`hk`watch`sched`bus.server`bus.client`heartbeat.server`heartbeat.client`berror.server`berror.client`setPort`randomSeed;
  libs:(`tick.stream;`tick.stream`tick.hft;`tick.sub;`tick.replay;`tick.cdb;`tick.hdb;`tick.gw;`tick.stream`tick.legacy;`bf;`ctrl;`hk;`watch;`sched;`bus.server;`bus.client;`heartbeat.server;`heartbeat.client;`berror.server;`berror.client;`setPort;`randomSeed);
  ownNs:(enlist `tick;enlist `tick;enlist `tick;enlist `tick;enlist `tick;enlist `tick;enlist `tick;enlist `tick;enlist `bf;enlist `ctrl;enlist `hk;enlist `watch;enlist `sched;enlist `bus;enlist `bus;enlist `heartbeat;enlist `heartbeat;enlist `berror;enlist `berror;enlist `setPort;enlist `randomSeed)
  )
 }

.btviz.blibReport:{[opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 libFilter:$[`lib in key o;o`lib;`all];
 plumb:$[`plumbing in key o;o`plumbing;`hide];
 dir:$[`dir in key o;o`dir;`TD];
 cat:.btviz.blibCatalog[];
 if[(not null libFilter) and not libFilter=`all;
  lf:(),libFilter;
  cat:select from cat where (name in lf) or (first each ownNs) in lf;
  ];
 secs:{[plumb;dir;o;r]
  g:.btviz.inspectLibs[r`libs;o];
  fg:.btviz.filterGraph[g;plumb;r`ownNs];
  mm:.btviz.mermaid[g;`plumbing`dir`ownNs!(plumb;dir;r`ownNs)];
  nCnt:count fg`nodes; eCnt:count fg`edges;
  rCnt:count select from fg[`nodes] where isRoot;
  tCnt:count select from fg[`nodes] where hasDelay;
  hdr:"### `",string[r`name],"` (nodes=",string[nCnt],", edges=",string[eCnt],", roots=",string[rCnt],", timers=",string[tCnt],")";
  "\n" sv (hdr;"";"```mermaid";mm;"```";"")
  }[plumb;dir;o;] each cat;
 "\n" sv ("## `blib` Behaviour Graphs";""),secs
 }

d).btviz.blibReport
 Generate a complete Markdown report with Mermaid flowcharts for all (or selected) btick2 blib plugins via isolated subprocesses
 q) .btviz.blibReport enlist[`lib]!enlist `tick

.btviz.plantReport:{[arg0;opts]
 o:$[(99h=type opts) and 0<count opts;opts;()!()];
 plumb:$[`plumbing in key o;o`plumbing;`hide];
 dir:$[`dir in key o;o`dir;`TD];
 pr:.btviz.inspectPlant[arg0;o];
 choreo:.btviz.plantChoreography[pr;`plumbing`dir!(plumb;`LR)];
 hdr:(
  "# Plant Behaviour Graphs: `",string[pr`repo],":",string[pr`plant],"`";
  "";
  "## Cross-Process Bus Choreography";
  "";
  "```mermaid";
  choreo;
  "```";
  "";
  "## Per-Process Behaviour Graphs";
  ""
  );
 secs:{[plumb;dir;it]
  g:it`graph;
  fg:.btviz.filterGraph[g;plumb;0#`];
  mm:.btviz.mermaid[g;`plumbing`dir!(plumb;dir)];
  lbl:string[it`env],".",string[it`dispProc],$[1<it`instCnt;" (x",string[it`instCnt],")";""];
  libStr:", " sv string it`lib;
  nCnt:count fg`nodes; eCnt:count fg`edges;
  tCnt:count select from fg[`nodes] where hasDelay;
  "\n" sv (
   "### `",lbl,"`";
   "";
   "- **Libs:** `",libStr,"`";
   "- **Graph:** ",string[nCnt]," nodes, ",string[eCnt]," edges, ",string[tCnt]," timer(s)";
   "";
   "```mermaid";
   mm;
   "```";
   ""
   )
  }[plumb;dir;] each pr`items;
 "\n" sv hdr,secs
 }

d).btviz.plantReport
 Generate a complete Markdown report with cross-process bus choreography and per-process Mermaid flowcharts for a plant.json
 q) .btviz.plantReport[`repo`plant!(`btick2;`cdb); ()!()]
