---
name: btviz-graphs
description: Regenerate or drift-check Mermaid behaviour graphs via btick2 btviz whenever behaviours (.bt.add, .bt.addDelay, .bt.addIff, .bt.addCatch, .bus.sendTweet), blib plugins, or plant/*.json process libs are added or modified in btick2.
---

# `btviz-graphs` — Behaviour Graph Refresh Skill (`btick2`)

Use this skill proactively after introducing or modifying any `bt.q` behaviour wiring (`.bt.add`, `.bt.addOnlyBehaviour`, `.bt.addDelay`, `.bt.addIff`, `.bt.addCatch`, `.bus.sendTweet`) or `blib` plugin in `btick2`, and whenever the user asks to visualize, update, or drift-check behaviour diagrams.

## Defaults

- **Plumbing filter:** `-Plumbing hide` (use `compact` to show ops plumbing in a collapsed subgraph, or `show` to expand everything).
- **Layout direction:** `-Dir TD` (use `LR` on request; cross-process plant choreography is always `LR`).
- **Target docs:** Updates only the `## Behaviour Graphs` section inside `blib/<lib>/<lib>.md`, preserving all surrounding prose (including trailing `## Testing` sections).

## Workflow

### 1. New `blib` plugin check
If you created a brand-new `blib/<lib>/` plugin, ensure it is registered in `.btviz.blibCatalog` (and default `scanNss` if it has imperative bus emitters) in `qlib/btviz/btviz.q`, and add `<lib>` to `$allLibs` in `scripts/refresh_btviz.ps1`.

### 2. Refresh target `blib` graph(s)
From `btick2/src` (use `-ExecutionPolicy Bypass` on Windows):

```powershell
# Refresh a single modified blib (fast)
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1 -Lib sched

# Refresh multiple blibs
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1 -Lib tick,hk

# Refresh all 11 blib docs
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1

# Non-default plumbing or direction on demand
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1 -Lib ctrl -Plumbing compact -Dir LR
```

### 3. Drift-check (CI / pre-commit)
Exits non-zero without editing files if any `blib/*/*.md` graph is stale:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1 -Check
```

### 4. Optional `btick2` plant report
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh_btviz.ps1 -Plant cdb -Out reports/cdb_btviz.md
```

### 5. Verify
- Check `git diff -- blib/` to confirm only the intended `## Behaviour Graphs` Mermaid blocks changed and all prose/`## Testing` sections remain intact.
- If `qlib/btviz/btviz.q` changed, run:
  ```powershell
  q qtx.q -repo btick2 -root qlib -lib btviz test
  ```
- Note: On Windows, `q.exe` requires access to the KDB-X CE license (`kc.lic`), so invoke `refresh_btviz.ps1` / `q` with `BypassSandbox: true` if sandboxed execution reports `'license error`.
