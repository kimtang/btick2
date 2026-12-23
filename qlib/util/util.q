
d)lib %btick2%/qlib/util/util.q
 General-purpose utility functions for qSQL parsing, nested dictionary flattening/merging, CLI argument parsing, random seeds, GUIDs, paths, and temp folders.
 q) .import.require `util

.util.summary:{ .bt.showTrace }

d).util.summary
 Return the current .bt.showTrace symbol filter
 q) .util.summary[]

.util.setOutputTrace:{ if[not 11h = abs type x;:.bt.showTrace ]; .bt.showTrace:x; .bt.showTrace}

d).util.setOutputTrace
 Set .bt.showTrace to filter traced behaviour namespaces
 q) .util.setOutputTrace `rlang

.util.parsec:{ if[max("";" ")~\:x;:()];if[not 10h=type x;:x]; raze parse["select from t where ", x]2}

d).util.parsec
 Parse a qSQL where-clause string into a functional select constraint list
 q) .util.parsec "not null a, b=`h"

.util.parseb:{ if[not 10h=type x;:x];if[max (1b;"")~\:x;:1b]; parse["select by ",x," from t"]3}

d).util.parseb
 Parse a qSQL by-clause string into a functional select grouping dictionary
 q) .util.parseb "a, tmp:b=`h"

.util.parsea:{ if[not 10h=type x;:x];if[""~x;:()!()]; parse["select ",x," from t"]4}

d).util.parsea
 Parse a qSQL select-clause string into a functional select column dictionary
 q) .util.parsea "a, tmp:b=`h"

.util.parseda:{ if[not 10h=type x;:x];if[""~x;:()!()]; first parse["delete ",x," from t"]4}

d).util.parseda
 Parse a qSQL delete-clause column string into a functional delete column list
 q) .util.parseda "a, b"

.util.croot:{enlist[`]!enlist x}
.util.cinit:{([] sym:key x; v:value x) }

.util.untree:{
 r:raze{
  if[not 99h = type x`v;:enlist x];
  if[98h = type key x`v;:enlist x];
  if[0=count x`v;:enlist x];
  (@[x;`v;:;::]),([]sym: x[`sym] ,/: key x`v;v:value x`v)
  }@'x;
 delete from r where v~\:(::)
 }

.util.ctable:{
 if[(not 99h=type x) or 0=count x;:flip`sym`v!(();())];
 a:.util.untree over .util.cinit .util.croot x;
 if[0=count a;:flip`sym`v!(();())];
 update sym:{1_ x}@'sym from delete from a where v~\:(::)
 }

d).util.ctable
 Flatten a nested dictionary into a table of (sym path list; leaf value)
 q) .util.ctable `a`b!(1;`c`d!2 3)

.util.ctablen:{[n;x]
 if[(not 99h=type x) or 0=count x;:flip`sym`v!(();())];
 a:.util.untree/[n;] .util.cinit .util.croot x;
 if[0=count a;:flip`sym`v!(();())];
 update sym:{1_ x}@'sym from delete from a where v~\:(::)
 }

d).util.ctablen
 Flatten a nested dictionary up to depth n into a table of (sym path list; leaf value)
 q) .util.ctablen[1] `a`b!(1;`c`d!2 3)

