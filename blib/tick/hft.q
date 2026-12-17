
d)lib %btick2%/blib/tick/hft.q
 Low-latency tickerplant publish behaviour (.tick.upd): logs message to .tick.l and broadcasts to subscribers via -25!.
 q) .import.require `tick.hft

.bt.add[`;`.tick.upd]{[allData;tname;data]
 u:$[tname in key .tick.u;.tick.u tname;(::)];
 if[type[u] in 100 104h;data:u data];
 d:(`upd;tname;data);
 if[(`l in key `.tick) and not null .tick.l;.tick.l enlist d];
 .tick.i:.tick.i + 1;
 hdls:distinct exec hdl from .tick.con where tname = allData`tname, not null hdl;
 if[0<count hdls;
  @[-25!;enlist[hdls;] d;{[hdls;d;e] {[h;msg] @[neg h;msg;{()}]}[;d] each hdls}[hdls;d]];
  ];
 .tick.j:.tick.j + 1;
 }
