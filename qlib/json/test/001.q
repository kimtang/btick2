
.qtx.testSuiter[`json1;`repo`lib`file!`btick2`json`001;"test json typed encoding, decoding, nested dicts, q expressions, and helpers"]
  .qtx.before[{.bt.md[`loadResult] .import.module`json}]
  .qtx.testCase[`jsonCore;"load, summary, ap/ap0, and empty dict safety"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary returns .json.atoms";{.json.atoms~.json.summary[]}]
    .qtx.shouldEq[`2;"ap0 and ap build general-value dicts";`a`b!(1;"hi");{.json.ap[`a;1;.json.ap0[`b;"hi"]]}]
    .qtx.shouldTrue[`3;"empty dicts handled safely by j and k";{((()!())~.json.j ()!()) and (()!())~.json.k ()!()}]
    .qtx.nil
    ]
  .qtx.testCase[`jsonCodec;"typed .json.k and .json.j round-trip and edge cases"][
    .qtx.shouldEq[`0;"decodes typed json keys via .json.k";`b`c`d`e`a!(2j;13j;13f;til 10;1);{
      .json.k `a`b.j`c.J`d.F`e.q!(1;2f;"13";"13";"til 10")
      }]
    .qtx.shouldEq[`1;"encodes typed kdb dict back via .json.j";`b.j`c.j`d`e.J`a.j!(2j;13j;13f;til 10;1);{
      .json.j .json.k `a`b.j`c.J`d.F`e.q!(1;2f;"13";"13";"til 10")
      }]
    .qtx.shouldEq[`2;"bare single-letter keys without dot are NOT stripped by .json.k";`j`s`q!(10;"txt";"raw");{
      .json.k `j`s`q!(10;"txt";"raw")
      }]
    .qtx.shouldTrue[`3;"round-trip through .j.j and .j.k preserves symbols, dates, ints, nested dicts";{
      orig:`host`port`dt`nested!(`localhost;5000j;2025.06.15;`flag`nums!(1b;1 2 3j));
      rt:.json.k .j.k .j.j .json.j orig;
      (`localhost~rt`host) and (5000j~rt`port) and (2025.06.15~rt`dt) and (1b~rt[`nested]`flag) and (1 2 3j~rt[`nested]`nums)
      }]
    .qtx.nil
    ]
  .qtx.nil
  ;
