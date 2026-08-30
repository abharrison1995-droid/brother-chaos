class_name CombatController
extends RefCounted

## Pure attack lifecycle and combo scheduler. Collision, networking, and
## presentation belong to components outside this class.
var profile: CharacterCombatProfile
var phase: AttackPhase.Value = AttackPhase.Value.READY
var current_attack: AttackData
var combo_index: int = -1
var activation_id: int = 0
var _phase_elapsed: float = 0.0
var _queued_normal: bool = false


func _init(combat_profile: CharacterCombatProfile) -> void:
	profile = combat_profile


func request(intent: AttackIntent.Value, is_grounded: bool) -> bool:
	if phase == AttackPhase.Value.READY:
		return _start_selected(intent, is_grounded)
	if intent == AttackIntent.Value.NORMAL and _can_queue_normal(is_grounded):
		_queued_normal = true
		return true
	return false


func advance(delta: float, is_grounded: bool) -> bool:
	if phase == AttackPhase.Value.READY or current_attack == null:
		return false
	_phase_elapsed += delta
	if phase == AttackPhase.Value.STARTUP and _phase_elapsed >= current_attack.startup_time:
		phase = AttackPhase.Value.ACTIVE
		_phase_elapsed = 0.0
		return true
	if phase == AttackPhase.Value.ACTIVE and _phase_elapsed >= current_attack.active_time:
		phase = AttackPhase.Value.RECOVERY
		_phase_elapsed = 0.0
		return true
	if phase == AttackPhase.Value.RECOVERY and _phase_elapsed >= current_attack.recovery_time:
		if _queued_normal and is_grounded and _start_combo_next():
			return true
		phase = AttackPhase.Value.READY
		current_attack = null
		combo_index = -1
		_queued_normal = false
		_phase_elapsed = 0.0
		return true
	return false


func is_current_attack(attack_id: StringName) -> bool:
	return current_attack != null and current_attack.attack_id == attack_id


func current_gravity_multiplier() -> float:
	if phase == AttackPhase.Value.READY or current_attack == null or not current_attack.allowed_in_air:
		return 1.0
	return current_attack.gravity_scale_during_attack


func terminate_slam_on_landing(is_grounded: bool) -> bool:
	if not is_grounded or current_attack == null or current_attack.slam_descent_speed <= 0.0:
		return false
	phase = AttackPhase.Value.READY
	current_attack = null
	combo_index = -1
	_queued_normal = false
	_phase_elapsed = 0.0
	return true


## Starts a specific authored AttackData directly, bypassing AttackIntent's
## player-specific NORMAL/UPPERCLAW/SLAM combo semantics. Added for Jabba the
## Cat (Phase 13), whose Swat/Slam/Charge vocabulary is chosen by a small
## context-aware selector rather than a player combo — reuses the exact same
## STARTUP/ACTIVE/RECOVERY lifecycle via the existing private _start() rather
## than duplicating any attack-phase logic.
func start_specific(attack: AttackData, is_grounded: bool) -> bool:
	if phase != AttackPhase.Value.READY:
		return false
	return _start(attack, is_grounded)


func cancel() -> void:
	phase = AttackPhase.Value.READY
	current_attack = null
	combo_index = -1
	_queued_normal = false
	_phase_elapsed = 0.0


func _start_selected(intent: AttackIntent.Value, is_grounded: bool) -> bool:
	match intent:
		AttackIntent.Value.NORMAL:
			if is_grounded:
				combo_index = 0
				return _start(profile.grounded_combo[0] if not profile.grounded_combo.is_empty() else null, is_grounded)
			return _start(profile.aerial_normal, is_grounded)
		AttackIntent.Value.UPPERCLAW:
			return _start(profile.upperclaw, is_grounded)
		AttackIntent.Value.SLAM:
			return _start(profile.slam, is_grounded)
	return false


func _start_combo_next() -> bool:
	if combo_index + 1 >= profile.grounded_combo.size():
		return false
	combo_index += 1
	return _start(profile.grounded_combo[combo_index], true)


func _start(attack: AttackData, is_grounded: bool) -> bool:
	if attack == null:
		return false
	if is_grounded and not attack.allowed_on_ground:
		return false
	if not is_grounded and not attack.allowed_in_air:
		return false
	phase = AttackPhase.Value.STARTUP
	current_attack = attack
	activation_id += 1
	_phase_elapsed = 0.0
	_queued_normal = false
	return true


func _can_queue_normal(is_grounded: bool) -> bool:
	return is_grounded and phase == AttackPhase.Value.RECOVERY and current_attack != null and _phase_elapsed >= current_attack.recovery_time * current_attack.combo_queue_window
