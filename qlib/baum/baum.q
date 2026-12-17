
d)lib %btick2%/qlib/baum/baum.q
 Hierarchical treetable (pivot/drill-down tree) construction, node expansion/collapse, and tree-preserving multi-column sorting.
 q) .import.require `baum

\d .baum

/ construct treetable
construct:{[t;g;p;a]r[1#0],g xasc 1_e:(r:root[t;g;a])block[t;g;a]/visible p}

/ visible paths
visible:{[p]
 q:parent n:exec n from p;
 k:(reverse q scan)each til count q;
 n where all each(exec v from p)k}

/ path-list > parent-vector
parent:{[n]n?-1_'n}

/ instruction > constraint
constraint:{[p]flip(in;key p;flip enlist value p)}

/ construct root block
root:{[t;g;a]
 a[g]:nul,'g;
 (`n_,g)xcols node_[`;g]flip enlist each?[t;();();a]
 }

/ construct a block = node or leaf
block:{[t;g;a;r;p]
 f:$[g~key p;leaf;node g(`,g)?last key p];
 r,(`n_,g)xcols f[t;g;a;p]}

/ construct node block
node:{[b;t;g;a;p]
 c:constraint p;
 a[h]:first,'h:(i:g?b)#g;
 a[h]:{first 1#0#x},'h:(1+i)_g;
 s:?[t;c;enlist[b]!enlist b;a];
 node_[b;g]0!s
 }

/ compute n_ for node block
node_:{[b;g;t]
 num:sum reverse sums reverse b=g;
 f:{x where not null x};
 n:$[count g;num#/:r:flip flip[t]g;enlist til 0];
 if[n~enlist ();n:enlist 0#r . 0 0];
 ![t;();0b;enlist[`n_]!2 enlist/n]
 }

/ construct leaf block
leaf:{[t;g;a;p]
 c:constraint p;
 a:last each a;
 a[g]:g;
 leaf_[g]0!?[t;c;0b;a]}

/ compute n_ for leaf block
leaf_:{[g;t]
 n:flip[flip[t]g],'`$string til count t;
 ![t;();0b;enlist[`n_]!2 enlist/n]}

/ keep valid paths
paths:{[p;g]
 n:key each exec n from p;
 i:where til[count g]{(count[y]#x)~y}/:g?/:n;
 1!(0!p)i}

/ open/close to group (h=` > open to leaves)
opento:{[t;g;h]
 k:(1+til count k)#\:k:(g?h)#g;
 n:enlist(0#`)!0#`;
 f:{y,z!/:distinct flip flip[x]z};
 m:distinct n,raze f[t;n]each k;
 ([n:m]v:count[m]#1b)}

/ open/close at a node
at:{[b;p;g;n]p,([n:enlist(count[n]#g)!n,()]v:enlist b)}

openat:at 1b
closeat:at 0b

/ treetable sort
tsort:{[t;c;o]
 n:exec n_ from t;
 i:children[parent n]except enlist();
 j:msort[0!t;c;o]each i;
 I:n?pmesh over n j;
 1!(0!t)I
 }

/ parent-vector > child-list
children:{[p]@[(2+max p)#enlist();first[p],1+1_p;,;til count p]}

/ multi-sort
msort:{[t;c;o;i]i{x y z x}/[til count i;o;flip[t i]c]}

/ mesh nest of paths
pmesh:{i:1+x?-1_first y;(i#x),y,i _ x}

/ predicates
isopen:{[t;p]key[t][`n_]in value each visible p}
isleaf:{[t;g]count[g]=level t}

/ level of each record
level:{[t]count each key[t]`n_}

/ first if 1=count else null (for syms, non-summable nums)
nul:{first$[1=count distinct x,();x;0#x]}

/ discard invalid paths
valid:{[p;g]
 n:key each exec n from p;
 i:where til[count g]{(count[y]#x)~y}/:g?/:n;
 1!(0!p)i}

parsec:{ if[-11h=type x;x:string x] ; first parse["select from t where ", x]2}
parseb:{ if[-11h=type x;x:string x] ; parse["select by ",x," from t"]3}
parsea:{ if[-11h=type x;x:string x] ; parse["select ",x," from t"]4}

\d .

.baum.summary:{ `tbaum`open`sort`opento`openat`closeat`isopen`isleaf`level`nul }

d).baum.summary
 Return the list of public functions provided by baum
 q) .baum.summary[]

.baum.nil:()

.baum.parseA:{ {((,) scan key x)#\:x} first@'.baum.parsea x}
.baum.parseT:{ raze {((,) scan key x)#\:x}@'x}

.baum.parse:{
 if[10h = abs type x; :.baum.parseA x];
 if[` ~ x; :()];
 if[-11h = type x; :.baum.parseA string x];
 if[11h = type x; :.baum.parseA string x 0];
 .baum.parseT x
 }

.baum.open:{[formula;l] if[formula~"";:l]; l,enlist formula}

d).baum.open
 Append a node-expansion path formula (e.g. "A:`a,B:`x") to an open-paths list
 q) .baum.open["A:`a"] .baum.nil

.baum.tbaum:{[t;formula;l]
 G:key .baum.parsea first formula:"~~" vs formula;
 A:.baum.parsea last formula;
 P:([]n:enlist(0#`)!first 0#/:t G;v:enlist 1b);
 n:raze .baum.parse @'l;
 P:1!P,([]n;v:1b);
 1!.baum.construct[t;G;P;A]
 }

d).baum.tbaum
 Build a hierarchical treetable from table t using "groupCols ~~ aggs" and open-path list l
 q) .baum.tbaum[([]A:`a`b;B:`x`y;v:1 2);"A,B ~~ sum_v:sum v"] .baum.open["A:`a"] .baum.nil

.baum.sort:{[formula;t]
 d:.baum.parsea formula;
 .baum.tsort[t;key d;value d]
 }

d).baum.sort
 Sort a treetable within each sibling group using a "col:iasc|idesc" formula
 q) .baum.sort["sum_v:idesc"] .baum.tbaum[([]A:`a`b;B:`x`y;v:1 2);"A,B ~~ sum_v:sum v"] .baum.nil
