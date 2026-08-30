class_name EnemyHealthComponent
extends Node

signal health_changed(current_health: int, max_health: int)
signal died

var profile: EnemyProfile
var current_health: int = 0
var is_dead: bool = false


func configure(new_profile: EnemyProfile) -> void:
	profile = new_profile
	restore_full()


func max_health() -> int:
	return profile.max_health if profile != null else 1


func receive_authoritative_damage(amount: float) -> bool:
	if is_dead or amount <= 0.0:
		return false
	current_health = clampi(current_health - ceili(amount), 0, max_health())
	health_changed.emit(current_health, max_health())
	if current_health == 0:
		is_dead = true
		died.emit()
	return true


func restore_full() -> void:
	current_health = max_health()
	is_dead = false
	health_changed.emit(current_health, max_health())


func apply_replicated_state(new_health: int, dead: bool) -> void:
	current_health = clampi(new_health, 0, max_health())
	is_dead = dead
	health_changed.emit(current_health, max_health())
