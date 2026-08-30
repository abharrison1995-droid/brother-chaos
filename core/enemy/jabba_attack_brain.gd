class_name JabbaAttackBrain
extends RefCounted

## Small, context-aware selector for Jabba's authored moveset. This is
## deliberately NOT a behaviour tree, utility-AI framework, or generic boss
## combo planner: it is a handful of distance windows plus a do-not-repeat-
## last rule and a short shared cooldown, exactly matching the brief's
## "small context-aware selector" requirement.

## Pure function: given the current distance to the target, the last
## damaging attack used, and any remaining cooldown, returns the next
## behaviour to perform. Never mutates the profile or reads global state,
## so it is trivially unit-testable without spawning a scene.
static func select_attack(distance: float, profile: JabbaProfile, last_attack: JabbaAttackType.Value, cooldown_remaining: float) -> JabbaAttackType.Value:
	if cooldown_remaining > 0.0:
		return JabbaAttackType.Value.REPOSITION
	var available: Array = []
	if distance <= profile.swat_range:
		available.append(JabbaAttackType.Value.SWAT)
	if distance <= profile.slam_range:
		available.append(JabbaAttackType.Value.SLAM)
	if distance >= profile.charge_min_range:
		available.append(JabbaAttackType.Value.CHARGE)
	if profile.fourth_attack != null and distance <= profile.slam_range:
		available.append(JabbaAttackType.Value.FOURTH)
	for candidate: JabbaAttackType.Value in available:
		if candidate != last_attack:
			return candidate
	return JabbaAttackType.Value.REPOSITION
