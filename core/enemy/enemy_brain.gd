class_name EnemyBrain
extends RefCounted

## Target selection is intentionally nearest valid ACTIVE player with a small
## distance hysteresis. It contains no revive-specific threat or aggro table.
var state: EnemyState.Value = EnemyState.Value.IDLE
var target_peer_id: int = 0


func select_target(players: Array[PrototypePlayer], origin: Vector2, detection_range: float, hysteresis: float) -> PrototypePlayer:
	var nearest: PrototypePlayer = null
	var nearest_distance: float = INF
	var current: PrototypePlayer = null
	for player: PrototypePlayer in players:
		if player == null or not is_instance_valid(player) or player.is_downed():
			continue
		var distance: float = origin.distance_to(player.global_position)
		if player.peer_id == target_peer_id:
			current = player
		if distance < nearest_distance:
			nearest = player
			nearest_distance = distance
	if nearest == null or nearest_distance > detection_range:
		target_peer_id = 0
		return null
	if current != null and origin.distance_to(current.global_position) <= nearest_distance + hysteresis:
		return current
	target_peer_id = nearest.peer_id
	return nearest


func clear_target() -> void:
	target_peer_id = 0


func choose_ordinary_state(target: PrototypePlayer, distance: float, attack_range: float) -> EnemyState.Value:
	if target == null:
		return EnemyState.Value.IDLE
	return EnemyState.Value.ATTACK if distance <= attack_range else EnemyState.Value.CHASE
