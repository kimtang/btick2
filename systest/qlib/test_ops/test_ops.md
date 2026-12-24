# `test_ops` — Live Ops Control Plane System Test

End-to-end 8-process system test (`systest/plant/test_ops.json`, ports `46801–46809`) verifying `blib/ctrl`, `blib/hk`, and `blib/watch` against a live `admin` plant:

1. **Boot & Adoption:** Starts `bus`, `tick`, `rdb`, `replay`, `hdb`, `ctrl` (co-loading `watch`), `hk`, and `worker`; verifies `ctrl` adopts all running sibling KDB+ processes and `hk` discovers `admin` disk usage.
2. **Crash -> Auto-Restart & `ctrl_event` Persistence:** Kills `admin.worker` OS PID directly, verifies `admin.ctrl` detects the crash and automatically respawns `admin.worker` with a new PID, and checks `ctrl_event` persisted in `admin.rdb`.
3. **Maintenance Mode Suppression:** Places `admin.worker` in `.ctrl.maint[\`admin.worker; 1b]`, kills its PID, verifies `ctrl` does not restart it while in `MAINT`, then exits `MAINT` and verifies `ctrl` brings it back up.
4. **Post-EOD `.hdb.reload` Housekeeping & Safety Gate:** Seeds verified HDB partitions and an un-EOD'd date under `admin` dataDir, triggers `.hdb.reload` over the live bus, verifies mid-age logs are compressed, expired archives & staging are pruned, un-EOD'd logs are untouched (`skip_no_hdb`), and `hk_event` + `disk_usage` arrive in `admin.rdb`.
5. **Live KPI Watchdog (`watch`):** Injects a synthetic `berror` spike into `admin.tick` -> `admin.rdb`, verifies `watch` detects the breach over managed `.hopen`, respects `persistSec` & `cooldownSec`, and publishes `watch_alert` into `admin.rdb`.
