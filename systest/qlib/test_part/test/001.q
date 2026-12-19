
.qtx.testSuiter[`sys_part1;`repo`root`lib`file!`systest`qlib`test_part`001;"system test for month-partitioned HDB across 7 live processes: multi-day EOD merge within same month, month backfill (replace + date-coerced append), and unified gw month select"]
  .qtx.before[{
    .import.require`systest;
    .spart.ctx:.systest.loadPlant `test_part;
    .systest.stopPlant .spart.ctx;
    .os.hdel .spart.ctx`dataDir;
    .systest.startPlant .spart.ctx;
    .spart.hdls:.systest.waitAllIpc[.spart.ctx;15];
    .spart.allConnected:not any null value .spart.hdls;
    .spart.ready:$[.spart.allConnected;
      .systest.waitUntil[{
        cBus:@[{x "count select from .bus.con where null hdl"};.spart.hdls `mon.bus;99];
        cRdb:@[{x "count select from .tick.con where sub"};.spart.hdls `mon.rdb;0];
        cGw:@[{x "count select from .tick.gw.con where not null hdl"};.spart.hdls `mon.gw;0];
        (0=cBus) and (1<=cRdb) and 2=cGw
        };15];
      0b];
    .bt.md[`ready] .spart.ready
    }]
  .qtx.after[{
    if[`hdls in key `.spart;.systest.closeHdls .spart.hdls];
    if[`ctx in key `.spart;
      .systest.stopPlant .spart.ctx;
      .os.hdel .spart.ctx`dataDir;
      ];
    delete spart from `.;
    }]
  .qtx.testCase[`monthPartitionPipeline;"daily EOD merge into month partition, month backfill, and unified gw select"][
    .qtx.shouldTrue[`0;"all 7 processes started with partition=`month, bus handshaked, rdb subscribed, gw connected";{[ready]
      hPart:.spart.hdls[`mon.hdb] ".tick.hdb.summary[]`partition";
      bPart:.spart.hdls[`mon.backfill] ".bf.summary[]`partition";
      errs:.systest.checkNoErrors .spart.hdls;
      ready and .spart.allConnected and (`month=hPart) and (`month=bPart) and 0=count errs
      }]
    .qtx.shouldTrue[`1;"two consecutive daily EODs in the same month merge into one YYYY.MM partition without losing Day 1";{
      ht:.spart.hdls `mon.tick;
      hh:.spart.hdls `mon.hdb;
      curMonth:"m"$.z.D;
      testMonth:$[curMonth="m"$.z.D+1;curMonth;curMonth+1];
      day1:$[testMonth=curMonth;.z.D;"d"$testMonth];
      if[not day1=.z.D;ht ".tick.d:",string day1];
      ht "upd[`trade;([]time:2#.z.P;sym:`AAPL`GOOG;price:150.0 2800.0;size:100 50)]";
      gotD1:.systest.waitUntil[{2=.spart.hdls[`mon.rdb] "count trade"};5];
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      hdbD1:.systest.waitUntil[{
        rc:@[{x ".tick.reloadCnt"};.spart.hdls `mon.hdb;0j];
        if[rc<1j;:0b];
        2=@[{x "count select from trade"};.spart.hdls `mon.hdb;0]
        };15];
      rcAfterD1:hh ".tick.reloadCnt";
      / Day 2 (day1+1, still inside testMonth!) -> EOD must MERGE into existing testMonth partition
      ht "upd[`trade;([]time:enlist .z.P;sym:enlist `MSFT;price:enlist 410.0;size:enlist 25)]";
      gotD2:.systest.waitUntil[{1=.spart.hdls[`mon.rdb] "count trade"};5];
      ht ".bt.action[`.tick.stream.eod] .bt.md[`proc0] .self.proc";
      hdbD2:.systest.waitUntil[{[r0;d]
        rc:@[{x ".tick.reloadCnt"};.spart.hdls `mon.hdb;0j];
        if[rc<=r0;:0b];
        3=@[{x "count select from trade"};.spart.hdls `mon.hdb;0]
        }[rcAfterD1];15];
      hTbl:hh "select from trade";
      hasMonthCol:`month=first cols hTbl;
      errs:.systest.checkNoErrors .spart.hdls;
      gotD1 and hdbD1 and gotD2 and hdbD2 and hasMonthCol and
      (all testMonth=hTbl`month) and (all `AAPL`GOOG`MSFT in hTbl`sym) and 0=count errs
      }]
    .qtx.shouldTrue[`2;"backfill replace on 2025.06m and date-coerced append on 2025.06.15 persist 2025.06/trade and reload hdb";{
      hb:.spart.hdls `mon.backfill;
      hh:.spart.hdls `mon.hdb;
      rc1:hh ".tick.reloadCnt";
      j1:hb (`.bf.register;`trade;2025.06m;`replace);
      hb (`.bf.push;j1`jobId;([]time:enlist 2025.06.01D09:30:00.0;sym:enlist `IBM;price:enlist 180.0;size:enlist 30));
      c1:hb (`.bf.commit;j1`jobId);
      rel1:.systest.waitUntil[{[r0;d]
        rc:@[{x ".tick.reloadCnt"};.spart.hdls `mon.hdb;0j];
        (rc>r0) and 4=@[{x "count select from trade"};.spart.hdls `mon.hdb;0]
        }[rc1];15];
      rc2:hh ".tick.reloadCnt";
      j2:hb (`.bf.register;`trade;2025.06.15;`append);
      hb (`.bf.push;j2`jobId;([]time:enlist 2025.06.15D10:00:00.0;sym:enlist `ORCL;price:enlist 140.0;size:enlist 40));
      c2:hb (`.bf.commit;j2`jobId);
      rel2:.systest.waitUntil[{[r0;d]
        rc:@[{x ".tick.reloadCnt"};.spart.hdls `mon.hdb;0j];
        (rc>r0) and 5=@[{x "count select from trade"};.spart.hdls `mon.hdb;0]
        }[rc2];15];
      errs:.systest.checkNoErrors .spart.hdls;
      (`2025.06=c1`partDir) and rel1 and (2025.06m=c2`part) and (2=c2`rows) and rel2 and (0=hb "count trade") and 0=count errs
      }]
    .qtx.shouldTrue[`3;"gw.select merges historical month HDB partitions with live RDB rows (accepting both month and date bounds)";{
      ht:.spart.hdls `mon.tick;
      hg:.spart.hdls `mon.gw;
      curMonth:"m"$.z.D;
      endMonth:$[curMonth="m"$.z.D+1;curMonth;curMonth+1];
      ht "upd[`trade;([]time:enlist .z.P;sym:enlist `NVDA;price:enlist 900.0;size:enlist 10)]";
      gotLive:.systest.waitUntil[{1=.spart.hdls[`mon.rdb] "count trade"};5];
      m1:hg (`.tick.gw.select;`trade;2025.06m;endMonth);
      m2:hg (`.tick.gw.select;`trade;2025.06.01;"d"$endMonth);
      errs:.systest.checkNoErrors .spart.hdls;
      gotLive and (6=count m1) and (`month=first cols m1) and (13h=type m1`month) and
      (all `IBM`ORCL`AAPL`GOOG`MSFT`NVDA in m1`sym) and (m1~m2) and 0=count errs
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
