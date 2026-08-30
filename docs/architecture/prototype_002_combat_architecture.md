# Prototype 002 Combat Architecture — Phases 5–7

## Scope

This note covers only the Phase 5–7 greybox combat foundation: attacks, melee, Upperclaw, aerial attacks, slam, and a networked test dummy. Defence, resources, player HP/downed/revive, enemies, and bosses are not implemented.

## Data and lifecycle

`AttackData` is a typed Resource with damage, STARTUP/ACTIVE/RECOVERY timings, hitbox geometry, knockback, launch, movement impulse, local-only hitstop tuning, availability, aerial gravity, and slam descent. `CharacterCombatProfile` groups a three-hit ground combo, Upperclaw, aerial normal, and slam. Butters and Void use the same `CombatController` with separate `.tres` resources.

`CombatController` is pure scheduling logic. It exposes `READY`, `STARTUP`, `ACTIVE`, and `RECOVERY`; only its ACTIVE phase enables `HitboxComponent`. Normal ground input may queue one next combo attack during the exported recovery window; it never immediately cancels the current attack.

## Components and authority

`PrototypePlayer` retains input/movement/transform responsibilities and owns one `CombatComponent`. The component owns the controller and `HitboxComponent`; a `HurtboxComponent` identifies a target but contains no HP rules. `HitRegistry` prevents a target from being registered twice during one activation.

Local input is converted through InputMap to `AttackIntent` (normal, Upperclaw, Slam). A client submits intent, current grounded state, and a nearby reported transform to the host. The host validates the sender/position, starts the lifecycle, scans ACTIVE hitboxes, and calls the room's single combat-resolution path. It replicates attack presentation and dummy state. Players share the `players` team, so no player hurtbox is a valid target: Prototype 0 has no friendly fire.

Facing remains owned by the existing movement controller. Hitbox offsets and horizontal knockback are mirrored through that one facing value. Combat requests temporary motion only through `PrototypePlayer`'s combat-impulse/slam interface; the movement controller remains combat-free.

## Test target and abilities

`CombatTestDummy` has intentionally temporary HP, launchability, knockback, launch count, a simple anti-juggle cap, automatic reset, and authoritative state replication. It is not enemy AI or production health architecture.

Butters uses slower, higher-damage, higher-knockback ground strikes; a heavy grounded launcher; a less-floaty aerial; and a broad fast-falling slam. Void uses faster lower-damage strikes, a follow-up Upperclaw impulse, lower aerial gravity, and a tighter quicker-recovery slam. No global time scale is used for hitstop.

`combat_test_room.tscn` supplies floor, walls, platform, dummy, debug labels, and outline rendering for hurtboxes/active hitboxes. F3 toggles combat debug rendering; J attacks, Up+J Upperclaws, and Down+J while airborne slams.

## Deferred by design

No guard, parry, deflect, i-frames, stamina/resources, player damage/HP/downed, revive, enemy AI, bosses, matchmaking, rollback, production art/audio/VFX, or Phase 8+ work is included.
