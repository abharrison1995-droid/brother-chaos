# BROTHER CHAOS — PHASE 10 REPAIR ADDENDUM

## Status

PARTIAL

This closure pass materially strengthens Phase 10 validation, but it does not
authorize Phase 11 or Phase 12. The items explicitly listed as incomplete
below remain open; this status is intentionally not upgraded to COMPLETE.

## REPAIR-E001

### Runtime enemy fixture

Added `RuntimeEnemyFixture`, a physics-capable test node that instantiates the production `BasicMeleeEnemy` and player scenes with a real collision floor and shared hitbox/hurtbox result bridge.

### Chase/facing

`TEST-E001-RUNTIME chase moves/faces toward ACTIVE target` advances the instantiated enemy and confirms pursuit position, facing, and CHASE state.

### Ledge

`RuntimeEnemyFixture` now starts with a real collision gap. The production
enemy pursues a target beyond it, stops at the edge via its real forward/down
floor ray, then resumes chase when a physical bridge floor is enabled.

### Real player attacks

`CombatResultBridge` is the shared production room-result dispatch used by
`CombatTestRoom` and the runtime fixture. Ground, aerial normal, and Slam
tests therefore exercise player hitbox → room-result dispatch → enemy health /
reaction. The direct-reaction tests remain explicitly limited to launch and
reaction behaviour.

### Launch cap/landing/reset

The fixture now reaches the launch cap through real enemy reactions, falls and
lands on its collision floor, observes production grounded logic clear the
counter, then verifies a fresh Upperclaw launches again. No test assigns
`enemy.launch_count = 0`.

### Death cleanup

Production-scene tests cover death during STARTUP and ACTIVE, continue past the
original attack timings, and assert no later room damage. They also cover a
dead-respawn timer interrupted by reset without a duplicate instance or stale
combat.

### Controlled failure proofs

Performed and restored: forced-positive floor probe fails ledge stop;
disabled pursuit fails chase resume; severed room result dispatch fails the
ground full-path test; disabled landing counter reset fails fresh-launch; and
disabled hitbox shutdown fails the ACTIVE ghost-hit test. A reset-field
mutation was attempted but did not fail the current harness assertion, so it
is not claimed as a completed proof.

## REPAIR-E002

### Client-owned player → enemy

`--enemy-smoke` now requires a client-owned Void attack request, host room
resolution / enemy HP change, and a client-side replicated enemy
`hp_changed=true` convergence log.

### Both-down full enemy reset

`--enemy-reset-smoke` dirties enemy HP, position, velocity, target, state,
launch count, and combat before both players are DOWNED. The host asserts an
immediate clean reset with one instance; the client asserts a clean replicated
state and one instance.

### Active Lick Revive + enemy

`--enemy-lick-smoke` uses actual player revive hold, reports nonzero channel
progress while the enemy targets the ACTIVE Void, then requires the real enemy
hitbox/room player-damage path to DOWN Void. It verifies both-down reset clears
the revive channel and enemy combat state with one instance on both peers.

### Survivor down during channel

Covered by `--enemy-lick-smoke` as described above.

### Retarget after revival

Still open: there is no dedicated two-process successful-revive then ordinary
nearest-target/hysteresis runtime assertion.

### Two-process evidence

`bash -n tests/integration/run_local_session_check.sh` passed. The complete existing two-process harness, including the extended enemy smoke, passed with localhost permission.

## REPAIR-E003

### Death during STARTUP

Covered by production-scene runtime test, including no delayed room hit after
the original startup/active window.

### Death during ACTIVE

Covered by the runtime fixture test: combat returns READY and the production hitbox is inactive after death.

### Reset during ACTIVE

The reset smoke dirties an ACTIVE combat lifecycle before both-down reset and
asserts immediate READY/inactive-hitbox cleanup. A separate long-tail ghost-hit
assertion specifically after both-down ACTIVE reset remains open.

### Respawn/reset race

Covered by the production-scene dead-respawn/reset race test. It advances well
beyond the original deadline and verifies the existing instance remains clean.

### Single-instance invariant

Covered for dead-respawn/reset in the runtime fixture and for both-down reset
on host/client in the two-process smoke.

## Files Added

- `tests/runtime_enemy_fixture.gd`
- `core/combat/combat_result_bridge.gd`
- `docs/handoffs/PHASE_10_REPAIR_ADDENDUM.md`

## Files Modified

- `tests/test_runner.gd`
- `prototype/rooms/combat_test_room.gd`
- `tests/integration/run_local_session_check.sh`
- `prototype/enemies/basic_melee_enemy.gd`
- `core/combat/combat_component.gd`

## Automated Tests

`XDG_DATA_HOME=/tmp/brother-chaos-e-repair-data XDG_CONFIG_HOME=/tmp/brother-chaos-e-repair-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`

PASS — **168 passed, 0 failed**. Known native teardown diagnostics remain after successful exit.

## Integration Harness

`XDG_DATA_HOME=/tmp/brother-chaos-p10-repair-integration-data XDG_CONFIG_HOME=/tmp/brother-chaos-p10-repair-integration-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`

PASS — including client enemy-HP convergence, dirty enemy both-down reset, and
live Lick-pressure reset scenarios. Deterministic positioning proves
localhost authority/state integration, not game feel.

## Temporary Mutations

No broken mutation was retained. The reset-field controlled-failure proof
remains outstanding because its attempted mutation did not fail the harness.

## Scope

No Phase 11+ gameplay was added. This addendum intentionally records the remaining Phase 10 validation work rather than self-authorizing it as complete.
