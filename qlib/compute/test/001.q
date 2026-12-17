
.qtx.testSuiter[`compute1;`repo`lib`file!`btick2`compute`001;"test compute task queue, callbacks, crash recovery, and start/stop guards"]
  .qtx.before[{
    lr:.import.module`compute;
    .cmpt.savedActive:.compute.active;
    .cmpt.savedN:.compute.nthreads;
    .cmpt.savedPort:system"p";
    .compute.reset[];
    delete from `.compute.thread;
    .bt.md[`loadResult] lr
    }]
  .qtx.after[{
    .compute.active:.cmpt.savedActive;
    .compute.nthreads:.cmpt.savedN;
    .compute.reset[];
    delete from `.compute.thread;
    if[not .cmpt.savedPort=system"p";system"p ",string .cmpt.savedPort];
    delete cmpt from `.;
    }]
  .qtx.testCase[`computeCore;"load, queue state transitions, callbacks, crash recovery, and noPort guard"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"not auto-active and empty initially";{(not .compute.active) and (0=count .compute.idleThreads[]) and 0=count .compute.summary[]}]
    .qtx.shouldFail[`2;"start fails when listening port is 0";"compute.noPort";{
      if[0<>system"p";system"p 0"];
      .compute.start 1
      }]
    .qtx.shouldTrue[`3;"addTask0/1/2/3 enqueue tasks and summary counts waiting tasks";{
      .compute.reset[];
      .compute.addTask0 "1+1";
      .compute.addTask1 ("2+2";"3+3");
      .compute.addTask2[enlist .util.guid0[];enlist "5+5"];
      u1:.util.guid0[];
      .cmpt.cbkRes:();
      .compute.addTask3[enlist u1;enlist "4+4";enlist {[r] .cmpt.cbkRes:r}];
      .compute.addTask ([]task:());
      s:.compute.summary[];
      (5=count .compute.con) and 5~first exec cnt from s where status=`waiting
      }]
    .qtx.shouldTrue[`4;"returnResult updates task row, fires callback, and ignores unknown uid";{
      u:last exec uid from .compute.con;
      .compute.returnResult `uid`etime`dur`result`error!(u;.z.P;0D00:00:00.010;8;`);
      .compute.returnResult `uid`etime`dur`result`error!(.util.guid0[];.z.P;0nn;();`);
      row:.compute.con u;
      (8~row`result) and (null row`error) and (8~.cmpt.cbkRes`result)
      }]
    .qtx.shouldTrue[`5;"worker disconnect (.compute.pc) marks in-flight task worker_disconnected and invokes cbk";{
      .compute.reset[];
      u2:.util.guid0[];
      .cmpt.discErr:`;
      .compute.addTask3[enlist u2;enlist "1+1";enlist {[r] .cmpt.discErr:r`error}];
      `.compute.thread upsert `uid`hdl`stime`etime!(`fakeW;-777i;.z.P;.z.P);
      update hdl:-777i,stime:.z.P from `.compute.con where uid=u2;
      .bt.action[`.hopen.pc] enlist[`zw]!enlist 777i;
      row:.compute.con u2;
      (`worker_disconnected~row`error) and (`worker_disconnected~.cmpt.discErr) and 0=count .compute.thread
      }]
    .qtx.shouldTrue[`6;"initThread and stop handle empty worker pool safely";{
      .compute.initThread "1+1";
      .compute.stop[];
      (not .compute.active) and 0=count .compute.thread
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
