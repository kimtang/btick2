# `repository` — Repository, Module & Config Scaffolding

`repository` (`qlib/repository/repository.q`) scaffolds new `btick2` repositories, `qlib/` general libraries, `blib/` plant-process behaviour plugins, C++ extensions, and manages JSON config files under `.self.home`.

---

## API Reference

| Function | Signature | Description |
| --- | --- | --- |
| `.repository.summary` | `[]` | Return `.import.allConfig`. |
| `.repository.showAllRepository` | `[]` | List all repositories declared across loaded configs (`from0`, `name`, `path`). |
| `.repository.createRepository` | `[name;path]` | Scaffold a new repository from `template/repository`. |
| `.repository.initProject` | `[name;path;opts]` | Scaffold a complete self-contained project repo (`qlib/<name>`, `blib/<name>_proc`, `plant/<name>.json`, local `<name>.json` config, `.gitignore`, `README.md`, with optional `register:1b` into `btick2Home/default.json`). |
| `.repository.createLib` | `[repo;libName]` | Scaffold a new `qlib/<libName>/` module (`<name>.q`, `<name>.md`, `.dignore`, `test/001.q`) in a registered repo symbol or direct filesystem path. |
| `.repository.createBlib` | `[repo;libName]` | Scaffold a new `blib/<libName>/` `.action.init` behaviour plugin in a registered repo symbol or direct filesystem path. |
| `.repository.createCpp` | `[name;path]` | Scaffold a C++ extension repository from `template/cpp`. |
| `.repository.createDefaultConfig` | `[]` | Load `template/config/default.json` as a kdb+ dictionary. |
| `.repository.saveConfig` | `[cfgName;cfg;opt]` | Write `cfg` to `.self.home/<cfgName>.json`. `opt` accepts `` `mode `` of `` `deepMerge `` (default), `` `replace ``, or `` `new `` (fails if file exists). |

---

## Testing

```bat
q qtx.q -repo btick2 -lib repository test
q qtx.q -repo btick2 -lib repository coverage
```
