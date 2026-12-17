
d)lib %btick2%/blib/tick/legacy.q
 Legacy .u.sub compatibility plugin allowing external kdb+ clients to subscribe to a tick.stream process with optional symbol filtering.
 q) .import.require `tick.legacy

.u.sub:{[x;y] .bt.action[`.u.sub] `tname`sym!(x;y)}

.bt.add[`.u.sub;`.tick.u.sub]{[tname;sym]
 fnc0:{[data] data};
 fnc1:{[sym0;data] select from data where sym in sym0};
 sel:$[(`sym in .tick.c tname) and not any sym~/:(`;`all;::); fnc1[(),sym]; fnc0];
 `.tick.con insert `env`proc`tname`sel`hdl!(`outer;`outer;tname;sel;.z.w);
 `L`i`j#.tick
 }
