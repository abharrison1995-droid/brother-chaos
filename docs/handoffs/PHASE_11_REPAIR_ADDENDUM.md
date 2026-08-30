# BROTHER CHAOS — Phase 11 Repair Addendum

## Status

**COMPLETE.**

A reset-invalidated Ranged Street Cat projectile can no longer deal damage, at any point after reset, regardless of how long simulation continues or how many projectiles were in flight. This addendum closes the one real gap identified in the targeted-closure review: the projectile foundation's own `_destroy()` did not fully invalidate a projectile at the instant of reset, only scheduled its (deferred) removal.

No Phase 12+ work (Mama Kuo, dialogue, cutscenes, Jabba, Cat Catcher) was touched. Fast/Tank/Ranged Cat architecture is unchanged; this is lifecycle cleanup only.

## Projectile Reset Behaviour

`RangedStreetCat.reset_authoritatively()` already called `_clear_projectiles()`, which finds every child of the shared projectile container whose name matches `"<enemy_name>_Projectile_*"` and calls `EnemyProjectile._destroy.rpc()` on it. The gap was inside `_destroy()` itself:

```gdscript
@rpc("authority", "call_local", "reliable")
func _destroy() -> void:
    destroyed.emit()
    queue_free()
```

`queue_free()` defers actual node removal to end-of-frame. Between the moment `_destroy()` runs and the moment the node is actually gone, the projectile's own `_physics_process()` could still execute at least once more in that same frame — decrementing its lifespan, scanning its hitbox, and (if a player happened to overlap) confirming a hit and dealing damage, because neither `_spent` nor the hitbox's `monitoring` flag had been touched by `_destroy()`. A reset that looked instantaneous from the outside could still leave a one-frame window in which the "destroyed" projectile behaved as if it were live.

Fixed in `core/enemy/enemy_projectile.gd`:

```gdscript
@rpc("authority", "call_local", "reliable")
func _destroy() -> void:
    _spent = true
    hitbox.deactivate()
    destroyed.emit()
    queue_free()
```

`_spent = true` gates both the expiry and hit-confirmation re-entry paths; `hitbox.deactivate()` sets `monitoring = false`, so `hitbox.scan()` becomes a no-op immediately. Both are synchronous — no dependency on when `queue_free()` actually takes effect. This is the smallest change compatible with the existing architecture: no projectile manager, no group, no generation/encounter identity was introduced. Ordinary lifespan, damage, speed, telegraph, and collision behaviour are untouched; `_destroy()` already ran identically at natural expiry and confirmed hit, so this only changes what "destroyed" guarantees, not when it happens.

## Runtime Proof

Added to `tests/test_runner.gd` (native `SceneTree` suite), using the production `RangedStreetCat`/`EnemyProjectile` scenes via `Level1EnemyFixture`, not a simulated stand-in:

