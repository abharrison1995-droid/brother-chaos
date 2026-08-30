class_name DeterministicDamageSource
extends Node2D

## A controlled Phase 8 test source, not enemy AI. It emits a host-side hit
## result so player damage follows the same room-owned resolution boundary.
signal authoritative_player_hit(target: PrototypePlayer, damage: float, knockback: Vector2)

@export var damage: float = 60.0
@export var knockback: Vector2 = Vector2(260.0, -150.0)


func apply_test_hit(target: PrototypePlayer) -> void:
	if not multiplayer.is_server() or target == null or target.is_downed():
		return
	authoritative_player_hit.emit(target, damage, knockback)
