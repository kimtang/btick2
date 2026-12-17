
d)lib %btick2%/qlib/tp/tp.q
 Lightweight, zero-config pub/sub tickerplant for on-the-fly feature testing, with symbol filtering, disconnect cleanup, and local spawn/stop helpers via pm3.
 q) .import.require `tp

.import.require`hopen`pm3;

.tp.con:enlist`time`ftime`hdl`topic`ssel!(.z.P;.z.P;0ni;`;enlist `)

.tp.summary:{[]
 select from .tp.con where null ftime, not null hdl
 }

d).tp.summary
 Return all currently active subscriptions in .tp.con
 q) .tp.summary[]

.tp.clear:{[]
 .tp.con:1#.tp.con;
 }

d).tp.clear
 Reset .tp.con to empty (keeping table schema intact)
 q) .tp.clear[]

.bt.add[`.hopen.pc;`.tp.pc]{[zw]
 update ftime:.z.P from `.tp.con where hdl=zw, null ftime;
 }

.tp.sub:{[h;topic0;ssel0]
 update ftime:.z.P from `.tp.con where hdl=h, topic=topic0, null ftime;
 s:$[any ssel0~/:(`;::;());enlist `;(),ssel0];
 `.tp.con insert `time`ftime`hdl`topic`ssel!(.z.P;0np;h;topic0;s);
 `topic`ssel!(topic0;s)
 }

d).tp.sub
 Register a subscription for handle h on topic0 with optional symbol filter ssel0 (` for all symbols)
 q) .tp.sub[.z.w;`trade;`AAPL`MSFT]

.u.sub:{[x;y] .tp.sub[.z.w;x;y] }

.tp.unsub:{[h;topic0]
 if[any topic0~/:(`;::);
  update ftime:.z.P from `.tp.con where hdl=h, null ftime;
  :()
  ];
 update ftime:.z.P from `.tp.con where hdl=h, topic=topic0, null ftime;
 }

d).tp.unsub
 Unsubscribe handle h from topic0 (or all topics when topic0 is `)
 q) .tp.unsub[.z.w;`trade]

.u.unsub:{[x] .tp.unsub[.z.w;x] }

.tp.isWild:{[s]
 (any s~/:(`;::;())) or (enlist `)~s
 }

.tp.filter:{[data;ssel]
 if[.tp.isWild ssel;:data];
 if[not 98h=type data;:data];
 if[not `sym in cols data;:data];
 select from data where sym in ssel
 }

d).tp.filter
 Filter a table by symbol list ssel (pass-through for wildcard ` or non-table / sym-less data)
 q) .tp.filter[([]sym:`a`b;px:1 2);enlist `a]

.t.topic:`qexcel

.tp.pub:{[topic0;data]
 subs:select from .tp.con where ((topic=topic0) or null topic), null ftime, not null hdl;
 if[0=count subs;:0j];
 wild:all .tp.isWild each subs`ssel;
 if[wild;
  hdls:distinct subs`hdl;
  if[0=count hdls;:0j];
  @[-25!;enlist[hdls;] (`upd;topic0;data);{[e]
   {[h;msg] @[neg h;msg;{()}]}[;(`upd;topic0;data)] each hdls
   }];
  :count hdls
  ];
 sent:0j;
 {[topic0;data;row]
  d:.tp.filter[data;row`ssel];
  if[(98h=type d) and 0=count d;:0j];
  @[neg row`hdl;(`upd;topic0;d);{()}];
  1j
  }[topic0;data]@'subs;
 count distinct subs`hdl
 }

d).tp.pub
 Publish data for topic0 to all active matching subscribers (enforcing per-subscriber symbol filters)
 q) .tp.pub[`trade;([]sym:`AAPL`MSFT;px:150 400f)]

.t.e:{[x] .tp.pub[.t.topic;] .t.r:0 x; .t.r}

.tp.spawn:{[port]
 if[any port~/:(`;::);port:5010];
 port:"j"$port;
 id:`$.bt.print["tp_%0_%1"] (port;.z.i);
 srv:.bt.print["%btick2%/qlib/tp/tp_server.q"] .import.repository.con;
 .pm3.start[id;srv;enlist[`p]!enlist port;()!()];
 hp:`$.bt.print[":localhost:%0"] enlist string port;
 tries:0; h:0ni;
 while[(null h) and tries<20;
  h:@[hopen;(hp;500);0ni];
  if[null h;.util.sleep 0];
  tries+:1;
  ];
 `id`port`hdl!(id;port;h)
 }

d).tp.spawn
 Spawn a standalone lightweight local TP process on the given port (via pm3) and return `id`port`hdl
 q) s:.tp.spawn 5010

.tp.stop:{[info]
 if[99h=type info;
  if[not null info`hdl;@[neg info`hdl;"exit 0";{()}];@[hclose;info`hdl;{()}]];
  if[`id in key info;@[.pm3.kill;info`id;{()}]];
  :()
  ];
 if[-11h=type info;@[.pm3.kill;info;{()}]];
 }

d).tp.stop
 Stop a locally spawned TP process returned by .tp.spawn
 q) .tp.stop s