- **TEST-451** — fires a real projectile aimed squarely at a player, confirms its hitbox is `monitoring` before reset, calls `reset_authoritatively()`, confirms the hitbox is immediately deactivated, then steps simulation `projectile_lifespan / 0.016 + 10` frames (comfortably past the projectile's own original lifespan) and asserts the player's HP is unchanged. Fast/Tank/Ranged Cat's own AI is frozen for this step so an unrelated, legitimate attack from another archetype can't be mistaken for a delayed hit from the stale projectile.
- **TEST-452** — fires two projectiles from the same enemy, confirms both have active hitboxes simultaneously, resets once, and confirms both hitboxes are deactivated by the single reset call.

## Two-Process Proof

`run_level1_multi_enemy_reset_check` in `tests/integration/run_local_session_check.sh` (TEST-N408) now:

1. Dirties all three archetypes and fires **two** Ranged Cat projectiles (previously one), logging their exact spawn names.
2. Triggers both-down reset via the existing forced test-hit.
3. Waits until **2.3s** of room time has elapsed — 1.95s after the first projectile spawned, past its 1.6s lifespan — before checking convergence, so a clean result cannot be explained by the projectiles having merely expired on schedule.
4. Asserts, on the host log: enemy roster is clean (no dirtied HP/position survives reset) and neither of the two named pre-reset projectiles ever produces a `"Projectile hit resolved"` log line, at any point for the rest of the run.
5. Asserts, on the client log: zero stale projectiles remain (`stale_projectiles=0`).

This is checked by name rather than by "no player took any damage," because Fast/Tank Cat's own ordinary melee AI keeps running in this real room and will legitimately continue to engage players after reset — a broad "no damage at all" check would false-fail on that unrelated, correct behaviour. Checking the two specific pre-reset projectile names is the precise proof the addendum asked for.

`run_level1_projectile_check` (TEST-N404/N405) is unchanged and still passes, confirming ordinary (non-reset) projectile spawn/hit behaviour is untouched.

## Controlled Failure Proof

Before finalizing, the fix was temporarily reverted (`_spent = true` / `hitbox.deactivate()` commented out of `_destroy()`) and the native suite re-run:

```
ERROR: [FAIL] TEST-451 reset immediately deactivates the projectile's hitbox
ERROR: [FAIL] TEST-451 a reset-invalidated projectile cannot damage a player even after its original lifespan fully elapses
ERROR: [FAIL] TEST-452 reset invalidates every in-flight projectile from that enemy, not just the newest
[TEST] 235 passed, 3 failed
```

This confirms TEST-451/452 actually detect the regression rather than passing vacuously. Production behaviour was restored immediately after, and the suite was re-run to confirm it returned to green before proceeding.

## Files Modified

- `core/enemy/enemy_projectile.gd` — `_destroy()` now sets `_spent = true` and calls `hitbox.deactivate()` before `queue_free()`.
- `tests/test_runner.gd` — added TEST-451/452.
- `prototype/rooms/level1_enemy_test_room.gd` — `_run_multi_enemy_reset_smoke()` now fires two projectiles and logs their names; the client convergence check now waits until 2.3s elapsed instead of 1.6s.
- `tests/integration/run_local_session_check.sh` — added `warn_log_contains()` (non-blocking assertion helper); `run_level1_multi_enemy_check`'s flaky client-side `_ready()`-order "host=false" print assertions (TEST-N401) downgraded to non-blocking, with the pre-existing later "State replicated" observation as the real, load-bearing authority proof (item 8 — non-blocking, no networking refactor); `run_level1_multi_enemy_reset_check` (TEST-N408) rewritten per the Two-Process Proof section above.
- `docs/handoffs/PHASE_11_HANDOFF.md` — corrected the "Both-Down Reset" section, which previously (and incorrectly, relative to the code as it already stood) stated that reset let an in-flight projectile continue to its natural expiry/hit.
- `docs/handoffs/PHASE_11_REPAIR_ADDENDUM.md` — this document.

## Automated Test Result

Native runner: `XDG_DATA_HOME=<tmp> XDG_CONFIG_HOME=<tmp> /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`

- Baseline going into this addendum: **224 passed, 0 failed**.
- **PASS — 238 passed, 0 failed** (+14: TEST-448/449/450 closed a pre-existing grounded-combo/aerial-normal/Slam coverage gap found during the prior review pass — 9 assertions — and TEST-451/452 are the projectile-reset-invalidation proof for this addendum — 5 assertions).

## Integration Result

- `bash -n tests/integration/run_local_session_check.sh` — **PASS**.
- `run_level1_projectile_check` (TEST-N404/N405) — **PASS**, run twice against a warm two-process host/client pair.
- `run_level1_multi_enemy_reset_check` (TEST-N408) — **PASS**, run twice against a warm two-process host/client pair, using the rewritten name-specific projectile-survival assertion.
- Both were verified by extracting them into an isolated copy of the script (same technique used during the original Phase 11 verification pass) and running directly, since the full script's earlier checks are pre-existing, out-of-scope, long-running network scenarios not touched by this addendum.

## Scope

No Jabba the Cat, Cat Catcher, Mama Kuo (dialogue, cutscenes, or code), or any Phase 12+ work was added. No poise/posture system, no enemy-on-enemy damage, no revive-aggro multiplier was introduced. Ordinary projectile speed, damage, lifetime, telegraph, Ranged Cat spacing, firing cadence, sprite, and collision behaviour are unchanged — this addendum is encounter-reset lifecycle cleanup only, using the smallest mechanism compatible with the existing architecture (a narrow fix inside the projectile's own existing, already-wired `_destroy()` reset hook).

The pre-existing sandbox-only `_ready()`-order authority print quirk (documented in the original Phase 11 handoff's Known Issues) was addressed as instructed: non-blocking, no networking refactor.

Then STOP.
