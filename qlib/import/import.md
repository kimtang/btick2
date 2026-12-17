# `import` — Module Loader & Multi-Root Repository Registry

`import` (`qlib/import/import.q`) resolves, loads, and indexes kdb+ modules across all registered repositories and module roots (`qlib/` and `blib/`), and manages hierarchical JSON configuration loading via `.import.init`.

`import.q` is loaded last in the bootstrap chain (`self.q` → `doc.q` → `bt.q` → `import.q`) and automatically requires `os`, `util`, and `json`.

---

## Multi-Root Resolution (`qlib` and `blib`)

`.import.roots` defaults to `` `qlib`blib ``. When resolving a module symbol (e.g. `` `os `` or `` `tick ``), `.import.findMod` searches each configured repository in `.import.repository.con` across `.import.roots` in order:

| Input Form | Example | Resolution |
| --- | --- | --- |
| Single symbol | `` `os `` | Searches all repos × `.import.roots` for `os/os.q` |
| `repo.mod` | `` `btick2.os `` | Searches `btick2` × `.import.roots` for `os/os.q` |
| `mod.subfile` | `` `qtx.pool `` | Searches all repos × `.import.roots` for `qtx/pool.q` |
| `repo.root.mod[.sub]` | `` `btick2.blib.tick `` | Explicit repo + root + module (+ optional subfile) |
| `repo.mod.sub...` | `` `btick2.qtx.pool `` | Searches `btick2` × `.import.roots` for `qtx/pool.q` |
| `mod.sub.file` | `` `qtx.test.001 `` | Searches all repos × `.import.roots` for `qtx/test/001.q` |
| Dictionary | `` `repository`module`file!(`btick2;`os;"os.q") `` | Explicit dict (optional `` `root `` key; auto-detected if omitted) |
| Template string | `"%btick2%/qlib/self/self.q"` | Interpolated via `.bt.print` against `.import.repository.con` |

If a module name exists in more than one root inside the same repository (e.g. both `qlib/foo` and `blib/foo`), `.import.findMod` logs a warning and prefers the earlier root in `.import.roots`. Call `.import.checkCollisions[]` to audit all repositories for collisions.

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.import.roots` | Ordered symbol list of module root directories to search (default `` `qlib`blib ``). |
| `.import.repository.con` | Dictionary mapping repository symbol → normalized filesystem path. |
| `.import.module0.con` | History table of every loaded file (`arg`, `path`, `ltime0`, `ftime`, `dtime`, `cmd`, `error`). |
| `.import.findMod[repos;mod]` | Locate the first `(repository;root)` containing module directory `mod`. |
| `.import.checkCollisions[]` | Return any `(repo;lib)` pairs that exist in multiple roots within the same repo. |
| `.import.cpath[x]` | Resolve a symbol, dict, or template string into a `.q` file path; signals `'import_module_not_found:...` or `'import_repo_not_found:...` on unknown targets. |
| `.import.require[x]` | Idempotently load one or more modules (skips files already loaded cleanly). Call with `[]` to view load history. |
| `.import.module[x]` | Load (always reloading) one or more modules. Call with `[]` to view load history. |
| `.import.summary[repo]` | Scan `.q` files across all `.import.roots` in `repo` (or all repos if `[]`), respecting `.dignore`, and return `.doc.conLib` sorted by `` `repo`root`lib ``. |
| `.import.getConfig[name]` | Resolve config name (default `.import.json`) to `` `name`path `` under `.self.home`. |
| `.import.init[]` | Load `.import.json` and transitive `dependsOn.config` files (cycle-safe, malformed-JSON-safe), populate `.import.repository.con`, and deep-merge `.import.config`. |
| `.import.pconfig[dict]` | Convert nested config dict with typed leaf keys (`j`, `s`, `f`, etc.) into typed kdb+ values. |
| `.import.status[]` | Return `` `healthy `` if both `.import.module0.con` and `.bt.history` have zero errors, else `` `error ``. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib import test
q qtx.q -repo btick2 -lib import coverage
```
