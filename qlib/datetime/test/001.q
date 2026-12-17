
.qtx.testSuiter[`datetime1;`repo`lib`file!`btick2`datetime`001;"test datetime calendar helpers, leap years, boundaries, and seasons"]
  .qtx.before[{.bt.md[`loadResult] .import.module`datetime}]
  .qtx.testCase[`datetime1;"week, year bounds, seasons, eomonth, leap years"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldEq[`1;"summary lists public functions";`week`getYearStart`getYearEnd`getSeason`eomonth;{.datetime.summary[]}]
    .qtx.shouldEq[`2;"atom and vector .datetime.week";`mon`tue`wed`thu`fri`sat`sun;{.datetime.week 2025.04.21 + til 7}]
    .qtx.shouldEq[`3;"atom .datetime.week";`mon;{[mon] .datetime.week mon}]
    .qtx.shouldEq[`4;"getYearStart atom, leap year, pre-2000, and default []";1b;{
      (2024.01.01~.datetime.getYearStart 2024.02.29) and
      (1999.01.01~.datetime.getYearStart 1999.12.31) and
      (2025.01.01 2023.01.01~.datetime.getYearStart 2025.02.20 2023.02.20) and
      (.datetime.getYearStart[.z.D]~.datetime.getYearStart[])
      }]
    .qtx.shouldEq[`5;"getYearEnd atom, vector, leap year, and default []";1b;{
      (2024.12.31~.datetime.getYearEnd 2024.02.29) and
      (2025.12.31 2023.12.31~.datetime.getYearEnd 2025.02.20 2023.02.20) and
      (.datetime.getYearEnd[.z.D]~.datetime.getYearEnd[])
      }]
    .qtx.shouldEq[`6;"getSeason months Dec..Nov uses autumn";`winter`winter`winter`spring`spring`spring`summer`summer`summer`autumn`autumn`autumn;{
      .datetime.getSeason 2021.12m + til 12
      }]
    .qtx.shouldEq[`7;"getSeason dates and atom";`autumn;{
      (`winter`winter`winter`spring`spring`spring`summer`summer`summer`autumn`autumn`autumn~.datetime.getSeason `date$2021.12m + til 12);
      .datetime.getSeason 2024.10.15
      }]
    .qtx.shouldEq[`8;"eomonth handles leap Feb, non-leap Feb, Dec/Jan boundaries";2024.02.29 2023.02.28 2023.12.31 2024.01.31;{
      .datetime.eomonth 2024.02.01 2023.02.01 2023.12.05 2024.01.15
      }]
    .qtx.nil
    ]
  .qtx.argument[`mon`tue`wed`thu`fri`sat`sun!2025.04.21 + til 7]
  .qtx.nil
  ;
