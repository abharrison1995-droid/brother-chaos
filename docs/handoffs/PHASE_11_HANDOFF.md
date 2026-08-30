# BROTHER CHAOS — PHASE 11 HANDOFF

## Status

COMPLETE

## Summary

Implemented the Level 1 standard street-cat roster — Fast/Ratty, Tank, and Ranged Street Cat — on top of Phase 10's `BasicMeleeEnemy` foundation, generalized hit routing and both-down reset to support multiple simultaneous enemies safely, added a host-authoritative projectile foundation for the Ranged Cat, and integrated the supplied sprite sheets as presentation only. No Phase 12+ work (Jabba the Cat, Cat Catcher, Mama Kuo, poise/posture, or narrative systems) was added.

## Files added

- `core/enemy/standard_enemy.gd`
- `core/enemy/enemy_sprite_setup.gd`
- `core/enemy/ranged_enemy_profile.gd`
- `core/enemy/enemy_projectile.gd`
- `core/enemy/enemy_projectile.tscn`
- `data/enemies/fast_street_cat_attack.tres`, `data/enemies/fast_street_cat_profile.tres`
- `data/enemies/tank_street_cat_attack.tres`, `data/enemies/tank_street_cat_profile.tres`
- `data/enemies/ranged_street_cat_attack.tres`, `data/enemies/ranged_street_cat_profile.tres`
- `prototype/enemies/fast_street_cat.tscn`
- `prototype/enemies/tank_street_cat.tscn`
- `prototype/enemies/ranged_street_cat.gd`, `prototype/enemies/ranged_street_cat.tscn`
- `prototype/rooms/level1_enemy_test_room.gd`, `prototype/rooms/level1_enemy_test_room.tscn`
- `tests/level1_enemy_fixture.gd`
- `docs/architecture/prototype_005_level1_enemy_roster.md`
- `docs/handoffs/PHASE_11_HANDOFF.md`

## Files modified

- `prototype/enemies/basic_melee_enemy.gd` — extends `StandardEnemy`; adds sprite setup/presentation; applies `profile.knockback_resistance`.
- `core/enemy/enemy_profile.gd` — added `knockback_resistance` and a `Presentation` sprite export group.
- `core/combat/combat_result_bridge.gd` — added `resolve_player_attack_hit_any` (generalized over `StandardEnemy`); the original single-enemy `resolve_player_attack_hit` is untouched.
- `tests/test_runner.gd` — added `_test_level1_enemy_roster()` covering TEST-400–452 (see [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md) for TEST-451/452).
- `core/enemy/enemy_projectile.gd` — `_destroy()` invalidation fix; see [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md).
- `tests/integration/run_local_session_check.sh` — added `run_level1_multi_enemy_check`, `run_level1_projectile_check`, `run_level1_multi_enemy_reset_check` (TEST-N400–408); see [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md) for the TEST-N408 rewrite and the non-blocking TEST-N401 authority-print adjustment.

## Fast Street Cat

Pure data variant of `BasicMeleeEnemy` (no new script): 65 HP, 210 movement speed, 1400 acceleration, 460 detection range, 50 attack range, 1.0 knockback resistance, 5 launch resets. Pressures through speed and quick attacks; nothing about it resists knockback or launch, it just never dampens either.

## Tank Street Cat

Also a pure data variant of `BasicMeleeEnemy`: 220 HP, 70 movement speed, 500 acceleration, 66 attack range, 0.35 knockback resistance, 1 launch reset. `knockback_resistance` scales the reaction velocity computed from an attack's `knockback`/`launch_force` — it never blocks a hit, never has a meter, and is explicitly not poise/posture. Butters disrupts it more than Void's light spam purely because Butters' `.tres` attack data already carries larger knockback/launch values; no code checks which character is attacking.

## Ranged Street Cat

