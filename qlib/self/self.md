# self — Runtime & OS Environment Bootstrap

`qlib/self/self.q` is the very first module loaded by `qlib.q` (before `doc.q`, `bt.q`, and `import.q`). It detects the host OS, normalizes paths to forward slashes, and resolves core directories for the current kdb+ process.

## Loading

Loaded automatically by `\l qlib.q` when `.self.btick2` is unset.

```q
\l qlib.q
.self.os      / "w" (Windows), "l" (Linux), or "m" (macOS)
.self.mode    / `user (default) or `proc (set by CLI entrypoints before \l qlib.q)
```

## Exported Variables

| Variable | Description |
|---|---|
| `.self.btick2` | Normalized path from `btick2` environment variable |
| `.self.mode` | Execution mode (`user` by default; `proc` for CLI scripts like `qtx.q`, `pm2.q`, `action.q`) |
| `.self.zo` | Raw `.z.o` OS symbol (e.g. `` `w64 ``, `` `l64 ``) |
| `.self.os` | Single-character OS family (`"w"`, `"l"`, `"m"`) |
| `.self.home` | Active btick2 config directory (`btick2Home` env override, else `<USERPROFILE|HOME>/.config/btick2`) |
| `.self.cwd` | Normalized working directory at startup |
| `.self.userTmp` | Normalized temporary directory (`TEMP`/`TMP` on Windows, `TMPDIR`/`/tmp` on Unix) |

## Functions

| Function | Signature | Description |
|---|---|---|
| `.self.normPath` | `[p]` | Converts backslashes to `/`, unwraps 1-element string lists, and strips trailing `/` (preserving `/` and `C:/`). |
| `.self.getHome` | `[]` | Resolves btick2 config directory (honors `btick2Home` env override). |
| `.self.getUserTmp` | `[]` | Resolves OS temporary directory cleanly across Windows, Linux, and macOS. |
| `.self.getCwd` | `[]` | Returns current working directory as a normalized flat string (`10h`) on all platforms. |

## Testing

```bat
q qtx.q -repo btick2 -lib self test all
q qtx.q -repo btick2 -lib self coverage
```
