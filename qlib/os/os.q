
d)lib %btick2%/qlib/os/os.q
 Library for filesystem tree traversal and recursive deletion.
 q) .import.require `os

.os.normHsym:{[x]
 if[10h=abs type x;x:`$.self.normPath x];
 if[-11h=type x;x:`$.self.normPath string x];
 if[not ":"=first string x;x:hsym x];
 x
 }

.os.normIgnore:{[ignore]
 if[11h=abs type ignore;ignore:string ignore];
 if[10h=type ignore;ignore:enlist ignore];
 {[s]
  if[0=count s;:s];
  s:.self.normPath s;
  if[not ":"=s 0;:":",s];
  s
  }@'ignore
 }

.os.treeIgnore0:{[ignore;t]
 s:update ksym:key each fullPath,kparent:child from t;
 mnum:max t`child;
 s:select from s where not fullPath ~' ksym;
 s:update knum:count@'ksym,kfullPath:fullPath{.Q.dd[x]@/:y}'ksym from s;
 s:update kchild:knum{y + til x}'(1+mnum + 0^prev sums knum ) from s;
 s:cols[t]#ungroup select sym:ksym,parent:kparent,fullPath:kfullPath,child:kchild from s;
 select from s where not max fullPath like/:ignore
 }

.os.treeIgnore:{[ignore;x]
 x:.os.normHsym x;
 t:enlist `sym`parent`child`fullPath!(x;0;0;x);
 if[()~key x;:0#t];
 ignore:.os.normIgnore ignore;
 raze .os.treeIgnore0[ignore] scan t
 }

d).os.treeIgnore
 Return all files and folders under a root directory excluding patterns matching ignore
 q) .os.treeIgnore[1#`abc] `:.
 q) .os.treeIgnore["*/test*"] `:anyFolder

.os.tree:.os.treeIgnore[1#`]

d).os.tree
 Return all files and folders recursively under a root directory
 q) .os.tree `:.
 q) .os.tree `:anyFolder

.os.treeIgnoren:{[ignore;n;x]
 x:.os.normHsym x;
 t:enlist `sym`parent`child`fullPath!(x;0;0;x);
 if[()~key x;:0#t];
 ignore:.os.normIgnore ignore;
 raze (.os.treeIgnore0[ignore])\[n;t]
 }

d).os.treeIgnoren
 Return files and folders up to depth n under a root directory excluding patterns matching ignore
 q) .os.treeIgnoren["*/.git*";2] `:.

.os.treen:.os.treeIgnoren[1#`]

d).os.treen
 Return files and folders up to depth n under a root directory
 q) .os.treen[2] `:.
 q) .os.treen[2] `:anyFolder

.os.hdel:{[path]
 p:.os.normHsym path;
 if[()~key p;:0#`];
 allFiles:.os.tree p;
 hdel@'reverse allFiles`fullPath
 }

d).os.hdel
 Recursively delete a file or folder together with all its contents (no-op if path does not exist)
 q) .os.hdel `:anyFolder
 q) .os.hdel "anyFolder"
