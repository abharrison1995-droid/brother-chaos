# BROTHER CHAOS — Prototype 005 Level 1 Enemy Roster

## Scope

Phase 11 adds three greybox Level 1 street-cat archetypes — Fast/Ratty, Tank, and Ranged — on top of Phase 10's `BasicMeleeEnemy` foundation, and proves they coexist safely as a group. It is not Jabba the Cat, Cat Catcher, Mama Kuo, poise/posture, or any Phase 12+ system.

## Shared foundation: `StandardEnemy`

`StandardEnemy` (`core/enemy/standard_enemy.gd`) is a thin `CharacterBody2D` base every archetype now extends, replacing direct `CharacterBody2D` inheritance on `BasicMeleeEnemy`. It defines the `standard_enemy_instances` group used everywhere multiple enemies must be discovered generically, a `receive_authoritative_hit`/`reset_authoritatively` contract, and one static helper, `compute_hit_reaction`, that turns an `AttackData` plus a profile's `knockback_resistance` and `maximum_launches_before_resistance` into a reaction velocity and updated launch count. `BasicMeleeEnemy` and `RangedStreetCat` both call this helper so hit-reaction math exists in exactly one place.

`EnemyProfile` gained `knockback_resistance: float = 1.0`, multiplying both axes of incoming knockback before launch force is applied, and a `Presentation` export group (`sprite_sheet_path`, per-animation row/frame-count/fps fields) used by `EnemySpriteSetup.build()`. Both fields are pure data: nothing in enemy code branches on which archetype or character is attacking. Butters naturally disrupts a Tank Cat more than Void's light spam because Butters' data-driven attacks already carry larger `knockback`/`launch_force` values (see `data/combat/butters/*.tres` vs `data/combat/void/*.tres`), not because any enemy checks a character ID.

## Fast Street Cat and Tank Street Cat

Both are pure data variants of `BasicMeleeEnemy` — no new script, no new scene logic. `fast_street_cat.tscn`/`tank_street_cat.tscn` instance the existing `basic_melee_enemy.gd` against `fast_street_cat_profile.tres`/`tank_street_cat_profile.tres`.

- **Fast Cat** (65 HP, 210 speed, 1400 acceleration, `knockback_resistance` 1.0, 5 launch resets before resistance): pressures via speed and quick, low-commitment attacks; is not specially fragile to launches, it simply never resists them.
- **Tank Cat** (220 HP, 70 speed, 500 acceleration, `knockback_resistance` 0.35, 1 launch reset): the narrow, data-only "launch-resistant" capability the brief asked for. It still receives every hit, every knockback direction, and every launch — the resistance only scales the resulting velocity down and caps how many consecutive launches keep resetting upward velocity. This is explicitly not a poise/posture/stagger system: it never blocks damage, never has a meter, and never changes whether an attack connects.

Both archetypes therefore correctly receive Butters/Void's grounded combo, Upperclaw, aerial normal, and Slam through the same `receive_authoritative_hit` path Phase 10 already proved; only the resulting reaction velocity differs, and only because of `knockback_resistance`.

## Ranged Street Cat

`ranged_street_cat.gd` is Phase 11's one genuinely new controller. It does not use `CombatComponent`/`HitboxComponent` for its own body — it has no melee hitbox at all — but does use a standalone `CombatController` purely for its projectile attack's `STARTUP → ACTIVE → RECOVERY → READY` timing, matching the existing attack-lifecycle convention without a body-mounted hitbox. Its state machine is `IDLE → CHASE → (RETREAT | ATTACK)`: below `preferred_range_min` it backs away from its target; between `preferred_range_min` and `preferred_range_max` it stops and fires; above `preferred_range_max` it closes the distance. `RangedEnemyProfile` (extends `EnemyProfile`) adds `preferred_range_min`/`preferred_range_max`, the `ranged_attack: AttackData`, and `projectile_scene`/`projectile_speed`/`projectile_lifespan`.

It still receives melee hits identically to the other archetypes: it has a `Hurtbox` and calls `StandardEnemy.compute_hit_reaction` from its own `receive_authoritative_hit`, so Butters/Void's grounded combo, Upperclaw, aerial normal, and Slam all connect exactly as they do against Fast/Tank Cat.

## Projectile foundation

