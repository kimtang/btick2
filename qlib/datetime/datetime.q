
d)lib %btick2%/qlib/datetime/datetime.q
 Date and calendar helper functions (weekday, year boundaries, meteorological season, end-of-month).
 q) .import.require `datetime

.datetime.summary:{ `week`getYearStart`getYearEnd`getSeason`eomonth }

d).datetime.summary
 Return the list of public functions provided by the datetime library
 q) .datetime.summary[]

.datetime.week:{(`s#0 1 2 3 4 5 6!`sat`sun`mon`tue`wed`thu`fri) (`date$x) mod 7 }

d).datetime.week
 Return the day-of-week symbol (`mon..`sun) for a date atom or vector
 q) .datetime.week .z.D
 q) .datetime.week 2025.04.21 + til 7

.datetime.getYearStart:{[x]
 if[x~(::);x:.z.D];
 r:`date$min@'allM @'where @'(`year$now)=`year$allM:(`month$now:(),x) -\: til 12;
 $[0>type x;first r;r]
 }

d).datetime.getYearStart
 Return January 1 of the year for a date atom/vector (defaults to .z.D when called with [])
 q) .datetime.getYearStart 2024.02.29
 q) .datetime.getYearStart 2022.02.01 2023.12.31

.datetime.getYearEnd:{[x] -1+`date$ 12+`month$ .datetime.getYearStart x }

d).datetime.getYearEnd
 Return December 31 of the year for a date atom/vector (defaults to .z.D when called with [])
 q) .datetime.getYearEnd 2024.02.29
 q) .datetime.getYearEnd 2022.02.01 2023.06.15

.datetime.getSeason:{[x]
 if[abs[type x] in 12 14 15h;x:`month$x];
 (til[12]! 1 rotate raze 3#/:`winter`spring`summer`autumn) x mod 12
 }

d).datetime.getSeason
 Return meteorological season (`winter, `spring, `summer, `autumn) for a month/date/timestamp atom or vector
 q) .datetime.getSeason 2024.12m + til 12
 q) .datetime.getSeason 2024.10.15

.datetime.eomonth:{[x] -1+`date$1+`month$x }

d).datetime.eomonth
 Return the last calendar day of the month for a date or month atom/vector (leap-year aware)
 q) .datetime.eomonth 2024.02.01
 q) .datetime.eomonth 2022.02.01 2022.01.01
