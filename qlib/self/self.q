/ Core runtime/OS environment bootstrap for btick2 (loaded before doc.q and bt.q)

.self.normPath:{[p]
 if[0h=type p;p:$[0=count p;"";first p]];
 if[-11h=type p;p:string p];
 if[-10h=type p;p:enlist p];
 if[not 10h=type p;:""];
 p:ssr[p;"\\";"/"];
 while[(1<count p) and ("/"=last p) and not (3=count p) and ":"=p 1;p:-1_p];
 p
 }

.self.btick2:.self.normPath getenv`btick2
if[() ~ key `.self.mode;.self.mode:`user];
.self.zo:.z.o
.self.os:first string .self.zo

.self.getHome0:()!()
.self.getHome0["w"]:{
 base:$[not ""~u:getenv`USERPROFILE;u;getenv`HOME];
 .self.normPath base,"/.config/btick2"
 }
.self.getHome0["l"]:{
 base:getenv`HOME;
 .self.normPath base,"/.config/btick2"
 }
.self.getHome0["m"]:.self.getHome0["l"]
.self.getHome:{
 if[not ""~btick2Home:getenv`btick2Home;:.self.normPath btick2Home];
 .self.getHome0[$[.self.os in key .self.getHome0;.self.os;"l"]][]
 }

.self.getUserTmp0:()!()
.self.getUserTmp0["w"]:{
 t:$[not ""~e:getenv`TEMP;e;not ""~e:getenv`TMP;e;getenv[`USERPROFILE],"/AppData/Local/Temp"];
 .self.normPath t
 }
.self.getUserTmp0["l"]:{
 t:$[not ""~e:getenv`TMPDIR;e;"/tmp"];
 .self.normPath t
 }
.self.getUserTmp0["m"]:.self.getUserTmp0["l"]
.self.getUserTmp:{
 .self.getUserTmp0[$[.self.os in key .self.getUserTmp0;.self.os;"l"]][]
 }

.self.getCwd0:()!()
.self.getCwd0["w"]:{.self.normPath system"cd"}
.self.getCwd0["l"]:{.self.normPath system"pwd"}
.self.getCwd0["m"]:.self.getCwd0["l"]
.self.getCwd:{
 .self.getCwd0[$[.self.os in key .self.getCwd0;.self.os;"l"]][]
 }

.self.home:.self.getHome[]
.self.cwd:.self.getCwd[]
.self.userTmp:.self.getUserTmp[]
