# `compute` — Persistent Multi-Process Worker Pool

`compute` (`qlib/compute/compute.q` + `compute_thread.q`) manages a persistent pool of child `q` worker processes (spawned via `pm3`) that connect back to the coordinator over async kdb+ IPC, execute queued tasks in parallel, invoke per-task callbacks, and cleanly mark in-flight tasks `worker_disconnected` if a worker exits unexpectedly.

---

## API Reference

| Symbol | Description |
| --- | --- |
| `.compute.start[n]` | Start the pool with `n` workers (requires `\p > 0`; signals `'compute.noPort` otherwise). |
| `.compute.stop[]` | Gracefully shut down all workers and clear `.compute.thread`. |
| `.compute.addTask[tbl]` | Enqueue tasks (`task`, optional `uid`, `cbk`) and dispatch immediately to idle workers. |
| `.compute.addTask0`..`3` | Convenience wrappers for single task, task list, `(uids;tasks)`, and `(uids;tasks;cbks)`. |
| `.compute.initThread[cmd]` | Broadcast an initialization expression to all connected workers. |
| `.compute.summary[]` | Summarize waiting vs done task counts and durations in `.compute.con`. |
| `.compute.idleThreads[]` | Return connected workers not currently executing an in-flight task. |
| `.compute.reset[]` | Clear `.compute.con`. |

---

## Testing

```bat
q qtx.q -repo btick2 -lib compute test
q qtx.q -repo btick2 -lib compute coverage
```
