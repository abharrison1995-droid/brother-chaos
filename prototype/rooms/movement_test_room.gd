class_name MovementTestRoom
extends Node2D

signal player_spawned(player: PrototypePlayer)

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const BUTTERS_PROFILE: CharacterMovementProfile = preload("res://data/characters/butters_movement_profile.tres")
const VOID_PROFILE: CharacterMovementProfile = preload("res://data/characters/void_movement_profile.tres")
const BUTTERS_COMBAT_PROFILE: CharacterCombatProfile = preload("res://data/combat/butters_combat_profile.tres")
const VOID_COMBAT_PROFILE: CharacterCombatProfile = preload("res://data/combat/void_combat_profile.tres")
const BUTTERS_SURVIVAL_PROFILE: CharacterSurvivalProfile = preload("res://data/survival/butters_survival_profile.tres")
const VOID_SURVIVAL_PROFILE: CharacterSurvivalProfile = preload("res://data/survival/void_survival_profile.tres")
const REVIVE_TUNING: ReviveTuning = preload("res://data/revive/revive_tuning.tres")

@onready var _players: Node2D = $Players
@onready var _status: Label = $CanvasLayer/Status

var _spawned_players: Dictionary[int, PrototypePlayer] = {}


func _ready() -> void:
	NetworkSession.player_registered.connect(_on_player_registered)
	NetworkSession.peer_disconnected.connect(_on_peer_disconnected)
	NetworkSession.session_lost.connect(_on_session_lost)
	_start_from_command_line()


func _exit_tree() -> void:
	if NetworkSession.player_registered.is_connected(_on_player_registered):
		NetworkSession.player_registered.disconnect(_on_player_registered)
	if NetworkSession.peer_disconnected.is_connected(_on_peer_disconnected):
		NetworkSession.peer_disconnected.disconnect(_on_peer_disconnected)
	if NetworkSession.session_lost.is_connected(_on_session_lost):
		NetworkSession.session_lost.disconnect(_on_session_lost)


func _start_from_command_line() -> void:
	if get_tree().has_meta(&"town_join_address"):
		var address: String = str(get_tree().get_meta(&"town_join_address"))
		get_tree().remove_meta(&"town_join_address")
		var result: Error = NetworkSession.start_host() if address.is_empty() else NetworkSession.join_host(address)
		if result != OK:
			_status.text = "Session failed: %s" % error_string(result)
		return
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var quit_after_seconds: float = 0.0
	var port: int = NetworkConstants.DEFAULT_PORT
	for argument: String in arguments:
		if argument.begins_with("--quit-after="):
			quit_after_seconds = argument.trim_prefix("--quit-after=").to_float()
		if argument.begins_with("--port="):
			port = argument.trim_prefix("--port=").to_int()
	if arguments.has("--host"):
		var host_result: Error = NetworkSession.start_host(port)
		if host_result != OK:
			_status.text = "Host failed: %s" % error_string(host_result)
		if quit_after_seconds > 0.0:
			get_tree().create_timer(quit_after_seconds).timeout.connect(_quit_session)
		return
	for argument: String in arguments:
		if argument.begins_with("--join="):
			var address: String = argument.trim_prefix("--join=")
			var join_result: Error = NetworkSession.join_host(address, port)
			if join_result != OK:
				_status.text = "Join failed: %s" % error_string(join_result)
			if quit_after_seconds > 0.0:
				get_tree().create_timer(quit_after_seconds).timeout.connect(_quit_session)
			return
	# Running from the Godot editor supplies no user arguments. Start a local
	# host by default so the ordinary Run button is immediately playable.
	var default_host_result: Error = NetworkSession.start_host(port)
	if default_host_result != OK:
		_status.text = "Host failed: %s" % error_string(default_host_result)
	else:
		_status.text = "Local host started\nA/D or arrows: move | Shift: sprint | Space/W: jump | Ctrl/K: dash | J: attack"


func _quit_session() -> void:
	NetworkSession.shutdown()
	get_tree().quit()


func _on_player_registered(peer_id: int, character_id: StringName) -> void:
	if multiplayer.is_server():
		_spawn_player.rpc(peer_id, character_id)
	else:
		# The host also sends a spawn RPC; this direct mirror handles identities
		# that existed before a client joined. Duplicate delivery is ignored.
		_spawn_player(peer_id, character_id)


@rpc("authority", "call_local", "reliable")
func _spawn_player(peer_id: int, character_id: StringName) -> void:
	if _spawned_players.has(peer_id):
		return
	var player: PrototypePlayer = PLAYER_SCENE.instantiate()
	player.name = "Player_%d" % peer_id
	player.global_position = _spawn_position(peer_id)
	player.configure(peer_id, character_id, _profile_for(character_id), _combat_profile_for(character_id), _survival_profile_for(character_id), REVIVE_TUNING)
	_players.add_child(player)
	_spawned_players[peer_id] = player
	NetworkSession.acknowledge_player_spawn(peer_id)
	player_spawned.emit(player)
	print("[ROOM] Player spawned: peer=%d character=%s local=%s" % [peer_id, character_id, player.is_locally_controlled()])
	_status.text = "Players: %d | %s" % [_spawned_players.size(), "host" if multiplayer.is_server() else "client"]


func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		_despawn_player.rpc(peer_id)
	else:
		_despawn_player(peer_id)


func _on_session_lost() -> void:
	for peer_id: int in _spawned_players.keys():
		_despawn_player(peer_id)
	_status.text = "Session lost"
	print("[ROOM] Session lost")


@rpc("authority", "call_local", "reliable")
func _despawn_player(peer_id: int) -> void:
	var player: PrototypePlayer = _spawned_players.get(peer_id)
	if player == null:
		return
	_spawned_players.erase(peer_id)
	for remaining_player: PrototypePlayer in _spawned_players.values():
		var cancelling_channel: bool = remaining_player.revive.target_peer_id == peer_id
		remaining_player.revive.cancel_if_target(peer_id)
		if cancelling_channel:
			print("[REVIVE] Channel cancelled: disconnected peer=%d" % peer_id)
	player.queue_free()
	print("[ROOM] Player despawned: peer=%d" % peer_id)
	_status.text = "Players: %d | peer %d disconnected" % [_spawned_players.size(), peer_id]


func _profile_for(character_id: StringName) -> CharacterMovementProfile:
	return BUTTERS_PROFILE if character_id == NetworkConstants.HOST_CHARACTER else VOID_PROFILE


func _combat_profile_for(character_id: StringName) -> CharacterCombatProfile:
	return BUTTERS_COMBAT_PROFILE if character_id == NetworkConstants.HOST_CHARACTER else VOID_COMBAT_PROFILE


func _survival_profile_for(character_id: StringName) -> CharacterSurvivalProfile:
	return BUTTERS_SURVIVAL_PROFILE if character_id == NetworkConstants.HOST_CHARACTER else VOID_SURVIVAL_PROFILE


func _spawn_position(peer_id: int) -> Vector2:
	var slot_offset: float = 0.0 if peer_id == NetworkConstants.HOST_PEER_ID else 110.0
	return Vector2(320.0 + slot_offset, 390.0)
