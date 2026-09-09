class_name LocalNetworkSession
extends Node

## Owns only local ENet session lifecycle and deterministic Prototype 0 identities.
## World spawning and gameplay remain outside this component.

signal host_started(port: int)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal connected_to_server
signal connection_failed
signal session_lost
signal player_registered(peer_id: int, character_id: StringName)
signal session_stopped

var player_registry: Dictionary[int, StringName] = {}
## Peers that have instantiated this device's player, acknowledged via the
## always-present session node before unreliable movement is sent to them.
var movement_ready_peers: Dictionary[int, bool] = {}
var _peer: ENetMultiplayerPeer
var _is_host: bool = false


func start_host(port: int = NetworkConstants.DEFAULT_PORT) -> Error:
	shutdown()
	_peer = ENetMultiplayerPeer.new()
	var result: Error = _peer.create_server(port, NetworkConstants.MAX_REMOTE_CLIENTS)
	if result != OK:
		_log("Host failed: %s" % error_string(result))
		_peer = null
		return result
	_is_host = true
	multiplayer.multiplayer_peer = _peer
	_connect_multiplayer_signals()
	_register_player_local(NetworkConstants.HOST_PEER_ID, NetworkConstants.HOST_CHARACTER)
	var bound_port: int = _peer.get_host().get_local_port()
	_log("Host started: port=%d" % bound_port)
	host_started.emit(bound_port)
	return OK


func join_host(address: String, port: int = NetworkConstants.DEFAULT_PORT) -> Error:
	shutdown()
	_peer = ENetMultiplayerPeer.new()
	var result: Error = _peer.create_client(address, port)
	if result != OK:
		_log("Join failed: %s" % error_string(result))
		_peer = null
		return result
	_is_host = false
	multiplayer.multiplayer_peer = _peer
	_connect_multiplayer_signals()
	_log("Joining host: address=%s port=%d" % [address, port])
	return OK


func shutdown() -> void:
	_disconnect_multiplayer_signals()
	if _peer != null:
		_peer.close()
	_peer = null
	player_registry.clear()
	movement_ready_peers.clear()
	_is_host = false
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_stopped.emit()


func is_host() -> bool:
	return _is_host


func is_active() -> bool:
	return _peer != null


func player_count() -> int:
	return player_registry.size()


func character_for_peer(peer_id: int) -> StringName:
	return player_registry.get(peer_id, StringName())


func expected_character_for_peer(peer_id: int) -> StringName:
	if peer_id == NetworkConstants.HOST_PEER_ID:
		return NetworkConstants.HOST_CHARACTER
	return NetworkConstants.CLIENT_CHARACTER


func _connect_multiplayer_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)


func _disconnect_multiplayer_signals() -> void:
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)


func _on_peer_connected(peer_id: int) -> void:
	_log("Peer connected: %d" % peer_id)
	peer_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	movement_ready_peers.erase(peer_id)
	_log("Peer disconnected: %d" % peer_id)
	player_registry.erase(peer_id)
	peer_disconnected.emit(peer_id)


func _on_connected_to_server() -> void:
	_log("Connected to host")
	connected_to_server.emit()
	request_registration.rpc_id(NetworkConstants.HOST_PEER_ID)


func _on_connection_failed() -> void:
	_log("Connection failed")
	connection_failed.emit()
	shutdown()


func _on_server_disconnected() -> void:
	if _is_host:
		return
	_log("Server disconnected")
	player_registry.clear()
	session_lost.emit()
	shutdown()


@rpc("any_peer", "reliable")
func request_registration() -> void:
	if not _is_host:
		return
	var registering_peer: int = multiplayer.get_remote_sender_id()
	if registering_peer <= NetworkConstants.HOST_PEER_ID:
		return
	if player_count() >= NetworkConstants.MAX_PLAYERS:
		_log("Registration rejected (session full): %d" % registering_peer)
		multiplayer.multiplayer_peer.disconnect_peer(registering_peer)
		return
	for existing_peer_id: int in player_registry:
		_register_player.rpc_id(registering_peer, existing_peer_id, player_registry[existing_peer_id])
	_register_player.rpc(registering_peer, expected_character_for_peer(registering_peer))


@rpc("authority", "call_local", "reliable")
func _register_player(peer_id: int, character_id: StringName) -> void:
	_register_player_local(peer_id, character_id)


func _register_player_local(peer_id: int, character_id: StringName) -> void:
	if player_registry.get(peer_id, StringName()) == character_id:
		return
	player_registry[peer_id] = character_id
	_log("Player registered: peer=%d character=%s" % [peer_id, character_id])
	player_registered.emit(peer_id, character_id)


func _log(message: String) -> void:
	print("[NET] %s" % message)


func acknowledge_player_spawn(owner_peer_id: int) -> void:
	if owner_peer_id != multiplayer.get_unique_id():
		_acknowledge_movement_receiver.rpc_id(owner_peer_id)


@rpc("any_peer", "reliable")
func _acknowledge_movement_receiver() -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender > 0 and player_registry.has(sender):
		movement_ready_peers[sender] = true
		_log("Movement receiver ready: peer=%d" % sender)
