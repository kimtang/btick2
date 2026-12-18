
d)lib %btick2%/qlib/hopen/hopen.q
 Managed kdb+ IPC connection registry, automatic reconnect loop, and .z.po/.z.pc/.z.pw behaviour hooks.
 q) .import.require `hopen

.hopen.summary:{ .poc.con }

d).hopen.summary
 Return the incoming/closed IPC connection log table (.poc.con)
 q) .hopen.summary[]

.hopen.host:{[ip] $[ip=.z.a;.z.h;@[.Q.host;ip;{`$string x}]] }

.bt.add[`;`.hopen.init]{[allData]
 / prevent duplicate reconnect loops on repeated init
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.hopen.loop~/:{[a] @[{x 0};a;`]} each arg;
 }

if[()~key `.poc.con;.poc.con:enlist`time`ftime`ipa`userId`hdl!(.z.P;.z.P;.z.h;.z.u;0ni)];
if[()~key `.pw.con;.pw.con:enlist`time`user`passwd`result!(.z.P;`;enlist"";0b)];

.z.pc:{ .bt.action[`.hopen.pc] enlist[`zw]!enlist x }
.z.po:{ .bt.action[`.hopen.po] `zw`zu`za!(.z.w;.z.u;.hopen.host .z.a) }
.z.pw:{[user;passwd] r:.bt.action[`.hopen.pw] `user`passwd!(user;passwd); r`result }

.bt.add[`;`.hopen.po]{[zw;zu;za] `.poc.con insert `time`ftime`ipa`userId`hdl!(.z.P;0np;za;zu;zw);}
.bt.add[`;`.hopen.pc]{[zw] update ftime:.z.P from `.poc.con where hdl=zw,null ftime; }
.bt.add[`;`.hopen.pw]{[allData] `.pw.con insert cols[.pw.con]#o:allData,`time`result!.z.P,1b; o}

.bt.addIff[`.hopen.po.internal]{[zu] (not null zu) and zu in exec uid from .hopen.con }
.bt.add[`.hopen.po;`.hopen.po.internal]{[zu;za;zw]
 update hdl:zw from `.hopen.con where uid = zu;
 .bt.md[`result] select from .hopen.con where uid = zu
 }

.hopen.con:1!enlist`uid`host`port`user`passwd`hdl!(`self;.z.h;"j"$system"p";`;enlist"";0i)

.bt.add[`;`.hopen.add]{[allData]
 if[not all `uid`host`port in key allData;.bt.stdOut0[`error;`hopen] "uid, host and port are required";'`.hopen.param];
 if[null allData`uid;.bt.stdOut0[`error;`hopen] "uid is null";'`.hopen.param];
 row:cols[.hopen.con]#(`user`passwd`hdl!(`;"";0ni)),allData;
 if[not 10h=type row`passwd;row[`passwd]:$[null row`passwd;"";string row`passwd]];
 `.hopen.con upsert row;
 }

.hopen.add:{[arg]
 if[98h=type arg;:.hopen.add each arg];
 .bt.action[`.hopen.add] (`user`passwd!(`;"")),arg
 }

d).hopen.add
 Register one or more outgoing IPC connections in .hopen.con (defaulting user/passwd to empty)
 q) .hopen.add `uid`host`port!(`myuid;`localhost;8890)
 q) .hopen.add `uid`host`port`user`passwd!(`myuid;`localhost;8890;`user1;"secret")

.hopen.connect:{[x]
 u:$[null x`user;"";string x`user];
 pw:$[10h=type x`passwd;x`passwd;""];
 hp:`$.bt.print[":%host%:%port%:%user%:%passwd%"] `host`port`user`passwd!(x`host;x`port;u;pw);
 timeout:$[(.z.h=x`host) or `localhost=x`host;1000;2300];
 h:@[hopen;(hp;timeout);0ni];
 @[x;`hdl;:;h]
 }

d).hopen.connect
 Open a single IPC handle for a connection record, returning the record with hdl populated (or 0ni on failure)
 q) .hopen.connect `uid`host`port`user`passwd`hdl!(`p1;`localhost;5000;`;"";0ni)

if[()~key `.hopen.loopDelay;.hopen.loopDelay:{first 00:00:07+1?7}];
.bt.addDelay[`.hopen.loop]{`tipe`time!(`in;$[100h=type .hopen.loopDelay;.hopen.loopDelay[];.hopen.loopDelay])}

.bt.add[`.hopen.init`.hopen.loop;`.hopen.loop]{
 a:0!select from .hopen.con where null hdl, not null uid;
 if[0=count a;:.bt.md[`result] a];
 result:{@[.hopen.connect;x;x]}@'a;
 .hopen.con:.hopen.con lj 1!result;
 .bt.md[`result] select from result where not null hdl
 }

.bt.addIff[`.hopen.success]{[result] 0<count result }
.bt.add[`.hopen.loop`.hopen.po.internal;`.hopen.success]{}

d).hopen.success
 Triggered whenever one or more connections in .hopen.con succeed; attach downstream behaviours via .bt.add[`.hopen.success;...]
 q) .bt.add[`.hopen.success;`.my.fnc]{[result] result }

.bt.add[`;`.hopen.remove.uid]{[uid]
 uid0:uid;
 remove:0!select from .hopen.con where uid=uid0;
 delete from `.hopen.con where uid=uid0;
 {@[hclose;x;{()}]}@'exec hdl from remove where (not null hdl), hdl>0i;
 .bt.md[`remove] remove
 }

d).hopen.remove.uid
 Remove a connection by uid from .hopen.con and close its handle if open
 q) .bt.action[`.hopen.remove.uid] .bt.md[`uid] `myuid

.bt.add[`.hopen.pc;`.hopen.remove.hdl]{[zw]
 if[zw=0i;:()];
 update hdl:0ni from `.hopen.con where hdl = zw;
 }

d).hopen.pc
 Triggered on .z.pc when an IPC handle closes; resets hdl to 0ni in .hopen.con for automatic reconnect
 q) .bt.add[`.hopen.pc;`.my.fnc]{[zw] zw }

.bt.addIff[`.hopen.handshake]{[result] 0<count select from result where uid in (exec uid from .hopen.con)}
.bt.add[`;`.hopen.handshake]{[result]
 `.hopen.con upsert select uid,hdl from result where uid in (exec uid from .hopen.con);
 }

d).hopen.handshake
 Update .hopen.con handles from a handshake result table
 q) .bt.action[`.hopen.handshake] .bt.md[`result] ([]uid:enlist `p1; hdl:enlist 5i)
