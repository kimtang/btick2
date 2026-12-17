
d)lib %repo0%/blib/%name%/%name%.q
 Plant-process behaviour plugin %name% hooked into .action.init.
 q) .import.require `%name%

.%name%.summary:{ select from .bt.behaviours where sym like ".%name%.*" }

d).%name%.summary
 Show behaviours registered by %name%
 q) .%name%.summary[]

.bt.add[`.action.init;`.%name%.init]{[allData]
 / implement process startup behaviour here
 }