.util.stable:{
 if[(not 99h=type x) or 0=count x;:flip`sym`v!(`$();())];
 a:.util.untree over .util.cinit .util.croot x;
 if[0=count a;:flip`sym`v!(`$();())];
 update sym:{` sv 1_x}@'sym from delete from a where v~\:(::)
 }

d).util.stable
 Flatten a nested dictionary into a table of (dot-joined symbol path; leaf value)
 q) .util.stable `a`b!(1;`c`d!2 3)

.util.tree0:{
 if[0=count x;:x];
 a:select from x where {x=max x:count@'x}sym;
 b:select from x where not {x=max x:count@'x}sym;
 b,0!select v:raze v by sym from update sym:-1_/:sym,v:sym{ (-1 # x)!enlist y }'v from a
 }

.util.tree1:{
 if[1 >= count x;:x];
 a:select from x where {x=max x:count@'x}sym;
 b:select from x where not {x=max x:count@'x}sym;
 b,0!select v:raze v by sym from update sym:-1_/:sym,v:sym{ (-1 # x)!enlist y }'v from a
 }

.util.cdict:{
 if[0=count x;:()!()];
 r:.util.tree1 over .util.tree0 x;
 if[not r[0;`sym] ~ 0#`; :r[0;`sym]!enlist r[0;`v] ];
 r[0;`v]
 }

d).util.cdict
 Reconstruct a nested dictionary from a flattened .util.ctable table
 q) .util.cdict .util.ctable `a`b!(1;`c`d!2 3)

.util.deepMerge:{[default;arg]
 if[(not 99h=type default) or 0=count default;:$[99h=type arg;arg;()!()]];
 if[(not 99h=type arg) or 0=count arg;:default];
 .util.cdict delete mode from 0!select by sym from (update mode:`default from .util.ctable default),update mode:`arg from .util.ctable arg
 }

d).util.deepMerge
 Deep-merge two nested dictionaries with arg overriding keys in default
 q) default:`a`b`c!(1;2;`a`b`c!(6;`a`b`c!5 6 7;8))
 q) arg:`b`c!(2;`a`b`c!(6;`b`c!6 7;18))
 q) .util.deepMerge[default] arg

.util.sleep0:()!()
.util.sleep0["w"]:{system .bt.print["ping -n %0 127.0.0.1 > NUL"] enlist 1+x; }
.util.sleep0["l"]:{system .bt.print["sleep %0"] enlist x; }
.util.sleep0["m"]:.util.sleep0["l"]

.util.sleep:{[secs] if[secs<=0;:()]; .util.sleep0[$[.self.os in key .util.sleep0;.self.os;"l"]] secs }

d).util.sleep
 Pause execution for the specified number of seconds (cross-platform w/l/m)
 q) .util.sleep 1

.util.pwd0:()!()
.util.pwd0["w"]:{`$.self.getCwd[]}
.util.pwd0["l"]:{`$.self.getCwd[]}
.util.pwd0["m"]:{`$.self.getCwd[]}

.util.pwd:{ .util.pwd0[$[.self.os in key .util.pwd0;.self.os;"l"]][] }

d).util.pwd
 Return the current working directory as a normalized symbol
 q) .util.pwd[]

.util.setSeed:{[x] system .bt.print["S %0"] x; system"S"}

d).util.setSeed
 Set the kdb+ random seed (\S) explicitly and return the active seed
 q) .util.setSeed 1132664680

.util.randomSeed:{[x]
 seed:sum "J"$9 cut reverse string .z.i + "j"$.z.P;
 if[-314159i~oseed:system"S";:.util.setSeed seed];
 if[x~`reset;:.util.setSeed seed];
 oseed
 }

d).util.randomSeed
 Initialize the kdb+ random seed (\S) if still at default (-314159i), or force a new seed with `reset
 q) .util.randomSeed[]
 q) .util.randomSeed `reset

.util.setRandomSeed:{
 if[type[x] in -6 -7h;:.util.setSeed x];
 .util.randomSeed x
 }

d).util.setRandomSeed
 Set the random seed to an explicit int/long or auto-seed if unset
 q) .util.setRandomSeed[]
 q) .util.setRandomSeed 42

.util.posArg0:{[name;p;default;lst] enlist[(`posArg0;name;p;default)],$[not all 10h=type @'lst;lst;enlist lst] }
.util.optArg0:{[name;p;default;lst] enlist[(`optArg0;name;p;default)],$[not all 10h=type @'lst;lst;enlist lst] }

.util.arg:{[allArgs]
 t:update pos:i from([]args: -1_allArgs);
 t:update mode:args[;0] from t;
 t:update name:args[;1] from t;
 t:update trans:{r:x 2;$[type[r] in -10 -11h;r$;r]}@'args from t;
 t:update default:{x 3}@'args from t;
 t:update print:count[i]#enlist "%name%" from t where mode=`posArg0;
 t:update print:count[i]#enlist "--%name% %default%" from t where not mode=`posArg0;
 args:last allArgs;
 if[0=count args;:exec name!default from t];
 n:count args;
 flagIdx:where {[s] (10h=type s) and (0<count s) and "-"=first s}@'args;
 flagIdx:flagIdx where (flagIdx+1)<n;
 optInd:0 1 +/:flagIdx;
 optArgs:args optInd;
 optArgs:{(`$1_/:x)!y} . $[0=count optArgs;(();());flip optArgs];
 posArgs:args til[n] except raze optInd;
 t:update default:{[x;y]x y}'[trans;optArgs name] from t where name in key optArgs;
 posMask:t[`mode]=`posArg0;
 takeCnt:(count posArgs) & sum posMask;
 if[0<takeCnt;
  t:update default:{[x;y]x y}'[trans;takeCnt#posArgs] from t where {[cnt;w] w and @[count[w]#0b;;:;1b] cnt#where w}[takeCnt] mode=`posArg0;
  ];
 exec name!default from t
 }

d).util.arg
 Parse positional (.util.posArg0) and optional (.util.optArg0) CLI arguments into a typed dictionary
 q) .util.arg .util.posArg0[`pos1;`;`nopos1] .util.optArg0[`opt0;"J";0] ("arg0";"-opt0";"42")

.util.guid:{[x] x?0ng }

d).util.guid
 Generate x random GUIDs
 q) .util.guid 3

