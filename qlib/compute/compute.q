
d)lib %btick2%/qlib/compute/compute.q
 Persistent multi-process worker pool built on pm3 and kdb+ async IPC.
 q).import.module`compute
 q).import.module`btick2.compute
 q).import.module"%btick2%/qlib/compute/compute.q"

.import.require`hopen`pm3;

.compute.thread:1!flip`uid`hdl`stime`etime!"sipp"$\:()
.compute.con:1!flip`uid`hdl`stime`etime`dur`task`cbk`result`error!"gippn***s"$\:()
.compute.c.con:`uid`cbk!(({ .util.guid count[x] };`i);({ count[x]#enlist(::) };`i))
.compute.nthreads:4
.compute.loopDelay:00:00:00.250
.compute.active:0b

.compute.summary:{
 if[0=count .compute.con;:1!flip`status`cnt`minTime`maxTime`dur`cnt_per!"sjppnf"$\:()];
 update cnt_per:0.01*floor 100*cnt % sum cnt from
  select cnt:count i,minTime:min stime,maxTime:max etime,dur:sum dur by status:(01b!`waiting`done) not null etime from .compute.con
 }

d).compute.summary
 Summarize queued and completed compute tasks
 q) .compute.summary[]

.compute.addTask:{[tbl]
 if[0=count tbl;:.compute.summary[]];
 cls:`uid`task`cbk except cols tbl;
 tbl:![tbl;();0b;cls#.compute.c.con];
 `.compute.con upsert tbl;
 .bt.action[`.compute.calc_task]()!();
 .compute.summary[]
 }

d).compute.addTask
 Enqueue a table of tasks (columns: task, optional uid and cbk) and dispatch immediately to idle workers
 q) .compute.addTask ([]task:enlist "1+1")

.compute.addTask0:{[task] .compute.addTask ([]task:enlist task)}
.compute.addTask1:{[tasks] .compute.addTask ([]task:tasks)}
.compute.addTask2:{[uids;tasks] .compute.addTask ([]uid:uids;task:tasks)}
.compute.addTask3:{[uids;tasks;cbks] .compute.addTask ([]uid:uids;task:tasks;cbk:cbks)}

.compute.reset:{delete from `.compute.con;}

d).compute.reset
 Clear all tasks from .compute.con
 q) .compute.reset[]

.compute.initThread:{[cmd]
 hdls:exec hdl from .compute.thread where (not null hdl), hdl<>0i;
 {@[x;y;()]}[;cmd]@'hdls
 }

d).compute.initThread
 Broadcast an initialization command to all connected worker threads
 q) .compute.initThread ".import.require`qtx"

.compute.idleThreads:{
 busy:exec hdl from .compute.con where not null stime, null etime, not null hdl;
 0!select from .compute.thread where not null hdl, not hdl in busy
 }

.compute.start:{[n]
 if[0=system"p";'`compute.noPort];
 if[not any n~/:(`;::);.compute.nthreads:"j"$n];
 if[0=system"t";system"t 100"];
 .compute.active:1b;
 .bt.action[`.compute.init]()!();
 .compute.thread
 }

d).compute.start
 Start the persistent worker pool with n worker processes (requires listening port \p > 0)
 q) .compute.start 2

