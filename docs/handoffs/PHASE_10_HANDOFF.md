# BROTHER CHAOS — PHASE 10 HANDOFF

## Status

COMPLETE

## Summary

Implemented one host-authoritative, greybox BasicMeleeEnemy and integrated it with the existing player combat, health, DOWNED, reset, and revive systems. No Phase 11+ work was added.

## Files added

- `core/enemy/enemy_state.gd`
- `core/enemy/enemy_profile.gd`
- `core/enemy/enemy_health_component.gd`
- `core/enemy/enemy_brain.gd`
- `data/enemies/basic_melee_attack.tres`
- `data/enemies/basic_melee_enemy_profile.tres`
- `prototype/enemies/basic_melee_enemy.gd`
- `prototype/enemies/basic_melee_enemy.tscn`
- `docs/architecture/prototype_004_basic_enemy_architecture.md`

## Files modified

- `core/combat/combat_component.gd`
- `prototype/rooms/combat_test_room.gd`
- `prototype/rooms/combat_test_room.tscn`
- `tests/test_runner.gd`
- `tests/integration/run_local_session_check.sh`

## Architecture decisions made

`EnemyBrain` handles only target choice/state intent; `EnemyHealthComponent` owns enemy HP/death; existing combat components own attack timing, hitbox filtering, and one-hit tracking. The room remains the shared hit-result bridge. A profile resource owns all current enemy tuning.

## Enemy Architecture

`BasicMeleeEnemy` is a `CharacterBody2D` composed from `EnemyBrain`, `EnemyHealthComponent`, `CombatComponent`, `HitboxComponent`, `HurtboxComponent`, collision, and debug presentation.

## Host Authority

Only the host simulates AI, movement, lifecycle, hit detection, HP, launch/knockback, death, and reset. Clients receive replicated presentation state and do not decide attacks or targets.

## State Machine

`IDLE → CHASE → ATTACK → REASSESS`, plus `HIT_REACTION` and `DEAD`. Attack phase remains the existing `STARTUP → ACTIVE → RECOVERY → READY` lifecycle.

## Target Selection

Nearest valid ACTIVE player inside data-driven detection range, with simple distance hysteresis. DOWNED/disconnected targets clear immediately. There is no revive-specific aggro modifier.

## Movement

Basic ground pursuit with acceleration, attack-range stopping, collision, and a forward/down floor probe. No jumping navigation or pathfinding.

## Melee Attack

One data-driven swing has a red STARTUP telegraph and shared per-activation duplicate-hit prevention. Damage is only possible in ACTIVE.

## Player Damage

Enemy hitbox results are resolved by the room through `PrototypePlayer.receive_authoritative_damage`, preserving host-owned HP, knockback, combat cancellation, and DOWNED behavior.

## Player Attacks Against Enemy

Existing player hitboxes resolve against enemy hurtbox through the room. Ground combos, Upperclaw launch force, aerial normal, and Slam all use the same path.

## Knockback / Launch

Enemy accepts attack knockback and launch force. Three successive airborne launch resets are allowed before further launches stop resetting upward velocity. This is a tunable Phase 10 anti-infinite-juggle safeguard, not poise/posture canon.

## Enemy Death / Reset

At zero HP, combat/target/motion clear and the enemy enters DEAD. It respawns from its original location after 2 seconds. Both-down reset explicitly restores that same enemy instance.

## DOWNED / Revive Interaction

The enemy excludes DOWNED targets and ordinarily switches to the surviving player, including while that player is attempting Lick Revive. No revive rules were changed.

## Network Replication

Host sends position, velocity, enemy state, target, facing, attack phase, HP/death, and launch count at a bounded interval plus material transitions. No client-side AI runs.

## Automated Tests

- Native runner: `XDG_DATA_HOME=/tmp/brother-chaos-p10-data XDG_CONFIG_HOME=/tmp/brother-chaos-p10-config /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — **149 passed, 0 failed**.
  - Covers TEST-300–344 equivalents alongside the full existing baseline.

## Network Integration Tests

- `bash -n tests/integration/run_local_session_check.sh`
  - PASS.
- `XDG_DATA_HOME=/tmp/brother-chaos-p10-integration-data XDG_CONFIG_HOME=/tmp/brother-chaos-p10-integration-config GODOT_BIN=/home/swarm/bin/godot tests/integration/run_local_session_check.sh`
  - PASS — existing session/combat/revive cases plus enemy spawn/state, host attack damage, player damage to enemy, retarget after host DOWNED, and client state reception.

## Manual verification

Not run in interactive GUI windows. Start a local host/client pair and use the existing controls (J attack, Up+J Upperclaw, Down+J Slam in air, E revive, F3 combat debug) to exercise the combat-room enemy.

## Human feel tests still required

Assess telegraph readability/fairness; Butters impact; Void Upperclaw→aerial follow; whether three launch resets is sufficient; target-switch readability; crawling/revive tension while the enemy follows the survivor; and whether spacing/jump/dash provide adequate defence. These are not encoded as AI rules.

## Known issues

The native runner still emits its pre-existing/general Node/RID/resource teardown diagnostics after successful completion. Current enemy replication is intentionally simple LAN/localhost state replication without rollback or lag compensation.

## Prototype tuning values

Enemy: 110 HP, 135 movement speed, 420 detection range, 58 attack range, 42 target hysteresis, 0.42/0.12/0.56 attack lifecycle, 24 damage, 3 launch resets, 2-second respawn. These are all prototype tuning, not canon.

## Deferred by design

Aerial/ranged/elite/boss enemies; navigation; group AI; loot/XP; defence; poise/posture; stamina; status; final assets/audio; Internet services; and all Phase 11+ work.

## Technical debt

Enemy presentation is intentionally debug-only. Future enemy work may decide whether replication needs interpolation/reconciliation after real-device testing; Phase 10 does not add it.

## Canon/decision-register changes proposed

None. No canon, locked decision, experiment, or open question was changed.

## Recommendations for Phase 11

Phase 11 may add only the planned aerial/mobile enemy after human testing of this ground enemy confirms the combat/revive baseline. Do not treat the Phase 10 launch cap as universal enemy resistance.

## Stop condition

Confirmed: no work outside Phase 10 was intentionally implemented.
