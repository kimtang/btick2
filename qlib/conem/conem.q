
d)lib %btick2%/qlib/conem/conem.q
 Cross-platform console/terminal size detection and screen clearing helpers (Windows, Linux, macOS) with safe headless fallback.
 q) .import.require `conem

.conem.defaultSize:24 80

.conem.summary:{ .conem.windowSize[] }

d).conem.summary
 Return the current console window size (rows cols)
 q) .conem.summary[]

.conem.parseWin:{[lines]
 if[(not 0h=type lines) or 4>count lines;:.conem.defaultSize];
 lst:"J"$" " vs lines 3;
 lst:reverse lst where not null lst;
 if[(2<>count lst) or any lst<=0;:.conem.defaultSize];
 lst
 }

.conem.parseLin:{[lines]
 s:$[0h=type lines; $[0=count lines;"";first lines]; 10h=type lines; lines; ""];
 lst:"J"$" " vs trim s;
 lst:lst where not null lst;
 if[(2<>count lst) or any lst<=0;:.conem.defaultSize];
 lst
 }

.conem.windowSize0:()!()
.conem.windowSize0["w"]:{
 out:@[system;"powershell -NoProfile -Command \"&{(get-host).ui.rawui.WindowSize;}\"";{()}];
 .conem.parseWin out
 }
.conem.windowSize0["l"]:{
 out:@[system;"sh -c 'stty size 2>/dev/null || echo \"$(tput lines 2>/dev/null || echo 24) $(tput cols 2>/dev/null || echo 80)\"'";{()}];
 .conem.parseLin out
 }
.conem.windowSize0["m"]:.conem.windowSize0["l"]

.conem.windowSize:{
 .conem.windowSize0[$[.self.os in key .conem.windowSize0;.self.os;"l"]][]
 }

d).conem.windowSize
 Return console dimensions as a 2-long vector (rows cols), falling back to .conem.defaultSize in headless environments
 q) .conem.windowSize[]

.conem.blankScreen:{ s[1] cut (prd s:.conem.windowSize[])#" " }

d).conem.blankScreen
 Return a list of blank space strings matching the current console dimensions
 q) count .conem.blankScreen[]

.conem.clear:{ -1 .conem.blankScreen[]; }

d).conem.clear
 Clear the console screen by printing blank lines matching .conem.windowSize[]
 q) .conem.clear[]
