
d)lib %btick2%/blib/hk/engine.q
 Pure headless housekeeping engine for blib/hk: date extraction, fast HDB partition safety gate, multi-tier log/staging/custom-dir retention planning, cross-platform compression (zstd/gzip/zip/none), dryRun execution, and per-env disk/volume usage reporting (zero IPC, zero timers).
 q) .import.require `hk.engine

.import.require`os;

.hk.eng.summary:{ `extractDate`isCompressed`hdbPartReady`detectCompressor`compressFile`planEnv`planCustomDir`executePlan`dirUsage`volFreeInfo`diskReport }

d).hk.eng.summary
 Return the list of public functions provided by hk.engine
 q) .hk.eng.summary[]

.hk.eng.emptyPlan:{[]
 flip`env`category`path`dt`ageDays`bytes`action`reason!(`$();`$();();0#0Nd;0#0j;0#0j;`$();())
 }

.hk.eng.emptyEvents:{[]
 flip`time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(`timestamp$();`$();`$();`$();();0#0Nd;0#0j;0#0j;0#0b;())
 }

.hk.eng.emptyDisk:{[]
 flip`time`env`subdir`files`usedMB`freeVolMB`freeVolPct!(`timestamp$();`$();`$();0#0j;0#0f;0#0f;0#0f)
 }

.hk.eng.toStr:{[x]
 if[10h=type x;:x];
 if[-10h=type x;:enlist x];
 if[-11h=type x;:$[null x;"";string x]];
 if[any x~/:(::;`);:""];
 $[0h=type x;$[0=count x;"";.hk.eng.toStr first x];string x]
 }

.hk.eng.toSym:{[x;def]
 if[-11h=type x;:$[null x;def;x]];
 if[10h=type x;:$[0=count trim x;def;`$trim x]];
 def
 }

.hk.eng.toLong:{[x;def]
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;"j"$x]];
 if[10h=type x;:def^"J"$trim x];
 def
 }

.hk.eng.toFloat:{[x;def]
 if[(type x) in -9 -8 -7 -6 -5h;:$[null x;def;"f"$x]];
 if[10h=type x;:def^"F"$trim x];
 def
 }

.hk.eng.toBool:{[x;def]
 if[-1h=type x;:x];
 if[(type x) in -7 -6 -5 -9 -8h;:$[null x;def;0<>x]];
 if[-11h=type x;:$[x in `true`yes`on`1;1b;x in `false`no`off`0;0b;def]];
 if[10h=type x;:def^`true`yes`on`1`false`no`off`0!(1b;1b;1b;1b;0b;0b;0b;0b) `$lower trim x];
 def
 }

.hk.eng.extractDate:{[name]
 s:.hk.eng.toStr name;
 if[8>count s;:0Nd];
 / Scan for YYYY.MM.DD or YYYY-MM-DD (10 chars)
 n:count s;
 i:0;
 while[i <= n-10;
  sub:10#i _ s;
  if[(all sub[0 1 2 3 5 6 8 9] in .Q.n) and (sub[4] in ".-") and sub[4]=sub[7];
   d:"D"$ssr[sub;"-";"."];
   if[not null d;:d];
   ];
  i+:1;
  ];
 / Fallback: scan for YYYYMMDD (8 digits)
 i:0;
 while[i <= n-8;
  sub:8#i _ s;
  if[all sub in .Q.n;
   yr:"J"$4#sub;
   if[(yr>=1990) and yr<=2100;
    d:"D"$(4#sub),".",(2#4 _ sub),".",6 _ sub;
    if[not null d;:d];
    ];
   ];
  i+:1;
  ];
 0Nd
 }

d).hk.eng.extractDate
 Extract a kdb+ date (YYYY.MM.DD, YYYY-MM-DD, or YYYYMMDD) from a filename or directory name, returning 0Nd if none found
 q) .hk.eng.extractDate "sol_2026.12.20_0001.log"

.hk.eng.isCompressed:{[name]
 s:lower .hk.eng.toStr name;
 any s like/: ("*.zst";"*.gz";"*.zip";"*.bz2";"*.xz")
 }

d).hk.eng.isCompressed
 Return 1b if a filename has a recognized archive/compression extension (.zst, .gz, .zip, .bz2, .xz)
 q) .hk.eng.isCompressed "tick_2026.12.20.zst"

