
d)lib %btick2%/qlib/pm3/pm3.q 
 Library for working with the lib pm3
 q).import.module`pm3 
 q).import.module`btick2.pm3
 q).import.module"%btick2%/qlib/pm3/pm3.q"

.import.require`remote;

if["w"~.self.os;.import.module"%btick2%/qlib/pm3/pm3_win.q"]; 
if["l"~.self.os;.import.module"%btick2%/qlib/pm3/pm3_lin.q"]; 