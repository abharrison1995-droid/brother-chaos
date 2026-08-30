class_name EncounterRegion
extends Node

## Narrow Level 1 encounter owner.  It deliberately knows only its authored
## enemies and replicated active/completed state; placement, gates, narrative,
## and checkpoints remain responsibilities of the owning level scene.
signal activated(encounter_id: StringName)
signal completed(encounter_id: StringName)

@export var encounter_id: StringName
@export var enemy_paths: Array = []

var is_active: bool = false
var is_completed: bool = false
var _enemies: Array[StandardEnemy] = []


func _ready() -> void:
	for reference: Variant in enemy_paths:
		# Godot resolves exported scene NodePath values to their target Nodes at
		# runtime. Keep the NodePath fallback so this component is also safe to
		# author from code rather than only from a scene inspector.
		var enemy := reference as StandardEnemy
		if enemy == null and reference is NodePath:
			enemy = get_node_or_null(reference as NodePath) as StandardEnemy
		if enemy != null:
			_enemies.append(enemy)
	_apply_enemy_activity(false)


func activate_authoritatively() -> bool:
	if not multiplayer.is_server() or is_completed or is_active:
		return false
	_replicate_state.rpc(true, false)
	return true


func reset_authoritatively() -> void:
	if not multiplayer.is_server() or is_completed:
		return
	for enemy: StandardEnemy in _enemies:
		enemy.reset_authoritatively()
	_replicate_state.rpc(false, false)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not is_active:
		return
	for enemy: StandardEnemy in _enemies:
		var health := enemy.get("health") as EnemyHealthComponent
		if health == null or not health.is_dead:
			return
	_replicate_state.rpc(false, true)


@rpc("authority", "call_local", "reliable")
func _replicate_state(active: bool, complete: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	var became_active: bool = active and not is_active
	var became_complete: bool = complete and not is_completed
	is_active = active
	is_completed = complete
	_apply_enemy_activity(active)
	print("[LEVEL1] Encounter state: id=%s active=%s complete=%s" % [encounter_id, is_active, is_completed])
	if became_active:
		activated.emit(encounter_id)
	if became_complete:
		completed.emit(encounter_id)


func _apply_enemy_activity(active: bool) -> void:
	for enemy: StandardEnemy in _enemies:
		enemy.set_physics_process(active)


func enemies() -> Array[StandardEnemy]:
	return _enemies