.hk.eng.splayHasData:{[tblDir]
 dFile:.Q.dd[tblDir;`.d];
 if[not dFile~key dFile;:0b];
 cs:@[get;dFile;0#`];
 if[(not 11h=type cs) or 0=count cs;:0b];
 / Check any column file for rows without reading large splayed columns into RAM
 any {[tblDir;c]
  cf:.Q.dd[tblDir;c];
  if[not cf~key cf;:0b];
  sz:@[hcount;cf;0j];
  / Any splayed column > 4096B (max empty KDB+ 4.x enum header) definitely has > 0 rows
  if[sz > 4096j;:1b];
  res:@[{0<count get x};cf;{`err}];
  if[1b~res;:1b];
  if[0b~res;:0b];
  / Unloaded enum column <= 4096B (KDB+ 4.x empty enum = 4096B, KDB+ 3.x empty = 16B)
  (sz > 16j) and sz <> 4096j
  }[tblDir;] each cs
 }

.hk.eng.hdbPartReady:{[hdbDir;dt;today]
 if[(null dt) or (null today) or (dt >= today) or 0=count hdbDir;:0b];
 pStr:.self.normPath[hdbDir],"/",string dt;
 pDir:hsym `$pStr;
 ks:key pDir;
 if[(not 11h=type ks) or 0=count ks;:0b];
 any {[pDir;k]
  sub:.Q.dd[pDir;k];
  if[not 11h=type key sub;:0b];
  .hk.eng.splayHasData sub
  }[pDir;] each ks
 }

d).hk.eng.hdbPartReady
 Verify that dt < today and that hdbDir/dt contains at least one non-empty splayed kdb+ table (.d + data)
 q) .hk.eng.hdbPartReady["/data/dev/hdb";2026.12.20;.z.D]

.hk.eng.hasCmd:{[exe]
 b:.hk.eng.toStr exe;
 if[0=count b;:0b];
 cmd:$["w"~.self.os;.bt.print["where %0 >nul 2>nul"] enlist b;.bt.print["command -v %0 >/dev/null 2>&1"] enlist b];
 @[{system x; 1b};cmd;{0b}]
 }

.hk.eng.detectCompressor:{[pref]
 p:.hk.eng.toSym[pref;`auto];
 if[p=`none;:`none];
 if[p in `zstd`gzip`zip;
  if[(p=`zip) and "w"~.self.os;:`zip];
  if[.hk.eng.hasCmd string p;:p];
  :`none
  ];
 / auto: zstd -> gzip -> zip (PowerShell Compress-Archive always available on Windows)
 if[.hk.eng.hasCmd "zstd";:`zstd];
 if[.hk.eng.hasCmd "gzip";:`gzip];
 if["w"~.self.os;:`zip];
 if[.hk.eng.hasCmd "zip";:`zip];
 `none
 }

d).hk.eng.detectCompressor
 Resolve compression backend (`zstd, `gzip, `zip, or `none) from preference (`auto or explicit)
 q) .hk.eng.detectCompressor `auto

.hk.eng.stripColon:{[p]
 s:.self.normPath .hk.eng.toStr p;
 if[(0<count s) and ":"=first s;s:1_s];
 s
 }

.hk.eng.safeOsPath:{[p]
 s:.hk.eng.toStr p;
 if[0=count s;:0b];
 not any s in "\r\n\t\"'`$&|;<>^%!"
 }

d).hk.eng.safeOsPath
 Validate that a filesystem path contains no control characters or shell metacharacters before passing to an OS command
 q) .hk.eng.safeOsPath "C:/data/dev/hdb"

.hk.eng.compressFile:{[srcPath;tool]
 p:.hk.eng.stripColon srcPath;
 hSrc:hsym `$p;
 if[not hSrc~key hSrc;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;"";0j;0j;"source_missing")];
 b0:@[hcount;hSrc;0j];
 if[tool=`none;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;"";b0;b0;"compressor_none")];
 outP:$[tool=`zstd;p,".zst";tool=`gzip;p,".gz";tool=`zip;p,".zip";""];
 if[0=count outP;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;"";b0;0j;"unknown_tool")];
 if[not .hk.eng.safeOsPath[p] and .hk.eng.safeOsPath outP;
  :`ok`outPath`bytesBefore`bytesAfter`error!(0b;outP;b0;0j;"unsafe_path")
  ];
 hOut:hsym `$outP;
 / Execute compression without deleting source until verified
 ok:$[tool=`zstd;
  @[{system x; 1b};$["w"~.self.os;.bt.print["\"zstd -q -f \"%0\" -o \"%1\"\""] (p;outP);.bt.print["zstd -q -f \"%0\" -o \"%1\""] (p;outP)];{0b}];
  tool=`gzip;
  $["w"~.self.os;
   @[{system x; 1b};.bt.print["powershell -NoProfile -Command \"$in=[IO.File]::OpenRead('%0'); $out=[IO.File]::Create('%1'); $gz=[IO.Compression.GZipStream]::new($out,[IO.Compression.CompressionMode]::Compress); $in.CopyTo($gz); $gz.Close(); $out.Close(); $in.Close()\""] (ssr[p;"'";"''"];ssr[outP;"'";"''"]);{0b}];
   @[{system x; 1b};.bt.print["gzip -c \"%0\" > \"%1\""] (p;outP);{0b}]];
  tool=`zip;
  $["w"~.self.os;
   @[{system x; 1b};.bt.print["powershell -NoProfile -Command \"Compress-Archive -LiteralPath '%0' -DestinationPath '%1' -Force\""] (ssr[p;"'";"''"];ssr[outP;"'";"''"]);{0b}];
   @[{system x; 1b};.bt.print["zip -q -j \"%1\" \"%0\""] (p;outP);{0b}]];
  0b];
 if[not ok;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;outP;b0;0j;"compress_cmd_failed")];
 if[not hOut~key hOut;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;outP;b0;0j;"archive_missing")];
 b1:@[hcount;hOut;0j];
 if[(b0>0) and b1<=0;:`ok`outPath`bytesBefore`bytesAfter`error!(0b;outP;b0;b1;"archive_empty")];
 @[hdel;hSrc;{()}];
 `ok`outPath`bytesBefore`bytesAfter`error!(1b;outP;b0;b1;"")
 }

