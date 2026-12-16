
d)lib %btick2%/qlib/compute/compute.q 
 Library for working with the lib compute
 q).import.module`compute 
 q).import.module`btick2.compute
 q).import.module"%btick2%/qlib/compute/compute.q"

.import.require`pm3;

.compute.summary:{
 update cnt_per:0.01*floor 100*cnt % sum cnt from select cnt:count i,minTime:min stime,maxTime:max etime,dur:sum dur by status:(01b!`waiting`done) not null etime from .compute.con
 }

d).compute.summary 
 Give a summary of this function
 q) .compute.summary[] 

.compute.addTask:{[tbl]
 cls:`uid`task`cbk except cols tbl;
 tbl:![tbl;();0b;cls#.compute.c.con];
 `.compute.con upsert tbl;
 .bt.action[`.compute.calc_task]()!();
 .compute.summary[]
 } 

.compute.addTask0:{[task] .compute.addTask ([]task:enlist task)}
.compute.addTask1:{[tasks] .compute.addTask ([]task:tasks) }
.compute.addTask2:{[uids;tasks] .compute.addTask ([]uid:uids;task:tasks) }
.compute.addTask3:{[uids;tasks;cbks] .compute.addTask ([]uid:uids;task:tasks;cbk:cbks) }


.compute.thread:1!flip`uid`hdl`stime`etime!"sipp"$\:()
.compute.con:1!flip`uid`hdl`stime`etime`dur`task`cbk`result`error!"gippn***s"$\:()
.compute.c.con:`uid`cbk!(({ .util.guid count[x] };`i);({ count[x]#enlist(::) };`i))
.compute.nthreads:4

.compute.reset:{delete from `.compute.con}

.compute.initThread:{[cmd] (exec hdl from .compute.thread)@\:cmd}

.bt.add[`;`.compute.init]{}

.bt.addDelay[`.compute.main_loop]{`tipe`time!(`in;00:00:04)}

.bt.add[`.compute.init`.compute.main_loop;`.compute.main_loop]{}

.bt.addIff[`.compute.refresh_nthreads_increase]{.compute.nthreads > count .compute.thread }
.bt.add[`.compute.main_loop;`.compute.refresh_nthreads_increase]{
 num:.compute.nthreads - count .compute.thread;
 sguid:.util.sguid num;
 `.compute.thread upsert ([]uid:sguid);
 }


.bt.addIff[`.compute.start_threads]{0<count select from .compute.thread where null stime }

.bt.add[`.compute.refresh_nthreads_increase;`.compute.start_threads]{
 `.compute.thread upsert threads:update stime:.z.p from select from .compute.thread where null stime;
 num:count threads;
 file:`$.bt.print["%btick2%/qlib/compute/compute_thread.q"] .import.repository.con;
 / sysArg:([]p:9000+til num);
 arg2:([]mainPort:num#system"p");
 .pm3.start'[exec uid from threads;file;`;arg2];
 }

.bt.addIff[`.compute.refresh_nthreads_reduce]{ .compute.nthreads < count .compute.thread }
.bt.add[`.compute.main_loop;`.compute.refresh_nthreads_reduce]{
 threads:select from .compute.thread where not hdl in (exec hdl from .compute.con where not null stime, null etime );
 num:neg min count[threads],neg .compute.nthreads - count .compute.thread;
 .pm3.kill uids:num?exec uid from threads;
 delete from `.compute.thread where uid in uids; 
 }

.compute.registerThread:{[arg0]`.compute.thread upsert select uid:id,hdl:neg .z.w,etime:.z.p from arg0; }
.compute.returnResult:{[arg1]
 con:.compute.con arg1`uid;
 `.compute.con upsert 1!cols[.compute.con]# enlist con,arg1;
 if[(::)~con`cbk;:()];
 con[`cbk][arg1];
 }

.bt.addIff[`.compute.pc]{[zw] zw in neg exec hdl from .compute.thread }
.bt.add[`.hopen.pc;`.compute.pc]{[zw]update hdl:0ni,etime:0np from `.compute.thread where hdl=neg zw }

.bt.addIff[`.compute.calc_task]{(count select from .compute.thread)>count select from .compute.con where not null stime,null etime}
.bt.add[`.compute.main_loop;`.compute.calc_task]{
 threads:0!select from .compute.thread where not hdl in exec hdl from .compute.con where not null stime,null etime;
 con:(num:neg min count[con],count threads)? con:0!select from .compute.con where null stime;
 threads:num?threads;
 `.compute.con upsert `uid xkey con:con,'select hdl,stime:.z.p from threads;
 { x[`hdl] enlist[".compute.execute";delete cbk from x] }@'con;
 }

.bt.action[`.compute.init]()!();