`EnemyProjectile` (`core/enemy/enemy_projectile.gd` + `.tscn`) is deliberately the smallest projectile that could prove the pattern: one straight-line velocity, one `HitboxComponent` scanned host-side every physics tick, one lifespan timer, and destruction on either expiry or a confirmed hit. There is no homing, ricochet, pooling, elemental variant, or status effect.

The host is authoritative for spawn, movement, collision/hit resolution, damage, and destruction. `configure()` sets velocity, facing, and the `AttackData` once at spawn time; clients receive that spawn (through the room's existing player/enemy scene-instance replication convention) and simulate the identical deterministic straight-line path locally for presentation only — there is no per-frame position RPC, because a constant-velocity path needs none. `_destroy()` is an `@rpc("authority", "call_local", "reliable")` method so both peers free the same instance in response to the same host decision. `expired`/`destroyed` signals exist for test observability, not gameplay.

## Multiple enemy support

Before Phase 11, hit routing and both-down reset assumed a single `room.basic_enemy` reference (still true in `combat_test_room.gd`, preserved untouched as the Phase 10 regression fixture). `Level1EnemyTestRoom` (`prototype/rooms/level1_enemy_test_room.gd`) generalizes both concerns over `get_tree().get_nodes_in_group(StandardEnemy.GROUP_NAME)` instead of a named reference:

- Player-attack-against-enemy and enemy-attack-against-player routing both resolve through `CombatResultBridge`, using a new `resolve_player_attack_hit_any(hurtbox, attack, facing)` that derives the target enemy from `hurtbox.combat_owner as StandardEnemy` rather than a hardcoded node.
- Both-down reset iterates every `StandardEnemy` in the group and calls `reset_authoritatively()` on each, reusing `CombatTestRoom.should_reset_encounter(...)` as a static utility call rather than duplicating that logic.
- Team-based hit filtering (`HurtboxComponent.team` vs `HitboxComponent`'s attacker team) already prevents enemy-on-enemy and self-damage with zero new code, since every enemy instance shares the `&"enemies"` team regardless of archetype or count.

No enemy identity assumes it is the only enemy: each archetype tracks its own health, launch count, target, and attack lifecycle independently, and damaging or launching one instance has no observable effect on any other (covered by TEST-440–444).

## Sprite integration

`EnemySpriteSetup.build(profile)` builds a 5-animation `SpriteFrames` (idle/walk/attack/hurt/dead) from `AtlasTexture` regions cut out of a 128×128-cell sheet, driven entirely by the profile's row/frame-count/fps fields — the same pattern `PrototypePlayer._setup_sprite()` already uses for player characters. `EnemySpriteSetup.build_single()` is the one-animation variant used by `EnemyProjectile`. Sprite selection and animation are presentation only: `_update_sprite_presentation()` maps existing `EnemyState`/`AttackPhase` values to an animation name and a STARTUP tint, and nothing reads back from the sprite (frame index, animation name, or texture) to make a gameplay decision.

## Network replication

Each archetype still replicates through its own `@rpc("any_peer", "call_local", "unreliable") _replicate_state` (Fast/Tank Cat, inherited from `BasicMeleeEnemy`) or the equivalent on `RangedStreetCat`, sent independently per instance at the existing bounded interval. Running three archetypes simultaneously means three independent replication streams rather than one shared one; there is no single "enemy manager" node coordinating or batching them.

## Prototype tuning

Fast Cat: 65 HP / 210 speed / 1400 accel / 460 detection / 50 attack range / 30 hysteresis / 0.12s hit-reaction / 5 launch resets / 1.0 knockback resistance.
Tank Cat: 220 HP / 70 speed / 500 accel / 380 detection / 66 attack range / 50 hysteresis / 0.22s hit-reaction / 1 launch reset / 0.35 knockback resistance.
Ranged Cat: 55 HP / 150 speed / 1000 accel / 480 detection / 180–320 preferred range / 0.16s hit-reaction / 3 launch resets / 1.0 knockback resistance / 420 projectile speed / 1.6s projectile lifespan; Biscuit Throw deals 16 damage with a 0.35/0.10/0.45s lifecycle. All values are prototype tuning, not canon.

## Prototype boundaries

No Jabba the Cat, Cat Catcher, Mama Kuo dialogue/cutscenes, poise/posture, enemy-on-enemy damage, revive-aggro multipliers, homing/ricochet/pooled/elemental projectiles, navigation/pathfinding, group AI/coordination, loot/XP, final art/audio, or any Phase 12+ work is included.