d).hk.eng.compressFile
 Losslessly compress srcPath using tool (`zstd/`gzip/`zip), verify non-empty output archive, and remove source file
 q) .hk.eng.compressFile["/tmp/log_2026.12.20.log";`zip]

.hk.eng.listFiles:{[dirPath]
 if[0=count dirPath;:0#`];
 d:hsym `$.self.normPath dirPath;
 ks:key d;
 if[(not 11h=type ks) or 0=count ks;:0#`];
 ks where {[d;k] p:.Q.dd[d;k]; p~key p}[d;] each ks
 }

.hk.eng.listSubdirs:{[dirPath]
 if[0=count dirPath;:0#`];
 d:hsym `$.self.normPath dirPath;
 ks:key d;
 if[(not 11h=type ks) or 0=count ks;:0#`];
 ks where {[d;k] p:.Q.dd[d;k]; 11h=type key p}[d;] each ks
 }

.hk.eng.planLogDir:{[ev;cat;dirPath;hdbDir;today;cfg]
 fs:.hk.eng.listFiles dirPath;
 if[0=count fs;:.hk.eng.emptyPlan[]];
 rawD:0j|.hk.eng.toLong[cfg`rawDays;2j];
 arcD:rawD|.hk.eng.toLong[cfg`archiveDays;14j];
 reqHdb:.hk.eng.toBool[cfg`requireHdbParity;1b];
 tool:.hk.eng.toSym[cfg`compressor;`none];
 fns:string fs;
 dts:.hk.eng.extractDate each fns;
 idx:where (not null dts) and dts < today;
 if[0=count idx;:.hk.eng.emptyPlan[]];
 uDts:distinct dts idx;
 hdbMap:$[reqHdb;uDts!.hk.eng.hdbPartReady[hdbDir;;today] each uDts;uDts!count[uDts]#1b];
 ctx:`ev`cat`dirPath`today`rawD`arcD`reqHdb`tool`hdbMap!(ev;cat;dirPath;today;rawD;arcD;reqHdb;tool;hdbMap);
 rows:raze {[ctx;fn;dt]
  fp:.self.normPath[ctx`dirPath],"/",fn;
  age:"j"$(ctx`today) - dt;
  sz:@[hcount;hsym `$fp;0j];
  if[(ctx`reqHdb) and not ctx[`hdbMap] dt;
   :enlist `env`category`path`dt`ageDays`bytes`action`reason!(ctx`ev;ctx`cat;fp;dt;age;sz;`skip_no_hdb;"hdb partition missing or empty")
   ];
  comp:.hk.eng.isCompressed fn;
  rawD:ctx`rawD; arcD:ctx`arcD; tool:ctx`tool;
  act:$[comp;
   $[age > arcD;`prune;`keep];
   tool=`none;
   $[age > rawD;`prune;`keep];
   $[age > arcD;`prune;age > rawD;`compress;`keep]];
  rsn:$[act=`prune;.bt.print["age=%0d > %1d"] (age;$[comp or not tool=`none;arcD;rawD]);
        act=`compress;.bt.print["age=%0d > rawDays=%1d (tool=%2)"] (age;rawD;tool);
        .bt.print["within retention (age=%0d)"] enlist age];
  enlist `env`category`path`dt`ageDays`bytes`action`reason!(ctx`ev;ctx`cat;fp;dt;age;sz;act;rsn)
  }[ctx]'[fns idx;dts idx];
 if[0=count rows;:.hk.eng.emptyPlan[]];
 rows
 }

.hk.eng.planStagingDir:{[ev;dirPath;hdbDir;today;cfg]
 ds:.hk.eng.listSubdirs dirPath;
 if[0=count ds;:.hk.eng.emptyPlan[]];
 stD:0j|.hk.eng.toLong[cfg`stagingDays;2j];
 reqHdb:.hk.eng.toBool[cfg`requireHdbParity;1b];
 rows:raze {[ev;dirPath;hdbDir;today;stD;reqHdb;d]
  dn:string d;
  dp:.self.normPath[dirPath],"/",dn;
  dt:.hk.eng.extractDate dn;
  if[(null dt) or dt >= today;:()];
  age:"j"$today - dt;
  if[reqHdb and not .hk.eng.hdbPartReady[hdbDir;dt;today];
   du:.hk.eng.dirUsage dp;
   :enlist `env`category`path`dt`ageDays`bytes`action`reason!(ev;`staging;dp;dt;age;du`bytes;`skip_no_hdb;"hdb partition missing or empty")
   ];
  act:$[age > stD;`prune_dir;`keep];
  sz:$[act=`prune_dir;(.hk.eng.dirUsage dp)`bytes;0j];
  rsn:$[act=`prune_dir;.bt.print["staging age=%0d > stagingDays=%1d"] (age;stD);.bt.print["within stagingDays (age=%0d)"] enlist age];
  enlist `env`category`path`dt`ageDays`bytes`action`reason!(ev;`staging;dp;dt;age;sz;act;rsn)
  }[ev;dirPath;hdbDir;today;stD;reqHdb;] each ds;
 if[0=count rows;:.hk.eng.emptyPlan[]];
 rows
 }

.hk.eng.planEnv:{[envSpec;today;cfg]
 ev:envSpec`env;
 hdbD:.hk.eng.toStr envSpec`hdbDir;
 p1:.hk.eng.planLogDir[ev;`tick;.hk.eng.toStr envSpec`tickDir;hdbD;today;cfg];
 p2:.hk.eng.planLogDir[ev;`replay;.hk.eng.toStr envSpec`replayDir;hdbD;today;cfg];
 p3:.hk.eng.planStagingDir[ev;.hk.eng.toStr envSpec`stagingDir;hdbD;today;cfg];
 p1,p2,p3
 }

d).hk.eng.planEnv
 Build a retention action plan for a single plant environment (tick logs, replay logs, and staging date dirs) gated by HDB partition verification
 q) .hk.eng.planEnv[envSpec;.z.D;cfg]

.hk.eng.planCustomDir:{[rule;today;defCfg]
 if[not 99h=type rule;:.hk.eng.emptyPlan[]];
 getR:{[d;k;def] $[k in key d;d k;def]};
 nm:.hk.eng.toSym[getR[rule;`name;`custom];`custom];
 dp:.hk.eng.toStr getR[rule;`path;""];
 if[0=count dp;:.hk.eng.emptyPlan[]];
 pat:.hk.eng.toStr getR[rule;`pattern;"*"];
 if[0=count pat;pat:"*"];
 defTool:.hk.eng.toSym[defCfg`compressor;`none];
 rawComp:.hk.eng.toSym[getR[rule;`compress;defTool];defTool];
 cTool:$[rawComp in `auto,defTool;defTool;.hk.eng.detectCompressor rawComp];
 cfg:`rawDays`archiveDays`requireHdbParity`compressor!(
  .hk.eng.toLong[getR[rule;`rawDays;defCfg`rawDays];2j];
  .hk.eng.toLong[getR[rule;`archiveDays;defCfg`archiveDays];14j];
  .hk.eng.toBool[getR[rule;`requireHdbParity;0b];0b];
  cTool);
 hdbD:.hk.eng.toStr getR[rule;`hdbDir;""];
 p:.hk.eng.planLogDir[`custom;nm;dp;hdbD;today;cfg];
 if[0=count p;:p];
 select from p where ({[pat;fp] (last "/" vs fp) like pat}[pat;] each path)
 }