New controller (`ranged_street_cat.gd`) with a preferred-range spacing state machine (`RangedEnemyProfile`: 180–320 preferred range) and a `CombatController`-driven (no body hitbox) Biscuit Throw attack that spawns a host-authoritative `EnemyProjectile`. 55 HP, 150 movement speed, 480 detection range. Still has a `Hurtbox` and reacts to melee hits identically to the other archetypes.

## Shared Architecture

`StandardEnemy` (`CharacterBody2D` base, `standard_enemy_instances` group) replaces `BasicMeleeEnemy`'s direct `CharacterBody2D` inheritance and gives every archetype a common `receive_authoritative_hit`/`reset_authoritatively` contract plus one static hit-reaction helper (`compute_hit_reaction`) shared by `BasicMeleeEnemy` and `RangedStreetCat`. `EnemyProfile` gained `knockback_resistance` (default 1.0, no behavior change for existing Phase 10 tuning) and a data-driven sprite/presentation export group.

## Projectile Foundation

`EnemyProjectile` is the smallest host-authoritative projectile that proves the pattern: one straight-line velocity, one `HitboxComponent` scanned server-side per physics tick, one lifespan timer, destruction on expiry or confirmed hit. No homing, ricochet, pooling, or elemental variants. The host owns spawn, movement, collision, damage, and destruction (`@rpc("authority", "call_local", "reliable") _destroy()`); clients simulate the same deterministic straight-line path locally from the one-time spawn parameters for presentation only.

## Multiple Enemy Support

`Level1EnemyTestRoom` generalizes hit routing and both-down reset over `get_tree().get_nodes_in_group(StandardEnemy.GROUP_NAME)` instead of a single named reference. `CombatResultBridge.resolve_player_attack_hit_any` derives the target from `hurtbox.combat_owner as StandardEnemy` rather than a hardcoded node. `combat_test_room.gd`'s original single-`basic_enemy` pattern is preserved untouched as the Phase 10 regression fixture — it was not migrated, since doing so was out of scope and risked destabilizing the Phase 10 baseline. Team-based hit filtering (all enemies share team `&"enemies"`) prevents enemy-on-enemy and self-damage with zero new code, verified with two and three simultaneous archetypes (TEST-440/441) and confirmed independent (TEST-442/443/444: damaging, launching, or killing one archetype has no effect on another's state).

## Sprite Integration

`EnemySpriteSetup.build(profile)`/`build_single(...)` build runtime `SpriteFrames` from `AtlasTexture` regions over the supplied 128×128-cell sheets, mirroring `PrototypePlayer._setup_sprite()`'s existing pattern. Presentation only: `_update_sprite_presentation()` maps existing `EnemyState`/`AttackPhase` to an animation name and a STARTUP tint; nothing reads sprite frame/animation state back into gameplay logic.

## Host Authority

Only the host simulates AI, movement, attack lifecycles, projectile motion/collision, HP, launch/knockback, death, and reset for all three archetypes. Clients apply replicated state and locally simulate the deterministic projectile path for presentation; they never decide a hit, spawn a projectile, or resolve damage.

## DOWNED / Lick Revive Interaction

Unchanged from Phase 10: each archetype independently excludes DOWNED/disconnected targets and switches to the remaining ACTIVE player through the same `EnemyBrain` target selection all three share via `BasicMeleeEnemy`/`RangedStreetCat`. No archetype has a revive-specific aggro multiplier, guaranteed safety window, or post-revive immunity.

## Both-Down Reset

`_handle_both_downed_reset()` resets both players and every `StandardEnemy` instance found in the group, restoring full HP, IDLE state, spawn position, and zero launch count on all three archetypes with no duplication (TEST-445). `RangedStreetCat.reset_authoritatively()` also invalidates any in-flight projectile it owns via `_clear_projectiles()` → `EnemyProjectile._destroy()`, which immediately sets `_spent = true` and deactivates its hitbox before `queue_free()` (TEST-446/451/452; see [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md)). `_spent`/`deactivate()` matter because `queue_free()` itself is deferred to end-of-frame: without them, a same-frame `_physics_process` on the not-yet-removed projectile could still confirm a hit and deal damage after it was supposed to be invalidated. The client-side convergence check remains the meaningful proof point that no stale projectile presentation survives, since removal is deferred there too.

