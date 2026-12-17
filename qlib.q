if[0=count getenv`btick2;-2"ERROR: environment variable 'btick2' is not set";exit 1];
if[not `btick2 in key `.self;system"l ",getenv[`btick2],"/qlib/self/self.q";];
if[not `summary in key `.doc;system"l ",.self.btick2,"/qlib/doc/doc.q";];
if[not `action in key `.bt;system"l ",.self.btick2,"/qlib/bt/bt.q";];
if[not `con in key `.import.repository;system"l ",.self.btick2,"/qlib/import/import.q";];
