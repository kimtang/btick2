d)lib %btick2%/qlib/repository/repository.q
 Scaffolding and configuration helpers for btick2 repositories, qlib libraries, blib behaviour plugins, and JSON configs.
 q) .import.require `repository

.import.require`os;

.repository.summary:{ .import.allConfig }

d).repository.summary
 Return the currently loaded configuration table (.import.allConfig)
 q) .repository.summary[]

.repository.showAllRepository:{
 raze {[row]
  t:.import.extRepo row`cfg;
  if[0=count t;:flip`from0`name`path!(`$();`$();())];
  update from0:count[t]#row`name from t
  }@'.import.allConfig
 }

d).repository.showAllRepository
 Return all repositories declared across loaded configs in .import.allConfig
 q) .repository.showAllRepository[]

.repository.copyTemplate:{[orig;newPath;arg]
 orig:.self.normPath orig;
 newPath:.self.normPath newPath;
 if[not ":"=first orig;orig:":",orig];
 if[not ":"=first newPath;newPath:":",newPath];
 allFiles:.os.tree orig;
 allFiles:select from allFiles where not child in parent;
 allFiles:update destination:{[orig;newPath;fullPath] ssr[;"__";"%"] ssr[fullPath;orig;newPath]}[orig;newPath;]@'string fullPath from allFiles;
 allFiles:update destination:`${[arg;destination] .bt.print[destination] arg}[arg]@'destination from allFiles;
 {[arg;x] x[`destination] 1: "x"$.bt.print["c"$read1 x`fullPath] arg}[arg]@'allFiles;
 allFiles
 }

.repository.createRepository:{[name;path]
 p:.self.normPath path;
 if[(0<count p) and ":"=first p;p:1_p];
 newPath:.bt.print[":%path%"] arg:`name`path`name0`repo`repo0!(name;p;"%",string[name],"%";name;"%",string[name],"%");
 .repository.copyTemplate[;newPath;arg] .bt.print[":%btick2%/qlib/repository/template/repository"] .self
 }

d).repository.createRepository
 Scaffold a new btick2-compatible repository from the repository template
 q) .repository.createRepository[`myrepo;":/path/to/myrepo"]

.repository.createCpp:{[name;path]
 p:.self.normPath path;
 if[(0<count p) and ":"=first p;p:1_p];
 newPath:.bt.print[":%path%"] arg:`name`path`name0`os0`type0!(name;p;"%",string[name],"%";"%os%";"%type%");
 .repository.copyTemplate[;newPath;arg] .bt.print[":%btick2%/qlib/repository/template/cpp"] .self
 }

d).repository.createCpp
 Scaffold a new C++ extension repository from the cpp template
 q) .repository.createCpp[`mycpp;":/path/to/mycpp"]

.repository.createLib0:{[root;repo;libName]
 inReg:(-11h=type repo) and repo in key .import.repository.con;
 path:$[inReg;hsym `$.import.repository.con repo;.os.normHsym repo];
 if[()~key path;'`.repository.not.found];
 rname:$[inReg;repo;last ` vs `$.self.normPath 1_string path];
 newPath:.bt.print["%path%/%root%/%name%"] arg:`name`path`repo`repo0`root!(libName;path;rname;"%",string[rname],"%";root);
 if[not ()~key hsym `$newPath;'`.repository.lib.exists];
 tdir:$[root=`blib;`blib;`lib];
 tmpl:.bt.print[":%btick2%/qlib/repository/template/%tdir%"] .self,.bt.md[`tdir] tdir;
 .repository.copyTemplate[tmpl;newPath;arg]
 }

.repository.createLib:{[repo;libName] .repository.createLib0[`qlib;repo;libName] }

d).repository.createLib
 Scaffold a new qlib library (module, md doc, .dignore, test/001.q) in a registered repo or filesystem path
 q) .repository.createLib[`:pathToRepository;`myLib]
 q) .repository.createLib[`btick2;`myLib]

.repository.createBlib:{[repo;libName] .repository.createLib0[`blib;repo;libName] }

d).repository.createBlib
 Scaffold a new blib plant-process behaviour plugin (.action.init hook, md doc, .dignore, test/001.q)
 q) .repository.createBlib[`:pathToRepository;`myPlugin]
 q) .repository.createBlib[`btick2;`myPlugin]

.repository.createDefaultConfig:{ .j.k "c"$read1 `$.bt.print[":%btick2%/qlib/repository/template/config/default.json"] .self }

d).repository.createDefaultConfig
 Read and return the default btick2 configuration template as a dictionary
 q) .repository.createDefaultConfig[]

.repository.saveConfig:{[repoName;config;opt]
 if[not 99h=type opt;opt:()!()];
 opt:(.bt.md[`mode]`deepMerge),opt;
 if[not (mode:opt`mode) in `replace`new`deepMerge;'`.repository.mode.notfound];
 if[not 99h=type config;'`.repository.config.notDictionary];
 arg:`name`path!(repoName;`$.bt.print[":%home%/%cfg%.json"] ((1#`cfg)!1#repoName),.self);
 karg:key arg`path;
 if[`new ~ mode;
  if[not ()~karg;'`.repository.mode.config.exists];
  :arg[`path] 1: "x"$.j.j config
  ];
 if[`replace ~ mode;:arg[`path] 1: "x"$.j.j config];
 if[()~karg;:arg[`path] 1: "x"$.j.j config];
 :arg[`path] 1: "x"$.j.j .util.deepMerge[.j.k "c"$read1 arg`path;] config
 }

d).repository.saveConfig
 Save a configuration dictionary to .self.home/<repoName>.json using mode `deepMerge (default), `replace, or `new
 q) .repository.saveConfig[`mycfg;.repository.createDefaultConfig[];.bt.md[`mode]`replace]
 q) .repository.saveConfig[`mycfg;.repository.createDefaultConfig[];.bt.md[`mode]`new]
 q) .repository.saveConfig[`mycfg;.repository.createDefaultConfig[];()!()]
