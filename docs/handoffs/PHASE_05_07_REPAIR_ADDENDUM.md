# Phase 5–7 Targeted Combat Repair Addendum

## Status

COMPLETE

Only REPAIR-C001, REPAIR-C002, and REPAIR-C003 from `docs/reviews/PHASE_05_07_REVIEW.md` were implemented. No Phase 8 or Phase 9 system was started.

## REPAIR-C001

`CombatController` now exposes the active airborne attack's data-driven gravity multiplier. `PrototypePlayer` passes that transient scalar into the existing generic movement simulation call; the movement controller still knows no combat type, attack ID, or character. The multiplier applies only while an eligible attack is active and restores to `1.0` at READY/invalid state.

Tests: TEST-C001-A through TEST-C001-F execute normal and attack-scoped motion, verify Butters/Void runtime differences, normal restoration, finite falling, and a changed resource multiplier affecting runtime output.

Controlled failure proof: temporarily returning `1.0` for every active attack made TEST-C001-B, TEST-C001-C, and TEST-C001-F fail (82 passed, 3 failed). The production return was restored.

## REPAIR-C002

`CombatController.terminate_slam_on_landing()` now resets only an active Slam to READY. `CombatComponent` deactivates its hitbox, and `PrototypePlayer` resolves this before applying ongoing Slam descent. The replicated combat state also becomes READY, ending local presentation/motion effects.

Tests: TEST-C002 covers floor-contact termination during STARTUP, ACTIVE, and RECOVERY, no remaining attack/hitbox source, no delayed termination, and a subsequent valid grounded attack.

Controlled failure proof: temporarily forcing the landing termination guard to return false made nine C002 checks fail (76 passed, 9 failed). The guard was restored.

## REPAIR-C003

The host now compares a client-reported grounded context with its known synchronized player state before attack selection. A mismatch is rejected before position application or `CombatController.request`; the host passes only its known state into attack selection. This remains a narrow localhost/LAN validation measure, not rollback or anti-cheat.

Tests: TEST-C003-A through TEST-C003-G cover compatible ground/air contexts, forged grounded/airborne mismatches, and the unchanged READY lifecycle after rejection. The two-process combat smoke additionally submits a forged airborne Slam request after the valid client attack; the host logs rejection and the harness asserts the dummy was resolved exactly twice.

Controlled failure proof: temporarily making the compatibility helper always return true made TEST-C003-D, TEST-C003-E/F, and TEST-C003-G fail (82 passed, 3 failed). The compatibility comparison was restored.

## Files Modified

- `player/movement/player_movement_controller.gd`
- `core/combat/combat_controller.gd`
- `core/combat/combat_component.gd`
- `player/player.gd`
- `prototype/rooms/combat_test_room.gd`
- `tests/test_runner.gd`
- `tests/integration/run_local_session_check.sh`

## Final Automated Test Result

```bash
XDG_DATA_HOME=/tmp/brother-chaos-repair-data XDG_CONFIG_HOME=/tmp/brother-chaos-repair-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd
```

PASS — **85 passed, 0 failed**. The pre-existing native runner shutdown resource/RID diagnostics remain a deferred review recommendation and were not changed in this targeted pass.

## Network Integration Result

```bash
XDG_DATA_HOME=/tmp/brother-chaos-repair-data XDG_CONFIG_HOME=/tmp/brother-chaos-repair-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh
```

PASS — capacity, deterministic identity, spawn, disconnect, host loss, host/client combat resolution, replicated dummy HP, forged grounded-state rejection, and no logged Godot errors.

## Temporary Mutations

All controlled-failure mutations were restored. No broken test or gameplay variant remains.

## Phase 8–9 Readiness

The three requested repairs are complete. This addendum does not authorize Phase 8 or Phase 9 work.
