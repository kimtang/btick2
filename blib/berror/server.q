
d)lib %btick2%/blib/berror/server.q
 Behaviour-error server plugin: polls local .bt.history for new errors and forwards received error batches to upd[`berror].
 q) .import.require `berror.server

.berror.sendTime:`second$1
.berror.seq:-1

.bt.add[`.action.init`.bus.server.init`.library.init;`.berror.init]{
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.berror.checkError~/:{[a] @[{x 0};a;`]} each arg;
 }

.bt.addDelay[`.berror.checkError]{`tipe`time!(`in;.berror.sendTime)}

.bt.add[`.berror.init`.berror.checkError;`.berror.checkError]{[allData]
 oseq:.berror.seq;
 seqs:exec seq from .bt.history where seq > oseq;
 if[0<count seqs;.berror.seq:max seqs];
 berror:select from .bt.history where seq > oseq, not null error;
 .bt.md[`berror] berror
 }

.bt.addIff[`.berror.upd]{[berror] 0 < count berror}
.bt.add[`.berror.checkError;`.berror.upd]{[berror]
 u:$[`proc in key `.self;$[99h=type .self.proc;$[`uid in key .self.proc;.self.proc`uid;`self];`self];`self];
 `topic`payload!enlist[`.berror.receiveError;] select time:.z.P,uid:u,action,mode,stime:time,etime,seq,eseq,result,arg,error from berror
 }

.bt.add[`.berror.upd;`.berror.receiveError]{[payload]
 rows:$[98h=type payload;payload;99h=type payload;enlist payload;raze payload];
 if[`upd in key `.;upd[`berror] rows];
 .bt.md[`rows] rows
 }