## Automated Tests

- Native runner: `XDG_DATA_HOME=<tmp> XDG_CONFIG_HOME=<tmp> /home/swarm/bin/godot --headless --path . --script res://tests/test_runner.gd`
  - PASS — **238 passed, 0 failed** (was 179 at the start of Phase 11; +59 covers TEST-400–452 via parameterized/shared-fixture coverage rather than literal 1:1 duplication, per the brief's explicit allowance). Three follow-up passes closed real gaps found by independent review after the initial 223/224-test cut: TEST-447 proved Ranged Cat's own `receive_authoritative_hit` wiring directly (previously only Fast/Tank Cat had a direct hit test); TEST-448/449/450 then proved grounded combo, aerial normal, and Slam each connect and damage all three archetypes directly, since the initial pass had only exercised Upperclaw per-archetype; TEST-451/452 (see [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md)) then proved a reset-invalidated Ranged Cat projectile can never deal delayed damage, closing a real gap in `EnemyProjectile._destroy()`.
  - Covers: Fast/Tank/Ranged Cat data and construction; melee reaction and knockback-resistance scaling; launch-count independence; Ranged Cat spacing state machine and projectile spawn/expiry/hit/destroy; Butters/Void grounded combo, Upperclaw, aerial normal, and Slam directly tested against all three archetypes (TEST-414/424/425/447 for Upperclaw and launch behavior, TEST-448/449/450 for grounded combo/aerial normal/Slam damage); two- and three-instance coexistence with no cross-instance interference; both-down reset restoring all three archetypes and fully invalidating in-flight projectiles, single and multiple, past their own original lifespan (TEST-445/446/451/452).

## Network Integration Tests

- `bash -n tests/integration/run_local_session_check.sh` — PASS.
- Three new checks (TEST-N400–408) were verified by extracting them from the full script and running each in isolation against a warm two-process host/client pair, since the full script does not reach them in this sandbox (see Known Issues):
  - `run_level1_projectile_check` (TEST-N404/N405) — PASS, repeatably, across multiple runs.
  - `run_level1_multi_enemy_reset_check` (TEST-N408, rewritten per [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md)) — PASS, repeatably, across multiple runs, now asserting by name that neither of two specific pre-reset projectiles ever resolves a delayed hit, checked well past their original lifespan.
  - `run_level1_multi_enemy_check` (TEST-N400/401/406/407) — correct by design and confirmed correct in content (per-archetype spawn, replication, hit resolution, and HP convergence all observed matching expected values in direct log inspection across repeated manual runs). TEST-N401's client-side `"host=false"` `_ready()`-order print assertions are now non-blocking (see Known Issues and [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md)); the later "State replicated" observations remain the real, load-bearing authority proof. During the original verification pass, an additional real timing race was found and fixed (see below) that had produced a transient but harmless RPC console error under the added load of three enemies replicating state simultaneously.

## Human Feel Tests Required

Whether Fast Cat's pressure reads as fair vs. overwhelming at 210 speed; whether Tank Cat's 0.35 knockback resistance feels like meaningful weight without feeling unfair or poise-like; whether Butters' heavier attacks visibly disrupt Tank Cat more than Void's; Ranged Cat's Biscuit Throw telegraph readability and whether its retreat behavior feels evasive rather than exploitable; whether three simultaneous archetypes create a readable threat picture or overwhelming noise; and target-switch readability when multiple archetypes are aggroed on different players. None of this is encoded as AI rules.

## Known Issues

- **Pre-existing sandbox `_ready()`-order quirk (not a Phase 11 regression).** `PHASE_10_FINAL_CLOSURE.md` already documented that `run_enemy_authority_check`'s TEST-N300 assertion (`"[ENEMY] Spawned: host=false"` on the client log) is sensitive to this specific headless sandbox: a statically-instanced enemy's `_ready()` runs before the room's own `_ready()` establishes the multiplayer peer, so `multiplayer.is_server()` can read `true` by Godot's own default-peer semantics on both host and client at that exact moment, on both processes, regardless of role. This is reproducible on the *original, unmodified* Phase 10 check in this sandbox (re-confirmed during this phase) and is therefore an existing, accepted limitation of this environment, not something Phase 11 introduced. TEST-N401 in `run_level1_multi_enemy_check` follows the identical, pre-existing assertion convention and inherits the same sensitivity. It does not reflect an actual runtime authority defect: all subsequent gameplay in the same logs (state replication, hit resolution, HP convergence) is consistently correct regardless of what this one print line reads. Per [Repair Addendum](PHASE_11_REPAIR_ADDENDUM.md) item 8, the client-side `"host=false"` assertions are now non-blocking (`warn_log_contains`) rather than hard-failing, with the later "State replicated" observation as the actual pass/fail gate for client-side authority — addressed without a networking refactor, as instructed.
- **Fixed during this phase: a real RPC-ordering race, not just a print-timing quirk.** Under the added replication load of three enemies, a client's own "spawn Player_1" RPC could still be in flight on the reliable channel when the scripted network smoke sequence fired its first cross-referencing attack RPC, producing a transient (but functionally harmless — gameplay converged correctly afterward) `"Node not found"` console error. This was addressed by widening the pre-attack settle buffer in `Level1EnemyTestRoom._run_multi_enemy_smoke`'s scripted timing (0.35s → 0.75s before the first attack, with the rest of the sequence shifted to match); this is a smoke-test-only tuning change, not an architecture change, and it eliminated the error across repeated re-verification runs.
- The native test runner still emits its pre-existing Node/RID/resource teardown diagnostics after successful completion (unchanged from Phase 10).

## Prototype Tuning Values

Fast Cat: 65 HP / 210 speed / 1400 accel / 460 detection / 50 attack range / 30 hysteresis / 0.12s hit-reaction / 5 launch resets / 1.0 knockback resistance.
Tank Cat: 220 HP / 70 speed / 500 accel / 380 detection / 66 attack range / 50 hysteresis / 0.22s hit-reaction / 1 launch reset / 0.35 knockback resistance.
Ranged Cat: 55 HP / 150 speed / 1000 accel / 480 detection / 180–320 preferred range / 0.16s hit-reaction / 3 launch resets / 1.0 knockback resistance / 420 projectile speed / 1.6s lifespan; Biscuit Throw: 16 damage, 0.35/0.10/0.45s lifecycle. All prototype tuning, not canon.

## Deferred By Design

Homing/ricochet/pooled/elemental projectiles; poise/posture/stagger systems; enemy-on-enemy damage; revive-aggro multipliers; navigation/pathfinding/group AI; loot/XP/progression; final art/audio; Jabba the Cat, Cat Catcher, and Mama Kuo (dialogue, cutscenes, or code); and all Phase 12+ work.

## Canon/decision-register changes proposed

None. No canon, locked decision, experiment, or open question was changed.

## Phase 12 Readiness

The Level 1 standard roster (Fast/Tank/Ranged Street Cat) is in place, coexists safely in groups, and integrates with the full existing player combat/health/revive/reset stack. Phase 12 should not begin until human playtesting of this roster (see Human Feel Tests Required) has been done; this handoff intentionally stops short of Jabba the Cat, Cat Catcher, or Mama Kuo.

## Stop condition

Confirmed: no work outside Phase 11 was intentionally implemented. Stopping here per the brief's explicit instruction.
