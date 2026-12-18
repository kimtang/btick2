
d)lib %btick2%/blib/tick/cdb.q
 HDB/CDB loader behaviour plugin: loads or reloads the on-disk HDB at startup and upon .replay.eod notifications.
 q) .import.require `tick.cdb

.bt.add[`.action.init;`.tick.cdb.init]{[process;proc0;schema]
 .tick.cdb:.bt.print["%dataDir%/%env%/cdb"] proc0;
 .tick.cwd:"";
 .tick.replay:exec luid from process where `tick.replay in/:lib, env=proc0`env;
 }

.bt.addIff[`.tick.loadHdb]{ if[not all `cdb`cwd in key `.tick;:0b]; not ()~key hsym `$ $[.tick.cwd~"";.tick.cdb;"."] }

.bt.add[`.tick.cdb.init`.replay.eod;`.tick.loadHdb]{
 dbpath:$[.tick.cwd~"";.tick.cdb;"."];
 system "l ",dbpath;
 .tick.cwd:.tick.cdb;
 }

.bt.addIff[`.replay.eod]{[payload] if[not `replay in key `.tick;:0b]; payload:raze payload; any .tick.replay in payload`luid }
.bt.add[`;`.replay.eod]{[allData]}
