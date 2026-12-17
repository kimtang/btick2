
.qtx.testSuiter[`tidyq1;`repo`lib`file!`btick2`tidyq`001;"test tidyq dcast and melt pivoting, round-trip, missing combos, and empty tables"]
  .qtx.before[{.bt.md[`loadResult] .import.module`tidyq}]
  .qtx.testCase[`tidyqCore;"dcast, melt, round-trip, multi-dim, sparse combos, and empty tables"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldEq[`1;"summary lists dcast and melt";`dcast`melt;{.tidyq.summary[]}]
    .qtx.shouldTrue[`2;"dcast pivots single-key single-dim multiple formulas";{
      long:([]sym:`a`a`b`b; side:`B`A`B`A; price:10 11 20 21f; size:100 110 200 210);
      wide:.tidyq.dcast[long;"sym";"price_%side% ~~ price || size_%side% ~~ size"];
      w:0!wide;
      (2=count w) and (all `sym`price_A`price_B`size_A`size_B in cols w) and
      (10f~first exec price_B from w where sym=`a) and
      (210~first exec size_A from w where sym=`b)
      }]
    .qtx.shouldTrue[`3;"dcast and melt round-trip multi-key multi-dim";{
      long:([]dt:2025.01.01 2025.01.01 2025.01.01 2025.01.01; sym:`x`x`x`x; side:`B`B`A`A; lvl:0 1 0 1; price:10 9 11 12f; size:100 200 150 250);
      wide:.tidyq.dcast[long;"dt,sym";"price_%side%_%lvl% ~~ price || size_%side%_%lvl% ~~ size"];
      back:0!.tidyq.melt[wide;"dt,sym";"price,side,lvl ~~ price_%side%_%lvl% || size,side,lvl ~~ size_%side%_%lvl%"];
      (4=count back) and (all `dt`sym`side`lvl`price`size in cols back) and
      (10f~first exec price from back where side=`B,lvl=`0) and
      (250~first exec size from back where side=`A,lvl=`1)
      }]
    .qtx.shouldTrue[`4;"dcast handles sparse/missing combinations with nulls";{
      sparse:([]sym:`a`a`b; side:`B`A`B; price:10 11 20f);
      w:0!.tidyq.dcast[sparse;"sym";"price_%side% ~~ price"];
      (2=count w) and (null first exec price_A from w where sym=`b) and 20f~first exec price_B from w where sym=`b
      }]
    .qtx.shouldTrue[`5;"empty table safety for dcast and melt";{
      empty:([]sym:`$(); side:`$(); price:`float$());
      w:.tidyq.dcast[empty;"sym";"price_%side% ~~ price"];
      m:.tidyq.melt[empty;"sym";"price,side ~~ price_%side%"];
      (0=count w) and 0=count m
      }]
    .qtx.shouldTrue[`6;"melt with non-matching formula prefix returns key columns safely";{
      wide:([]sym:`a`b; foo_B:1 2);
      m:.tidyq.melt[wide;"sym";"bar,side ~~ bar_%side%"];
      (2=count m) and (enlist `sym)~cols m
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
