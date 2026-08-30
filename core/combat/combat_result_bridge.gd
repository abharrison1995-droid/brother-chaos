class_name CombatResultBridge
extends RefCounted

## The room-owned combat result rules shared by the production room and
## runtime production-scene tests.  Hitbox detection remains on CombatComponent;
## this bridge only dispatches a confirmed result to the correct owner.
static func resolve_player_attack_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float, enemy: BasicMeleeEnemy) -> bool:
	return hurtbox.combat_owner == enemy and enemy.receive_authoritative_hit(attack, facing_direction)


static func resolve_enemy_attack_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> bool:
	if not hurtbox.combat_owner is PrototypePlayer:
		return false
	var player := hurtbox.combat_owner as PrototypePlayer
	return player.receive_authoritative_damage(attack.damage, Vector2(attack.knockback.x * facing_direction, attack.knockback.y))


## Multi-enemy-safe form used by rooms that host more than one archetype.
## The target enemy is whichever StandardEnemy owns the struck hurtbox rather
## than a single hardcoded reference, so it does not assume exactly one
## hostile exists.
static func resolve_player_attack_hit_any(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> bool:
	var target := hurtbox.combat_owner as StandardEnemy
	return target != null and target.receive_authoritative_hit(attack, facing_direction)
