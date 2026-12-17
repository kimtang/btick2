
.import.require`qlang;

d)lib %btick2%/qlib/json/json.q
 Typed JSON encoding/decoding helpers preserving kdb+ types via dotted key suffixes (.j, .J, .s, .S, .d, .q, etc.).
 q) .import.require `json

.json.nul:()!()

.json.ap:{[k;v;tail]
 d:(1#k)!enlist v;
 (1#`.ignoreMe598) _ d,tail,(1#`.ignoreMe598)!enlist{}
 }

d).json.ap
 Prepend a key-value entry to a dictionary while preserving general value list type
 q) .json.ap[`a;1;.json.ap0[`b;"hello"]]

.json.ap0:{[k;v] .json.ap[k;v;.json.nul] }

d).json.ap0
 Create a single-entry dictionary with general value list type
 q) .json.ap0[`a;42]

.json.atoms:update t:"r" from .qlang.atoms where ind=-20

.json.summary:{ .json.atoms }

d).json.summary
 Return the .json.atoms type mapping table
 q) .json.summary[]

.json.kj:(exec (-100h,abs ind)!("q",upper t) from .json.atoms),exec ind!t from .json.atoms
.json.jk:{value[x]!key x} .json.kj

.json.j:{[json]
 if[(not 99h=type json) or 0=count json;:()!()];
 json:.util.ctable json;
 json:update p:{(({v!v:value x} .json.kj),("Cfb"!"   ")) .json.kj type x}@'v from json;
 .util.cdict select sym:sym{[sym;p] if[null p;:sym];(-1_sym),.Q.dd[last sym;p]}'p,v from json
 }

d).json.j
 Annotate leaf dictionary keys with kdb+ type suffixes (.j, .J, .s, etc.) for lossless JSON serialization
 q) .json.j `a`b`c!(1j;`sym;2025.01.01)

.json.cast:{[p;v]
 c:first string p;
 isStr:(10h=abs type v) or $[0h=type v;$[0<count v;10h=type first v;0b];0b];
 if[isStr and "c"=lower c;:v];
 $[isStr;upper c;lower c]$v
 }

.json.k:{[json]
 if[(not 99h=type json) or 0=count json;:()!()];
 json:.util.ctable json;
 valid:`$/:distinct value .json.kj;
 json:update p:{[valid;s] p:` vs last s; $[1<count p; (valid!valid) last p; `]}[valid]@'sym from json;
 json0:select ind:i,sym:{(-1_x),` sv -1_` vs last x:(),x}@'sym, v:.json.cast'[p;v] from json where not null p,not p in `R`r`q;
 json0:json0,select ind:i,sym:{(-1_x),` sv -1_` vs last x:(),x}@'sym, v:{reval parse x}@'v from json where p=`q;
 if[0=count json0;:.util.cdict select sym,v from json];
 .util.cdict (`sym`v#json0),select sym,v from json where not i in exec ind from json0
 }

d).json.k
 Decode a dictionary with typed key suffixes (.j, .J, .s, .d, .q, etc.) back into native kdb+ values
 q) .json.k `a`b.j`c.J`d.F`e.q!(1;2f;"13";"13";"til 10")