d).hk.eng.planCustomDir
 Build a retention action plan for a custom directory rule (name, path, pattern, rawDays, archiveDays, compress)
 q) .hk.eng.planCustomDir[rule;.z.D;cfg]

.hk.eng.executePlan:{[plan;tool;dryRun]
 if[(not 98h=type plan) or 0=count plan;:.hk.eng.emptyEvents[]];
 todo:select from plan where action in `compress`prune`prune_dir`skip_no_hdb;
 if[0=count todo;:.hk.eng.emptyEvents[]];
 rows:raze {[tool;dryRun;r]
  now:.z.P;
  act:r`action;
  if[act=`skip_no_hdb;
   :enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;r`env;r`category;`skip_no_hdb;r`path;r`dt;r`bytes;r`bytes;1b;r`reason)
   ];
  if[dryRun;
   :enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;r`env;r`category;`$string[act],"_dry";r`path;r`dt;r`bytes;r`bytes;1b;"dryRun: ",r`reason)
   ];
  if[act=`compress;
   res:.hk.eng.compressFile[r`path;tool];
   :enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;r`env;r`category;`compress;r`path;r`dt;res`bytesBefore;res`bytesAfter;res`ok;$[res`ok;.bt.print["compressed -> %0"] enlist res`outPath;res`error])
   ];
  if[act=`prune;
   res:@[{hdel hsym `$x; `ok`err!(1b;"")};r`path;{[e] `ok`err!(0b;.hk.eng.toStr e)}];
   bAfter:$[res`ok;0j;@[hcount;hsym `$r`path;r`bytes]];
   :enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;r`env;r`category;`prune;r`path;r`dt;r`bytes;bAfter;res`ok;$[res`ok;"deleted file";.bt.print["hdel failed: %0"] enlist res`err])
   ];
  if[act=`prune_dir;
   res:@[{.os.hdel x; `ok`err!(1b;"")};r`path;{[e] `ok`err!(0b;.hk.eng.toStr e)}];
   bAfter:$[res`ok;0j;(.hk.eng.dirUsage r`path)`bytes];
   :enlist `time`env`category`action`path`dt`bytesBefore`bytesAfter`ok`detail!(now;r`env;r`category;`prune_dir;r`path;r`dt;r`bytes;bAfter;res`ok;$[res`ok;"deleted dir";.bt.print["os.hdel failed: %0"] enlist res`err])
   ];
  ()
  }[tool;dryRun;] each todo;
 if[0=count rows;:.hk.eng.emptyEvents[]];
 rows
 }

d).hk.eng.executePlan
 Execute a housekeeping plan table (compress/prune/prune_dir/skip_no_hdb), supporting dryRun mode and returning structured event records
 q) .hk.eng.executePlan[plan;`zip;1b]

.hk.eng.physBytes:{[h]
 info:@[-21!;h;{()}];
 if[99h=type info;if[`compressedLength in key info;:"j"$info`compressedLength]];
 "j"$@[hcount;h;0j]
 }

d).hk.eng.physBytes
 Return actual physical bytes on disk for file handle h (compressedLength via -21! if kdb+-compressed, else hcount)
 q) .hk.eng.physBytes `:data/hdb/2026.12.24/trade/time

.hk.eng.dirUsageQ:{[dirPath;excludePrefix]
 if[0=count dirPath;:`files`bytes!(0j;0j)];
 p:.hk.eng.stripColon dirPath;
 h:hsym `$p;
 if[()~key h;:`files`bytes!(0j;0j)];
 if[h~key h;:`files`bytes!(1j;.hk.eng.physBytes h)];
 ex:.hk.eng.stripColon excludePrefix;
 while[(1<count ex) and "/"=last ex;ex:-1_ex];
 ign:$[0<count ex;enlist[ex],enlist ex,"/*";1#`];
 tr:@[.os.treeIgnore[ign;];h;{()}];
 if[(not 98h=type tr) or 0=count tr;:`files`bytes!(0j;0j)];
 fs:exec fullPath from tr where {x~key x}@'fullPath;
 if[0=count fs;:`files`bytes!(0j;0j)];
 sz:sum .hk.eng.physBytes each fs;
 `files`bytes!(count fs;"j"$sz)
 }

