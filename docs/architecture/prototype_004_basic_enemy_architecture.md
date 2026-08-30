# BROTHER CHAOS — Prototype 004 Basic Enemy Architecture

## Scope

Phase 10 adds exactly one greybox `BasicMeleeEnemy`. It proves the existing co-op combat, health, DOWNED, knockback, launch, and Lick Revive systems against a moving hostile. It is not a reusable catalogue of future enemy types.

## Authority and composition

The host owns `BasicMeleeEnemy` simulation: brain selection, movement, attack lifecycle, hit detection, HP, reaction, death, and respawn/reset. Clients never run enemy AI; they apply the host's compact state replication for position, velocity, state, target peer, facing, attack phase, HP/death, and launch count.

The scene composes a small `EnemyBrain`, `EnemyHealthComponent`, existing `CombatComponent`/`HitboxComponent`/`HurtboxComponent`, collision body, and debug presentation. `EnemyProfile` holds the currently needed HP, pursuit, target hysteresis, response, respawn, and attack tuning. Enemy health deliberately does not reuse player `DOWNED` state.

## AI, targeting, and movement

The state set is `IDLE`, `CHASE`, `ATTACK`, `HIT_REACTION`, and `DEAD`. `EnemyBrain` selects the nearest valid ACTIVE player in detection range. A 42-unit data-driven hysteresis preserves a current valid target under small distance changes. DOWNED or disconnected players are invalid; there is no revive threat multiplier or other special revive behavior.

The enemy walks only on ordinary ground, stops in attack range, and probes ahead/down before pursuit movement so it does not intentionally walk off a detected ledge. It has no jump navigation, pathfinding, platform traversal, threat table, or group coordination.

## Attack and combat integration

The enemy has one data-driven swing using the existing `STARTUP → ACTIVE → RECOVERY → READY` controller. STARTUP changes the rectangle to a bright red temporary telegraph. The existing per-activation hit registry permits one player hit per swing, and the existing hostile/team filtering identifies player hurtboxes. `CombatTestRoom` resolves the hit through `PrototypePlayer.receive_authoritative_damage`; no enemy-only player-HP bypass exists.

Player hitboxes already resolve through the same room path. When the enemy hurtbox is struck, `BasicMeleeEnemy.receive_authoritative_hit` applies typed enemy health, ordinary knockback, or `launch_force`. A small launch count prevents a fresh upward reset after three airborne launch applications. This is a local Phase 10 prototype safeguard, not boss poise, posture, or future enemy canon. Any valid player hit interrupts the current enemy attack and uses the short profile hit-reaction state.

## Death, reset, and revive interaction

At zero HP, the enemy clears target/combat/motion, becomes `DEAD`, and respawns from its original position after the profile delay. Both-DOWNED encounter reset also explicitly resets the one existing enemy, so no duplicate is spawned and no stale hitbox persists.

The enemy simply switches to the remaining ACTIVE player. It can pressure the survivor during a Lick Revive through ordinary positioning; no guaranteed safety, aggro multiplier, bleedout, interruption policy, or post-revive immunity was added.

## Test tooling

The greybox combat room contains the one enemy, floor/walls/platform, existing player spawns, and debug label showing state, HP, target, phase, host ownership, and launch count. F3 retains combat hitbox debug. `--enemy-smoke` is a harness-only deterministic placement mode used to demonstrate host attack resolution, player damage to enemy, downed-target switching, and client state reception.

Native checks cover TEST-300–344 equivalents for data/brain selection, lifecycle, one-hit rules, player damage paths, launch inputs, death and reset. The two-process harness adds enemy spawn/replication, host movement/state, enemy damage, player damage, target switching, and no-error checks. Human feel remains unverified.

## Prototype boundaries

No aerial/ranged/elite/boss behavior, defence, poise/posture, stamina, status, loot, XP, progression, final art/audio, pathfinding, matchmaking, or Phase 11+ work is included. Current values are test-room tuning, not canon.
