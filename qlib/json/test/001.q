
.qtx.testSuiter[`json1;`repo`lib`file!`btick2`json`001;"test json"]
  .qtx.before[{.bt.md[`loadResult] .import.module`json}]
  .qtx.testCase[`json1;"test json"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult]
      null loadResult`error
      }]
    .qtx.shouldEq[`1;"decodes typed json keys via .json.k";`b`c`d`e`a!(2j;13j;13f;til 10;1);{
      .json.k `a`b.j`c.J`d.F`e.q!(1;2f;"13";"13";"til 10")
      }]
    .qtx.shouldEq[`2;"encodes typed kdb dict back via .json.j";`b.j`c.j`d`e.J`a.j!(2j;13j;13f;til 10;1);{
      .json.j .json.k `a`b.j`c.J`d.F`e.q!(1;2f;"13";"13";"til 10")
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
