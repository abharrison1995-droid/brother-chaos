class_name StandardEnemy
extends CharacterBody2D

## Minimal shared contract for every Level 1 standard enemy archetype. It exists
## only so room/bridge code can address any archetype uniformly (multiple
## simultaneous enemies, generic both-down reset) without assuming a single
## concrete enemy class. It owns no behaviour of its own; BasicMeleeEnemy and
## RangedStreetCat each implement these for their own authoritative lifecycle.
const GROUP_NAME: StringName = &"standard_enemy_instances"


func receive_authoritative_hit(_attack: AttackData, _attacker_facing: float) -> bool:
	return false


func reset_authoritatively() -> void:
	pass


## Shared hit-reaction math: knockback dampened by the archetype's
## knockback_resistance, launch_force respected up to the archetype's launch
## cap. Used by any archetype that needs the same reaction rule BasicMeleeEnemy
## established in Phase 10, without requiring inheritance from it.
static func compute_hit_reaction(attack: AttackData, attacker_facing: float, profile: EnemyProfile, current_launch_count: int) -> Dictionary:
	var reaction_velocity := Vector2(
		attack.knockback.x * attacker_facing * profile.knockback_resistance,
		attack.knockback.y * profile.knockback_resistance
	)
	var new_launch_count: int = current_launch_count
	if attack.launch_force > 0.0 and profile.launchable and current_launch_count < profile.maximum_launches_before_resistance:
		reaction_velocity.y = -attack.launch_force
		new_launch_count += 1
	elif attack.launch_force > 0.0 and profile.launchable:
		reaction_velocity.y = maxf(reaction_velocity.y, 150.0)
	return {"velocity": reaction_velocity, "launch_count": new_launch_count}