.compute.stop:{
 uids:exec uid from .compute.thread;
 .compute.active:0b;
 .compute.nthreads:0;
 hdls:exec hdl from .compute.thread where (not null hdl), hdl<>0i;
 {@[x;"exit 0";()]}@'hdls;
 {@[hclose;neg x;()]}@'hdls;
 if[0<count uids;@[.pm3.kill;uids;{()}]];
 delete from `.compute.thread;
 }

d).compute.stop
 Gracefully shut down all worker processes and clean up .compute.thread
 q) .compute.stop[]

.bt.add[`;`.compute.init]{}

.bt.addIff[`.compute.main_loop]{.compute.active}
.bt.addDelay[`.compute.main_loop]{`tipe`time!(`in;.compute.loopDelay)}
.bt.add[`.compute.init`.compute.main_loop;`.compute.main_loop]{}

.bt.addIff[`.compute.refresh_nthreads_increase]{.compute.active and .compute.nthreads > count .compute.thread}
.bt.add[`.compute.init`.compute.main_loop;`.compute.refresh_nthreads_increase]{
 num:.compute.nthreads - count .compute.thread;
 sguid:`${.bt.print["w_%0_%1"] (.z.i;"j"$.z.P + x)}@'til num;
 `.compute.thread upsert ([]uid:sguid);
 }

.bt.addIff[`.compute.start_threads]{.compute.active and 0<count select from .compute.thread where null stime}
.bt.add[`.compute.refresh_nthreads_increase;`.compute.start_threads]{
 `.compute.thread upsert threads:update stime:.z.p from select from .compute.thread where null stime;
 num:count threads;
 file:.bt.print["%btick2%/qlib/compute/compute_thread.q"] .import.repository.con;
 cfg:string .import.json;
 arg2:([]mainPort:num#system"p";config:num#enlist cfg);
 .pm3.start'[exec uid from threads;num#enlist file;`;arg2];
 }

.bt.addIff[`.compute.refresh_nthreads_reduce]{.compute.active and .compute.nthreads < count .compute.thread}
.bt.add[`.compute.main_loop;`.compute.refresh_nthreads_reduce]{
 threads:.compute.idleThreads[];
 if[0=count threads;:()];
 num:min count[threads],count[.compute.thread] - .compute.nthreads;
 uids:num#exec uid from threads;
 hdls:exec hdl from .compute.thread where uid in uids, (not null hdl), hdl<>0i;
 {@[x;"exit 0";()]}@'hdls;
 .pm3.kill uids;
 delete from `.compute.thread where uid in uids;
 }

.compute.registerThread:{[arg0]
 `.compute.thread upsert select uid:id,hdl:neg .z.w,etime:.z.p from enlist arg0;
 .bt.action[`.compute.calc_task]()!();
 }

.compute.returnResult:{[arg1]
 uid0:arg1`uid;
 if[not uid0 in exec uid from .compute.con;:()];
 con:.compute.con uid0;
 update etime:arg1`etime,dur:arg1`dur,result:enlist arg1`result,error:arg1`error from `.compute.con where uid=uid0;
 if[not (::)~con`cbk;
  @[con`cbk;arg1;{()}]
  ];
 .bt.action[`.compute.calc_task]()!();
 }

.bt.addIff[`.compute.pc]{[zw] zw in neg exec hdl from .compute.thread where not null hdl}
.bt.add[`.hopen.pc;`.compute.pc]{[zw]
 h:neg zw;
 inFlight:0!select from .compute.con where hdl=h, not null stime, null etime;
 delete from `.compute.thread where hdl=h;
 {[row]
  uid0:row`uid;
  et:.z.p;
  d:et - row`stime;
  update etime:et,dur:d,error:`worker_disconnected from `.compute.con where uid=uid0;
  if[not (::)~row`cbk;
   @[row`cbk;`uid`etime`dur`result`error!(uid0;et;d;();`worker_disconnected);{()}]
   ];
  }@'inFlight;
 }

.bt.addIff[`.compute.calc_task]{
 (0<count .compute.idleThreads[]) and 0<count select from .compute.con where null stime
 }
.bt.add[`.compute.main_loop;`.compute.calc_task]{
 threads:.compute.idleThreads[];
 pending:0!select from .compute.con where null stime;
 num:min count[pending],count threads;
 if[0=num;:()];
 con:num#pending;
 threads:num#threads;
 con:con,'select hdl,stime:.z.p from threads;
 {[row]
  uid0:row`uid;
  update hdl:row`hdl,stime:row`stime from `.compute.con where uid=uid0;
  @[row`hdl;(".compute.execute";delete cbk from row);{()}]
  }@'con;
 }