.hk.eng.parseCountBytes:{[lines]
 if[0=count lines;:()!()];
 nonEmpty:lines where 0<count each trim each lines;
 if[0=count nonEmpty;:()!()];
 ln:trim last nonEmpty;
 parts:"," vs ln;
 if[2<>count parts;:()!()];
 n:"J"$trim parts 0;
 b:"J"$trim parts 1;
 if[(null n) or (null b) or (n<0j) or b<0j;:()!()];
 `files`bytes!(n;b)
 }

.hk.eng.dirUsageOs:{[p;ex]
 if[not .hk.eng.safeOsPath p;:()!()];
 if[(0<count ex) and not .hk.eng.safeOsPath ex;:()!()];
 if["w"~.self.os;
  wp:ssr[p;"/";"\\"];
  wex:ssr[ex;"/";"\\"];
  while[(3<count wex) and "\\"=last wex;wex:-1_wex];
  ps:.bt.print["powershell -NoProfile -NonInteractive -Command \"$n=0L;$b=0L;$p='%p%';$ex='%ex%';if($ex){$ex=[IO.Path]::GetFullPath($ex).TrimEnd('\\','/')};$s=[Collections.Generic.Stack[IO.DirectoryInfo]]::new();$s.Push([IO.DirectoryInfo]::new($p));while($s.Count -gt 0){$c=$s.Pop();if($ex -and $c.FullName.TrimEnd('\\','/').Equals($ex,[StringComparison]::OrdinalIgnoreCase)){continue};try{foreach($f in $c.EnumerateFiles()){$n++;$b+=$f.Length};foreach($d in $c.EnumerateDirectories()){$s.Push($d)}}catch{}};Write-Output ($n.ToString()+','+$b.ToString())\""] `p`ex!(wp;wex);
  out:@[system;ps;{()}];
  :.hk.eng.parseCountBytes out
  ];
 if["l"~.self.os;
  uex:ex;
  while[(1<count uex) and "/"=last uex;uex:-1_uex];
  cmd:$[0<count uex;
   .bt.print["find '%dir%' -maxdepth 0 -printf '' >/dev/null 2>&1 && find '%dir%' \\( -path '%ex%' -o -path '%ex%/*' \\) -prune -o -type f -printf '%s\\n' 2>/dev/null | awk '{n++;s+=$1}END{printf \"%d,%.0f\\n\",n+0,s+0}'"] `dir`ex!(p;uex);
   .bt.print["find '%dir%' -maxdepth 0 -printf '' >/dev/null 2>&1 && find '%dir%' -type f -printf '%s\\n' 2>/dev/null | awk '{n++;s+=$1}END{printf \"%d,%.0f\\n\",n+0,s+0}'"] enlist[`dir]!enlist p];
  out:@[system;cmd;{()}];
  :.hk.eng.parseCountBytes out
  ];
 if["m"~.self.os;
  uex:ex;
  while[(1<count uex) and "/"=last uex;uex:-1_uex];
  cmd:$[0<count uex;
   .bt.print["[ -d '%dir%' ] && find '%dir%' \\( -path '%ex%' -o -path '%ex%/*' \\) -prune -o -type f -exec stat -f '%z' {} + 2>/dev/null | awk '{n++;s+=$1}END{printf \"%d,%.0f\\n\",n+0,s+0}'"] `dir`ex!(p;uex);
   .bt.print["[ -d '%dir%' ] && find '%dir%' -type f -exec stat -f '%z' {} + 2>/dev/null | awk '{n++;s+=$1}END{printf \"%d,%.0f\\n\",n+0,s+0}'"] enlist[`dir]!enlist p];
  out:@[system;cmd;{()}];
  :.hk.eng.parseCountBytes out
  ];
 ()!()
 }

