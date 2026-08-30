class_name HealthComponent
extends Node

signal health_changed(current_health: int, max_health: int)
signal life_state_changed(new_state: PlayerLifeState.Value)

var profile: CharacterSurvivalProfile
var current_health: int = 0
var life_state: PlayerLifeState.Value = PlayerLifeState.Value.ACTIVE


func configure(new_profile: CharacterSurvivalProfile) -> void:
	profile = new_profile
	current_health = max_health()
	life_state = PlayerLifeState.Value.ACTIVE


func max_health() -> int:
	return profile.max_health if profile != null else 1


func is_downed() -> bool:
	return life_state == PlayerLifeState.Value.DOWNED


func receive_authoritative_damage(amount: float) -> bool:
	if is_downed() or amount <= 0.0:
		return false
	current_health = clampi(current_health - ceili(amount), 0, max_health())
	if current_health == 0:
		life_state = PlayerLifeState.Value.DOWNED
		life_state_changed.emit(life_state)
	health_changed.emit(current_health, max_health())
	return true


func restore_full() -> void:
	_set_state(max_health(), PlayerLifeState.Value.ACTIVE)


func restore_after_revive() -> void:
	var revived_health: int = maxi(1, ceili(float(max_health()) * 0.10))
	_set_state(revived_health, PlayerLifeState.Value.ACTIVE)


func apply_replicated_state(new_health: int, new_state: PlayerLifeState.Value) -> void:
	_set_state(clampi(new_health, 0, max_health()), new_state)


func _set_state(new_health: int, new_state: PlayerLifeState.Value) -> void:
	var state_changed: bool = life_state != new_state
	var health_changed_value: bool = current_health != new_health
	current_health = new_health
	life_state = new_state
	if state_changed:
		life_state_changed.emit(life_state)
	if health_changed_value or state_changed:
		health_changed.emit(current_health, max_health())
