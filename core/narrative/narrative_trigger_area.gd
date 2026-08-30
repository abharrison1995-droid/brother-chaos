class_name NarrativeTriggerArea
extends Area2D

## Host-authoritative "a player entered" trigger (Phase 12 brief items 28/29:
## either player entering is sufficient; deciding what happens next is the
## room's job, so this file knows nothing about sequences or sequence ids).
signal player_entered(player: PrototypePlayer)


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not multiplayer.is_server():
		return
	var player := body as PrototypePlayer
	if player != null:
		player_entered.emit(player)