.hk.eng.dirUsageEx:{[dirPath;excludePrefix]
 if[0=count dirPath;:`files`bytes!(0j;0j)];
 p:.hk.eng.stripColon dirPath;
 h:hsym `$p;
 ks:key h;
 if[()~ks;:`files`bytes!(0j;0j)];
 if[h~ks;:`files`bytes!(1j;.hk.eng.physBytes h)];
 if[(11h=type ks) and 0=count ks;:`files`bytes!(0j;0j)];
 ex:.hk.eng.stripColon excludePrefix;
 / Fast pure-Q path for small flat directories (<= 200 files, no subdirs -> avoids shell startup overhead)
 if[(11h=type ks) and (count ks)<=200j;
  ch:.Q.dd[h;] each ks;
  hasSub:any 11h=type each key each ch;
  if[not hasSub;
   sz:sum .hk.eng.physBytes each ch;
   :`files`bytes!(count ch;"j"$sz)
   ];
  ];
 res:.hk.eng.dirUsageOs[p;ex];
 if[(99h=type res) and all `files`bytes in key res;:res];
 .hk.eng.dirUsageQ[p;ex]
 }

.hk.eng.dirUsage:{[dirPath] .hk.eng.dirUsageEx[dirPath;""] }

d).hk.eng.dirUsage
 Recursively compute file count and total physical bytes under dirPath
 q) .hk.eng.dirUsage "/tmp"

.hk.eng.volFreeInfo:{[path]
 p:.hk.eng.stripColon path;
 if[0=count p;:`freeMB`totalMB`freePct!(0n;0n;0n)];
 if["w"~.self.os;
  drv:$[(2<=count p) and ":"=p 1;1#p;"C"];
  if[not (first drv) in .Q.A,.Q.a;drv:"C"];
  ps:.bt.print["powershell -NoProfile -NonInteractive -Command \"$d=[System.IO.DriveInfo]::new('%0'); Write-Output ($d.AvailableFreeSpace.ToString()+','+$d.TotalSize.ToString())\""] enlist drv;
  out:@[system;ps;{()}];
  if[0=count out;:`freeMB`totalMB`freePct!(0n;0n;0n)];
  parts:"," vs trim first out;
  if[2>count parts;:`freeMB`totalMB`freePct!(0n;0n;0n)];
  fb:"F"$parts 0; tb:"F"$parts 1;
  if[(null fb) or (null tb) or tb<=0;:`freeMB`totalMB`freePct!(0n;0n;0n)];
  :`freeMB`totalMB`freePct!(fb%1048576f;tb%1048576f;100f*fb%tb)
  ];
 if[not .hk.eng.safeOsPath p;:`freeMB`totalMB`freePct!(0n;0n;0n)];
 out:@[system;.bt.print["df -Pm '%0' | tail -n 1"] enlist p;{()}];
 if[0=count out;:`freeMB`totalMB`freePct!(0n;0n;0n)];
 toks:(" " vs trim first out) except enlist "";
 if[4>count toks;:`freeMB`totalMB`freePct!(0n;0n;0n)];
 tb:"F"$toks 1; fb:"F"$toks 3;
 if[(null fb) or (null tb) or tb<=0;:`freeMB`totalMB`freePct!(0n;0n;0n)];
 `freeMB`totalMB`freePct!(fb;tb;100f*fb%tb)
 }

d).hk.eng.volFreeInfo
 Query volume free space (freeMB, totalMB, freePct) for the filesystem containing path across Windows and Linux/macOS
 q) .hk.eng.volFreeInfo "."

.hk.eng.diskBatchWin:{[items]
 / Batch all (env, subdir, path, ex) rows into 1 PowerShell call via UTF-8 TSV manifest (zero path cmdline interpolation)
 if[0=count items;:()!()];
 if[any {[r] any (r[`path],r[`ex]) in "\r\n\t"} each items;:()!()];
 mf:.self.normPath[.self.userTmp],"/hk_du_",string[.z.i],"_",string["j"$.z.P],".tsv";
 if[not .hk.eng.safeOsPath mf;:()!()];
 hMf:hsym `$mf;
 lines:{[r]
  wp:ssr[.hk.eng.stripColon r`path;"/";"\\"];
  wex:ssr[.hk.eng.stripColon r`ex;"/";"\\"];
  while[(3<count wex) and "\\"=last wex;wex:-1_wex];
  "\t" sv (string r`env;string r`subdir;wp;wex)
  } each items;
 wrote:@[{x 0: y; 1b}[hMf;];lines;{0b}];
 if[not wrote;:()!()];
 wmf:ssr[mf;"/";"\\"];
 ps:.bt.print["powershell -NoProfile -NonInteractive -Command \"foreach($ln in [IO.File]::ReadAllLines('%mf%')){$a=$ln.Split([char]9);$n=0L;$b=0L;$p=$a[2];$ex=$a[3];if([IO.File]::Exists($p)){$n=1L;$b=([IO.FileInfo]::new($p)).Length}elseif([IO.Directory]::Exists($p)){if($ex){$ex=[IO.Path]::GetFullPath($ex).TrimEnd('\\','/')};$s=[Collections.Generic.Stack[IO.DirectoryInfo]]::new();$s.Push([IO.DirectoryInfo]::new($p));while($s.Count -gt 0){$c=$s.Pop();if($ex -and $c.FullName.TrimEnd('\\','/').Equals($ex,[StringComparison]::OrdinalIgnoreCase)){continue};try{foreach($f in $c.EnumerateFiles()){$n++;$b+=$f.Length};foreach($d in $c.EnumerateDirectories()){$s.Push($d)}}catch{}}};Write-Output ($a[0]+','+$a[1]+','+$n.ToString()+','+$b.ToString())}\""] enlist[`mf]!enlist wmf;
 out:@[system;ps;{()}];
 @[hdel;hMf;{()}];
 out:out where 0<count each trim each out;
 if[(count out)<>count items;:()!()];
 parsed:{[ln]
  parts:"," vs trim ln;
  if[4<>count parts;:()];
  n:"J"$parts 2; b:"J"$parts 3;
  if[(null n) or (null b) or (n<0j) or b<0j;:()];
  enlist `k`files`bytes!(`$parts[0],":",parts[1];n;b)
  } each out;
 rows:raze parsed;
 if[(count rows)<>count items;:()!()];
 exec k!(files,'bytes) from rows
 }

.hk.eng.diskReport:{[envSpecs;now]
 if[(not 98h=type envSpecs) or 0=count envSpecs;:.hk.eng.emptyDisk[]];
 vDrv:{[d] p:.hk.eng.stripColon d; $["w"~.self.os; (upper $[(2<=count p) and ":"=p 1;1#p;"C"]),":/"; p]};
 vKeys:distinct vDrv each envSpecs`dataDir;
 vMap:vKeys!.hk.eng.volFreeInfo each vKeys;
 items:raze {[r]
  stg:.hk.eng.toStr r`stagingDir;
  (`env`subdir`path`ex!(r`env;`tick;.hk.eng.toStr r`tickDir;"");
   `env`subdir`path`ex!(r`env;`replay;.hk.eng.toStr r`replayDir;stg);
   `env`subdir`path`ex!(r`env;`staging;stg;"");
   `env`subdir`path`ex!(r`env;`hdb;.hk.eng.toStr r`hdbDir;""))
  } each envSpecs;
 batch:$["w"~.self.os;.hk.eng.diskBatchWin items;()!()];
 useBatch:(99h=type batch) and (count batch)=count items;
 ctx:`now`vDrv`vMap`batch`useBatch!(now;vDrv;vMap;batch;useBatch);
 rows:raze {[ctx;r]
  vf:ctx[`vMap] ctx[`vDrv] r`dataDir;
  subs:`tick`replay`staging`hdb!(r`tickDir;r`replayDir;r`stagingDir;r`hdbDir);
  stg:r`stagingDir;
  raze {[ctx;ev;vf;subs;stg;k]
   bk:`$string[ev],":",string k;
   u:$[ctx`useBatch;
    [pair:ctx[`batch] bk; `files`bytes!(pair 0;pair 1)];
    $[k=`replay;.hk.eng.dirUsageEx[subs k;stg];.hk.eng.dirUsage subs k]];
   enlist `time`env`subdir`files`usedMB`freeVolMB`freeVolPct!(ctx`now;ev;k;u`files;u[`bytes]%1048576f;vf`freeMB;vf`freePct)
   }[ctx;r`env;vf;subs;stg;] each key subs
  }[ctx;] each envSpecs;
 if[0=count rows;:.hk.eng.emptyDisk[]];
 rows
 }

d).hk.eng.diskReport
 Compute per-env, per-subdir (tick, replay, staging, hdb) disk usage and volume free-space report
 q) .hk.eng.diskReport[envSpecs;.z.P]
