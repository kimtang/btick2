
d)lib %btick2%/qlib/pm3/pm3_win.q
 Windows backend for pm3 process spawning, listing, and termination.
 q).import.module`pm3.pm3_win
 q).import.module"%btick2%/qlib/pm3/pm3_win.q"

.pm3.summary:{[pid0]
 procs:@[system;"powershell -NoProfile -Command \"Get-CimInstance Win32_Process | Select-Object ProcessId, Name, CommandLine | ConvertTo-Csv -NoTypeInformation\"";{()}];
 if[2>count procs;:flip`pid`name`cmd!"js*"$\:()];
 procs:`pid`name`cmd xcol ("js*";", ") 0: procs;
 if[pid0~`all;:procs];
 procs:select from procs where name like "q.exe";
 if[pid0~(::);:procs];
 if[pid0~`;pid0:.pm3.id];
 :select from procs where cmd like .bt.print["*%0*"] enlist string pid0
 }

d).pm3.summary
 List running q.exe processes (filtered by pm3 id, all q.exe for ::, or all OS procs for `all)
 q) .pm3.summary[]
 q) .pm3.summary`

.pm3.start0:{[pid;id;file;sysArg;args2]
 if[any sysArg~/:(`;::);sysArg:()!()];
 if[any args2~/:(`;::);args2:()!()];
 args2:(((key args2) except `)#args2),`pid`id!(pid;id);
 ssysArg:.pm3.fmtArgs sysArg;
 sargs2:.pm3.fmtArgs args2;
 fStr:$[10h=type file;file;string file];
 argParts:(fStr;sargs2;ssysArg);
 argLine:" " sv argParts where 0<count@'argParts;
 cmd:.bt.print["powershell -NoProfile -Command \"Start-Process -FilePath 'q.exe' -ArgumentList '%args%' -WindowStyle Hidden\""] .bt.md[`args] argLine;
 @[system;cmd;{()}]
 }

d).pm3.start0
 Spawn a hidden background q.exe process with explicit pm3 pid, worker id, script file, and CLI args
 q) .pm3.start0[.pm3.id;`w1;"script.q";`;enlist[`mainPort]!enlist 9000]

.pm3.start:{[id;file;args1;args2] .pm3.start0[.pm3.id;id;file;args1;args2]}

d).pm3.start
 Spawn a hidden background q.exe process tagged with current .pm3.id
 q) .pm3.start[`w1;"script.q";`;enlist[`mainPort]!enlist 9000]

.pm3.kill1:{[pids]
 pids:(),pids;
 if[0=count pids;:()];
 pStr:"," sv string pids;
 @[system;.bt.print["powershell -NoProfile -Command \"Stop-Process -Id %0 -Force -ErrorAction SilentlyContinue\""] enlist pStr;{()}]
 }

.pm3.kill2:{[tbl]
 if[0=count tbl;:()];
 .pm3.kill1 exec pid from tbl
 }

.pm3.kill0:{[pm3id;ids]
 tbl:.pm3.summary pm3id;
 if[0=count tbl;:()];
 if[-11h=type ids;ids:enlist ids];
 ids0:{.bt.print["*%0*"] enlist string x}@'ids;
 .pm3.kill2 select from tbl where any cmd like/: ids0
 }

.pm3.kill4:{[id] .pm3.kill0[.pm3.id;id]}

.pm3.kill:{[arg]
 if[any arg~/:(`;::;());:()];
 if[-7h=type arg;:.pm3.kill1 arg];
 if[7h=type arg;:.pm3.kill1 arg];
 if[`all~arg;:.pm3.kill2 .pm3.summary .pm3.id];
 if[11h=abs type arg;:.pm3.kill0[.pm3.id] arg];
 :()
 }

d).pm3.kill
 Terminate child q processes by OS pid, worker id(s), or `all for current .pm3.id
 q) .pm3.kill`all
