
.qtx.testSuiter[`proto1;`repo`lib`file!`btick2`proto`001;"test proto operator overloading, projections, proton AST eval, and unparse"]
  .qtx.before[{.bt.md[`loadResult] .import.module`proto}]
  .qtx.testCase[`proto1;"load, summary, prote, proton, and unp"][
    .qtx.shouldTrue[`0;"file loaded successfully";{[loadResult] null loadResult`error}]
    .qtx.shouldTrue[`1;"summary lists public functions";{all `proto`prote`proton`getb`adefine`odefine`unp in .proto.summary[]}]
    .qtx.shouldEq[`2;"prote evaluates 1-arg expression with custom operator";20;{
      o:.proto.odefine[`Plus;{[x;y] x*y}] .proto.nil;
      .proto.prote[.proto.nil;o;"4+x"][5]
      }]
    .qtx.shouldEq[`3;"proton evaluates multi-statement lambda with assignment";42;{
      .proto.proton[.proto.nil;.proto.nil;{[x] a:x+1; a*2}][20]
      }]
    .qtx.shouldTrue[`4;"unp round-trips arithmetic and qSQL parse trees";{
      p1:parse "1+2*3";
      p2:parse "select a,b from t where c>1";
      (p1~parse .proto.unp p1) and p2~parse .proto.unp p2
      }]
    .qtx.nil
    ]
  .qtx.testCase[`proto2;"test proto automatic differentiation with lambdas and projections"][
    .qtx.before[{
      `const set {2};
      o:.proto.odefine[`Plus;{[x;y](x[0]+y[0];x[1]+y[1])}]
      .proto.odefine[`Hyphen;{[x;y](x[0]-y[0];x[1]-y[1])}]
      .proto.odefine[`Multiply;{[x;y]enlist[x[0]*y[0];] (x[0]*y[1])+x[1]*y[0]}]
      .proto.odefine[`Log;{[x]enlist[log x[0];]x[1] % x[0] }]
      .proto.odefine[`Sin;{[x]enlist[sin x[0];] x[1]*cos x[0] }]
      .proto.odefine[`Cos;{[x]enlist[cos x[0];] x[1]*neg sin x[0]}]
      .proto.odefine[`Procenttecken;{[x;y] enlist[x[0]%y[0];] ((x[1]*y[0]) - x[0]*y[1]) % y[0]*y[0] }]
      .proto.odefine[`Exp;{[x] enlist[exp x[0];] x[1]*exp x[0] }]
      .proto.odefine[`Xexp;{[x;y] enlist[x[0] xexp y[0];] x[1] *y[0]* x[0] xexp -1+y[0] }]
      .proto.odefine[`const;{[x] enlist[ 2;] 0f }]
      .proto.nil;
      a:{[x;y] y x } over enlist[ .proto.nil], .proto.adefine[;{(x;0f)}]@' `float`long`int`real;
      `a`o`g`f!enlist[a;o;{[x1;x2] ((x1*x2) + log x1) - sin x2};] {[x1;x2]((1 - x1) xexp 2) + 100*(x2 - x1*x1) xexp const 2}
      }]
    .qtx.shouldData[`0;"test .proto.getb";"%btick2%/qlib/proto/testData/proto2/0";{[g]
       .proto.getb g
      }]
    .qtx.shouldData[`1;"test .proto.getb";"%btick2%/qlib/proto/testData/proto2/1";{[g]
      .proto.getb g[1]
      }]
    .qtx.shouldData[`2;"test .proto.getb";"%btick2%/qlib/proto/testData/proto2/2";{[g]
      .proto.getb g[;2]
      }]
    .qtx.shouldData[`3;"test .proto.proto";"%btick2%/qlib/proto/testData/proto2/3";{[a;o;g]
      df:.proto.proto[a;o;g];
      df[(1;1 0);(2;0 1)]
      }]
    .qtx.shouldData[`4;"test .proto.proto";"%btick2%/qlib/proto/testData/proto2/4";{[a;o;g]
      df:.proto.proto[a;o;g[1]];
      df[(2;1)]
      }]
    .qtx.shouldData[`5;"test .proto.proto";"%btick2%/qlib/proto/testData/proto2/5";{[a;o;g]
      df:.proto.proto[a;o;g[;2]];
      df[(1;1)]
      }]
    .qtx.shouldData[`6;"test .proto.proto";"%btick2%/qlib/proto/testData/proto2/6";{[a;o;f]
      df:.proto.proto[a;o;f];
      df[(1f;1 0f);(1f;0 1f)]
      }]
    .qtx.after[{delete const from `.}]
    .qtx.nil
    ]
  .qtx.nil
  ;
