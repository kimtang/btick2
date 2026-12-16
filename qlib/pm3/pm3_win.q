
d)lib %btick2%/qlib/pm3/pm3_win.q 
 Library for working with the lib pm3
 q).import.module`pm3_win 
 q).import.module`btick2.pm3_win
 q).import.module"%btick2%/qlib/pm3/pm3_win.q"

.pm3.summary:{[pid0]
 procs:"b" "powershell -Command \"Get-CimInstance Win32_Process | Select-Object ProcessId, Name, CommandLine | ConvertTo-Csv -NoTypeInformation\"";
 procs:`pid`name`cmd xcol ("js*";", ") 0: procs;
 if[pid0~`all;:procs];
 procs:select from procs where name like "q.exe";
 if[pid0~(::);:procs];
 if[pid0~`;pid0:.pm3.id];
 :select from procs where cmd like .bt.print["*%0*"] enlist pid0 
 } 

d).pm3.summary 
 Give a summary of this function
 q) .pm3.summary[] 
 q) .pm3.summary` 


.pm3.init:{
 .util.radnomSeed[];
 .pm3.id:.util.sguid0[];
 }

.pm3.start0:{[pid;id;file;sysArg;args2]
 if[any sysArg~/:(`;::);sysArg:()!()];
 if[any args2~/:(`;::);args2:()!()];
 sysArg:((key sysArg) except `)#sysArg;
 args2:((key args2) except `)#args2;
 args2:args2,`pid`id!(pid;id);
 ssysArg:{x," ",y} over .bt.print["-%k% %v%"]@' ([]k:key sysArg;v:value sysArg);
 sargs2:{x," ",y} over .bt.print["-%k% %v%"]@' ([]k:key args2;v:value args2);
 allArgs:`ssysArg`sargs2`file!(ssysArg;sargs2;file);
 "b" .bt.print["powershell -Command \"Start-Process -FilePath 'q.exe' -ArgumentList '%file% %sargs2% %ssysArg%' -WindowStyle Hidden\""] allArgs
 }


.pm3.start:{[id;file;args1;args2] .pm3.start0[.pm3.id;id;file;args1;args2]}

.pm3.kill0:{[pm3id;ids]
 tbl:.pm3.summary pm3id;
 if[-11h=type ids;ids:enlist ids];
 ids0:.bt.print["*%0*"]@'ids;
 .pm3.kill2 select from tbl where any cmd like/: ids0
 }

.pm3.kill1:{[pids]
 "b" .bt.print["powershell -Command \"Stop-Process -Id %0 -Force\""] pids
 }

.pm3.kill2:{[tbl]
 pids:enlist {x,",",y} over .bt.print["%pid%"]@'tbl;
 .pm3.kill1 pids
 }

.pm3.kill4:{[id] .pm3.kill0[.pm3.id;id]} 


.pm3.kill:{[arg]
 if[-7h=type arg;:.pm3.kill1 arg];
 if[7h=type arg;:.pm3.kill1 enlist {x,",",y} over .bt.print["%0"]@'arg];
 if[`all~arg;:.pm3.kill2 .pm3.summary .pm3.id ];
 if[11h=abs type arg;:.pm3.kill0[.pm3.id] arg];
 :()
 }


.pm3.init[]