
d)lib %btick2%/blib/berror/client.q
 Behaviour-error client plugin: polls local .bt.history for new errors and publishes them onto the message bus.
 q) .import.require `berror.client

.berror.sendTime:`second$2
.berror.seq:-1

.bt.add[`.bus.client.init`.bus.server.init;`.berror.init]{
 delete from `.bt.tme where null runAt, fnc=`.bt.action, `.berror.bcheckError~/:{[a] @[{x 0};a;`]} each arg;
 }

.bt.addDelay[`.berror.bcheckError]{`tipe`time!(`in;.berror.sendTime)}

.bt.add[`.berror.init`.berror.bcheckError;`.berror.bcheckError]{[allData]
 oseq:.berror.seq;
 seqs:exec seq from .bt.history where seq > oseq;
 if[0<count seqs;.berror.seq:max seqs];
 berror:select from .bt.history where seq > oseq, not null error;
 .bt.md[`berror] berror
 }

.bt.addIff[`.berror.tweet]{[berror] 0 < count berror}
.bt.add[`.berror.bcheckError;`.berror.tweet]{[berror]
 u:$[`proc in key `.self;$[99h=type .self.proc;$[`uid in key .self.proc;.self.proc`uid;`self];`self];`self];
 `topic`payload!enlist[`.berror.receiveError;] select time:.z.P,uid:u,action,mode,stime:time,etime,seq,eseq,result,arg,error from berror
 }

.bt.addOnlyBehaviour[`.berror.tweet]`.bus.sendTweet;