.util.guid0:{ first .util.guid 1 }

d).util.guid0
 Generate a single random GUID atom
 q) .util.guid0[]

.util.tmpSeq:0

.util.genTmpFolder:{[arg]
 if[max arg~/:(`;::);arg:()!()];
 if[not 99h=type arg;arg:()!()];
 .util.tmpSeq+:1;
 defaultUid:"t_",string[.z.i],"_",string["j"$.z.P],"_",string .util.tmpSeq;
 arg:(.bt.md[`uid] defaultUid),arg;
 arg:arg,.bt.md[`tmpPath] .self.userTmp;
 arg:arg,.bt.md[`path] .bt.print["%tmpPath%/%uid%"] arg;
 arg
 }

d).util.genTmpFolder
 Generate a unique temporary directory path dictionary (does not create the directory on disk)
 q) .util.genTmpFolder[]
 q) .util.genTmpFolder .bt.md[`uid] "custom_id"

.util.pcmd:{[x]
 a1:`;a2:`;
 x:first r:"||" vs x;
 if[2=count r;
  s:"~~" vs r 1;
  a1:`$trim s 0;
  if[2=count s;a2:`$trim s 1];
  ];
 s:"~~" vs x;
 if[2=count s;a2:`$trim s 1];
 `cmd`a1`a2!(s 0;a1;a2)
 }

d).util.pcmd
 Parse an embedded command string of the form "cmd || a1 ~~ a2" into `cmd`a1`a2
 q) .util.pcmd "str "
 q) .util.pcmd "str || a1 "
 q) .util.pcmd "str || a1 ~~ a2"
 q) .util.pcmd "str || ~~ a2"

.util.rpath:{[path]
 if[t0:(type path) in -10 10h;path:`$path];
 if[0>t1:type path;path:enlist path];
 path0:string path;
 w:where ":"=path0[;0];
 path0:`$@[path0;w;{1_x}];
 if[0>t1;path0:path0 0];
 if[t0;path0:string path0];
 path0
 }

d).util.rpath
 Strip leading ":" from hsym path symbol(s) or string
 q) .util.rpath `:foo/bar
 q) .util.rpath ":foo/bar"

.util.spath:{[path]
 if[t0:(type path) in -10 10h;path:`$path];
 if[0>t1:type path;path:enlist path];
 path0:string path;
 w:where not ":"=path0[;0];
 path0:`$@[path0;w;{":",x}];
 if[0>t1;path0:path0 0];
 if[t0;path0:string path0];
 path0
 }

d).util.spath
 Ensure leading ":" on path symbol(s) or string
 q) .util.spath `foo/bar
 q) .util.spath "foo/bar"

.util.sguid:{[num] `$first@'"-"vs/: string .util.guid num}

d).util.sguid
 Generate num short (8-char prefix) GUID symbols
 q) .util.sguid 5

.util.sguid0:{ first .util.sguid 1 }

d).util.sguid0
 Generate a single short GUID symbol atom
 q) .util.sguid0[]

.util.clip0:()!()
.util.clip0["w"]:"clip.exe < %path%"
.util.clip0["l"]:"xclip -selection clipboard < %path%"
.util.clip0["m"]:"pbcopy < %path%"

.c.e:{
 tmpFile:.util.genTmpFolder[];
 s:.Q.s2 r:value x;
 if[not 0=type s;s:enlist s];
 (file:hsym`$tmpFile`path) 1: "x"$"\n"sv {"/ ",x}@'s;
 cmd:.util.clip0[$[.self.os in key .util.clip0;.self.os;"l"]];
 @[system;.bt.print[cmd] tmpFile;{()}];
 hdel file;
 r
 }
