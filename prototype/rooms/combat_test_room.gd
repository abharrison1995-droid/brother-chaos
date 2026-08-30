class_name CombatTestRoom
extends MovementTestRoom

const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")

@onready var dummy: CombatTestDummy = $CombatTestDummy
@onready var damage_source: DeterministicDamageSource = $DeterministicDamageSource
@onready var basic_enemy: BasicMeleeEnemy = $BasicMeleeEnemy

var _combat_smoke: bool = false
var _smoke_elapsed: float = 0.0
var _host_attack_started: bool = false
var _client_attack_requested: bool = false
var _client_positioned_for_smoke: bool = false
var _forged_attack_requested: bool = false
var _revive_smoke: bool = false
var _revive_smoke_damaged: bool = false
var _revive_smoke_started: bool = false
var _both_down_reset_pending: bool = false
var _both_down_smoke: bool = false
var _both_down_smoke_triggered: bool = false
var _enemy_smoke: bool = false
var _enemy_smoke_elapsed: float = 0.0
var _enemy_smoke_positioned: bool = false
var _enemy_smoke_attack_started: bool = false
var _enemy_smoke_client_attack_requested: bool = false
var _enemy_smoke_client_convergence_logged: bool = false
var _enemy_reset_smoke: bool = false
var _enemy_reset_smoke_dirty: bool = false
var _enemy_reset_smoke_checked: bool = false
var _enemy_lick_smoke: bool = false
var _enemy_lick_smoke_started: bool = false
var _enemy_lick_smoke_progress_logged: bool = false
var _enemy_lick_smoke_checked: bool = false
var _enemy_retarget_smoke: bool = false
var _enemy_retarget_smoke_started: bool = false
var _enemy_retarget_smoke_revived: bool = false
var _enemy_retarget_smoke_revived_at: float = 0.0
var _enemy_retarget_smoke_checked: bool = false
var _enemy_retarget_smoke_client_checked: bool = false


func _ready() -> void:
	player_spawned.connect(_on_combat_player_spawned)
	super()
	_combat_smoke = OS.get_cmdline_user_args().has("--combat-smoke")
	_revive_smoke = OS.get_cmdline_user_args().has("--revive-smoke")
	_both_down_smoke = OS.get_cmdline_user_args().has("--both-down-smoke")
	_enemy_smoke = OS.get_cmdline_user_args().has("--enemy-smoke")
	_enemy_reset_smoke = OS.get_cmdline_user_args().has("--enemy-reset-smoke")
	_enemy_lick_smoke = OS.get_cmdline_user_args().has("--enemy-lick-smoke")
	_enemy_retarget_smoke = OS.get_cmdline_user_args().has("--enemy-retarget-smoke")
	if (_combat_smoke or _revive_smoke or _both_down_smoke) and not OS.get_cmdline_user_args().has("--enemy-smoke"):
		basic_enemy.set_physics_process(false)
	damage_source.authoritative_player_hit.connect(_on_authoritative_player_hit)
	basic_enemy.combat.authoritative_hit_detected.connect(_on_enemy_authoritative_hit)


func _on_combat_player_spawned(player: PrototypePlayer) -> void:
	var combat: CombatComponent = player.get_node("CombatComponent") as CombatComponent
	combat.authoritative_hit_detected.connect(_on_authoritative_hit)


func _on_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server():
		return
	if hurtbox.combat_owner == dummy:
		dummy.receive_authoritative_hit(attack, facing_direction)
		print("[COMBAT] Host resolved: attacker=%s attack=%s dummy_hp=%.0f" % [attack.attack_id.get_slice("_", 0), attack.attack_id, dummy.health])
	elif COMBAT_RESULT_BRIDGE.resolve_player_attack_hit(hurtbox, attack, facing_direction, basic_enemy):
		print("[ENEMY] Host received player hit: attack=%s hp=%d" % [attack.attack_id, basic_enemy.health.current_health])


func _on_enemy_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	# The enemy owns hit detection but delegates the result to the established
	# player damage method; it never edits player HP directly.
	if multiplayer.is_server() and COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing_direction):
		var player := hurtbox.combat_owner as PrototypePlayer
		if player != null:
			print("[ENEMY] Room resolved enemy hit: target=%d hp=%d" % [player.peer_id, player.health.current_health])




func _on_authoritative_player_hit(target: PrototypePlayer, damage: float, knockback: Vector2) -> void:
	if target.receive_authoritative_damage(damage, knockback):
		print("[SURVIVAL] Host resolved test-source hit: target=%d hp=%d" % [target.peer_id, target.health.current_health])


func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and _spawned_players.size() == NetworkConstants.MAX_PLAYERS:
		_handle_both_downed_reset()
		_run_revive_smoke()
		_run_both_down_smoke()
		_run_enemy_smoke(delta)
		_run_enemy_reset_smoke(delta)
		_run_enemy_lick_smoke(delta)
		_run_enemy_retarget_smoke(delta)
	if not multiplayer.is_server() and _enemy_smoke:
		_run_enemy_client_smoke(delta)
	if not multiplayer.is_server() and (_enemy_reset_smoke or _enemy_lick_smoke):
		_run_enemy_closure_client_smoke(delta)
	if not multiplayer.is_server() and _enemy_retarget_smoke:
		_run_enemy_retarget_client_smoke(delta)
	if not _combat_smoke or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_smoke_elapsed += delta
	if multiplayer.is_server() and not _host_attack_started and _smoke_elapsed >= 0.6:
		_host_attack_started = true
		var host_player: PrototypePlayer = _spawned_players[NetworkConstants.HOST_PEER_ID]
		host_player.global_position = Vector2(420.0, 390.0)
		host_player._start_authoritative_attack(AttackIntent.Value.NORMAL, true)
		print("[COMBAT] Host attack started")
	if multiplayer.is_server() and not _client_positioned_for_smoke and _smoke_elapsed >= 1.0:
		_client_positioned_for_smoke = true
		dummy.global_position = Vector2(480.0, 422.0)
		dummy.velocity = Vector2.ZERO
		var client_peer_id: int = 0
		for peer_id: int in _spawned_players:
			if peer_id != NetworkConstants.HOST_PEER_ID:
				client_peer_id = peer_id
		if client_peer_id != 0:
			var client_player: PrototypePlayer = _spawned_players[client_peer_id]
			client_player.global_position = Vector2(420.0, 422.0)
			client_player._remote_state = MovementState.Value.GROUNDED
	if not multiplayer.is_server() and not _client_attack_requested and _smoke_elapsed >= 1.1:
		_client_attack_requested = true
		var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
		if local_player != null:
			local_player._request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, AttackIntent.Value.NORMAL, true, local_player.global_position)
			print("[COMBAT] Client attack requested")
	if not multiplayer.is_server() and not _forged_attack_requested and _smoke_elapsed >= 1.8:
		_forged_attack_requested = true
		var forged_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
		if forged_player != null:
			# Harness-only C003 probe: local player is grounded, but claims airborne.
			forged_player._request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, AttackIntent.Value.SLAM, false, forged_player.global_position)
			print("[COMBAT] Client forged airborne request")


func _handle_both_downed_reset() -> void:
	if _both_down_reset_pending:
		return
	if not should_reset_encounter(_spawned_players.values()):
		return
	_both_down_reset_pending = true
	print("[SURVIVAL] Both players downed; resetting encounter")
	for player: PrototypePlayer in _spawned_players.values():
		player.reset_encounter_authoritatively(_spawn_position(player.peer_id))
	dummy._reset_authoritatively()
	basic_enemy.reset_authoritatively()
	if _enemy_reset_smoke or _enemy_lick_smoke:
		var clean: bool = basic_enemy.health.current_health == basic_enemy.profile.max_health and basic_enemy.state == EnemyState.Value.IDLE and basic_enemy.brain.target_peer_id == 0 and basic_enemy.combat.phase() == AttackPhase.Value.READY and not basic_enemy.combat.hitbox.monitoring and basic_enemy.launch_count == 0 and basic_enemy.velocity == Vector2.ZERO and basic_enemy.global_position == Vector2(720.0, 390.0)
		print("[ENEMY] Encounter reset immediate clean=%s count=%d" % [clean, get_tree().get_nodes_in_group(&"basic_melee_enemy_instances").size()])
	_both_down_reset_pending = false


static func should_reset_encounter(players: Array) -> bool:
	if players.size() != NetworkConstants.MAX_PLAYERS:
		return false
	for player: Variant in players:
		if not player is PrototypePlayer or not (player as PrototypePlayer).is_downed():
			return false
	return true


func _run_revive_smoke() -> void:
	if not _revive_smoke or _revive_smoke_damaged or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	var client_player: PrototypePlayer = null
	for player: PrototypePlayer in _spawned_players.values():
		if player.peer_id != NetworkConstants.HOST_PEER_ID:
			client_player = player
	if host_player == null or client_player == null:
		return
	_revive_smoke_damaged = true
	host_player.global_position = Vector2(420.0, 390.0)
	client_player.global_position = Vector2(470.0, 390.0)
	damage_source.damage = float(client_player.health.max_health())
	damage_source.apply_test_hit(client_player)
	print("[REVIVE] Smoke target downed")

	# The harness uses the host's held intent after deterministic positioning; it
	# verifies authority/state convergence, not natural-play spacing or feel.
	if client_player.is_downed() and not _revive_smoke_started:
		_revive_smoke_started = true
		host_player._set_revive_hold(true)


func _run_both_down_smoke() -> void:
	if not _both_down_smoke or _both_down_smoke_triggered or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_both_down_smoke_triggered = true
	for player: PrototypePlayer in _spawned_players.values():
		damage_source.damage = float(player.health.max_health())
		damage_source.apply_test_hit(player)
	print("[SURVIVAL] Both-down smoke applied")


func _run_enemy_smoke(delta: float) -> void:
	if not _enemy_smoke or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_enemy_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	if host_player == null:
		return
	if not _enemy_smoke_positioned and _enemy_smoke_elapsed >= 0.35:
		_enemy_smoke_positioned = true
		host_player.global_position = Vector2(660.0, 390.0)
		basic_enemy.global_position = Vector2(710.0, 390.0)
		for candidate: PrototypePlayer in _spawned_players.values():
			if candidate.peer_id != NetworkConstants.HOST_PEER_ID:
				candidate.global_position = Vector2(660.0, 390.0)
				candidate._remote_position = candidate.global_position
		basic_enemy.profile.melee_attack.damage = float(host_player.health.max_health())
		print("[ENEMY] Smoke positioned")
	if _enemy_smoke_positioned and not _enemy_smoke_attack_started and _enemy_smoke_elapsed >= 0.45:
		_enemy_smoke_attack_started = true
		host_player._start_authoritative_attack(AttackIntent.Value.NORMAL, true)
		print("[ENEMY] Smoke host player attack started")


func _run_enemy_client_smoke(delta: float) -> void:
	_enemy_smoke_elapsed += delta
	if not _enemy_smoke_client_attack_requested and _enemy_smoke_elapsed >= 1.0:
		var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
		if local_player != null:
			_enemy_smoke_client_attack_requested = true
			local_player.global_position = Vector2(660.0, 390.0)
			local_player._request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, AttackIntent.Value.NORMAL, true, local_player.global_position)
			print("[ENEMY] Smoke client player attack requested")
	if _enemy_smoke_client_attack_requested and not _enemy_smoke_client_convergence_logged and _enemy_smoke_elapsed >= 2.0:
		_enemy_smoke_client_convergence_logged = true
		print("[ENEMY] Smoke client enemy convergence hp_changed=%s hp=%d" % [basic_enemy.health.current_health < basic_enemy.profile.max_health, basic_enemy.health.current_health])


func _run_enemy_reset_smoke(delta: float) -> void:
	if not _enemy_reset_smoke or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_enemy_smoke_elapsed += delta
	if not _enemy_reset_smoke_dirty and _enemy_smoke_elapsed >= 0.35:
		_enemy_reset_smoke_dirty = true
		basic_enemy.health.receive_authoritative_damage(30.0)
		basic_enemy.global_position += Vector2(90.0, -20.0)
		basic_enemy.velocity = Vector2(75.0, -180.0)
		basic_enemy.launch_count = 2
		basic_enemy.brain.target_peer_id = NetworkConstants.HOST_PEER_ID
		basic_enemy.state = EnemyState.Value.HIT_REACTION
		basic_enemy.combat.request(AttackIntent.Value.NORMAL, true)
		basic_enemy.combat.advance_authoritative(basic_enemy.profile.melee_attack.startup_time + 0.01, true, 1.0)
		print("[ENEMY] Reset smoke dirtied enemy state")
		return
	if _enemy_reset_smoke_dirty and not _both_down_smoke_triggered and _enemy_smoke_elapsed >= 0.60:
		_both_down_smoke_triggered = true
		# Keep this field dirty into the actual both-DOWNED reset call; earlier
		# airborne setup can legitimately land before this deterministic trigger.
		basic_enemy.launch_count = 2
		for player: PrototypePlayer in _spawned_players.values():
			damage_source.damage = float(player.health.max_health())
			damage_source.apply_test_hit(player)
		print("[ENEMY] Reset smoke both players downed")
		return
	if _both_down_smoke_triggered and not _enemy_reset_smoke_checked and _enemy_smoke_elapsed >= 0.95:
		_enemy_reset_smoke_checked = true
		print("[ENEMY] Reset smoke completed")


func _run_enemy_lick_smoke(delta: float) -> void:
	if not _enemy_lick_smoke or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_enemy_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	var client_player: PrototypePlayer = null
	for player: PrototypePlayer in _spawned_players.values():
		if player.peer_id != NetworkConstants.HOST_PEER_ID:
			client_player = player
	if host_player == null or client_player == null:
		return
	if not _enemy_lick_smoke_started and _enemy_smoke_elapsed >= 0.35:
		_enemy_lick_smoke_started = true
		host_player.global_position = Vector2(660.0, 390.0)
		client_player.global_position = Vector2(700.0, 390.0)
		basic_enemy.global_position = Vector2(745.0, 390.0)
		basic_enemy.profile.melee_attack.damage = float(client_player.health.max_health())
		damage_source.damage = float(host_player.health.max_health())
		damage_source.apply_test_hit(host_player)
		client_player._set_revive_hold(true)
		print("[ENEMY] Lick smoke started: Butters DOWNED, Void reviving, enemy target should be Void")
		return
	if _enemy_lick_smoke_started and not _enemy_lick_smoke_progress_logged and client_player.revive.is_channeling and client_player.revive.progress > 0.0:
		_enemy_lick_smoke_progress_logged = true
		print("[ENEMY] Lick smoke progress=%.2f target=%d" % [client_player.revive.progress, basic_enemy.brain.target_peer_id])
	if _enemy_lick_smoke_started and not _enemy_lick_smoke_checked and _enemy_smoke_elapsed >= 1.50:
		_enemy_lick_smoke_checked = true
		var reset_clean: bool = not host_player.is_downed() and not client_player.is_downed() and not client_player.revive.is_channeling and is_zero_approx(client_player.revive.progress) and basic_enemy.state == EnemyState.Value.IDLE and basic_enemy.combat.phase() == AttackPhase.Value.READY and not basic_enemy.combat.hitbox.monitoring
		print("[ENEMY] Lick smoke reset clean=%s count=%d" % [reset_clean, get_tree().get_nodes_in_group(&"basic_melee_enemy_instances").size()])


func _run_enemy_retarget_smoke(delta: float) -> void:
	if not _enemy_retarget_smoke or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_enemy_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	var client_player: PrototypePlayer = null
	for player: PrototypePlayer in _spawned_players.values():
		if player.peer_id != NetworkConstants.HOST_PEER_ID:
			client_player = player
	if host_player == null or client_player == null:
		return
	if not _enemy_retarget_smoke_started and _enemy_smoke_elapsed >= 0.35:
		_enemy_retarget_smoke_started = true
		# The host player is the reviver: its own _request_local_revive() holds
		# authoritatively in-process under --enemy-retarget-smoke (see player.gd),
		# so the channel is sustained without a room-driven per-frame RPC that
		# would otherwise race the real client's own idle (holding=false) input.
		# Enemy starts well outside detection range so it cannot interrupt the
		# real revive channel; this isolates ordinary post-revive retargeting.
		host_player.global_position = Vector2(660.0, 390.0)
		client_player.global_position = Vector2(700.0, 390.0)
		basic_enemy.global_position = Vector2(1600.0, 390.0)
		damage_source.damage = float(client_player.health.max_health())
		damage_source.apply_test_hit(client_player)
		print("[ENEMY] Retarget smoke started: void DOWNED, host reviving out of enemy range")
	if _enemy_retarget_smoke_started and not _enemy_retarget_smoke_revived:
		if client_player.is_downed():
			return
		_enemy_retarget_smoke_revived = true
		_enemy_retarget_smoke_revived_at = _enemy_smoke_elapsed
		# Move the freshly revived player nearest to the enemy and the previous
		# survivor out of range; ordinary nearest-ACTIVE selection is the only
		# thing that can now put the enemy back on the revived player.
		client_player.global_position = Vector2(900.0, 390.0)
		host_player.global_position = Vector2(1600.0, 390.0)
		basic_enemy.global_position = Vector2(950.0, 390.0)
		print("[ENEMY] Retarget smoke revived: void ACTIVE again, repositioned nearest")
		return
	if _enemy_retarget_smoke_revived and not _enemy_retarget_smoke_checked and _enemy_smoke_elapsed >= _enemy_retarget_smoke_revived_at + 0.35:
		_enemy_retarget_smoke_checked = true
		var retargeted: bool = basic_enemy.brain.target_peer_id == client_player.peer_id
		print("[ENEMY] Retarget smoke retargeted_to_revived=%s" % retargeted)


func _run_enemy_retarget_client_smoke(delta: float) -> void:
	_enemy_smoke_elapsed += delta
	if not _enemy_retarget_smoke_client_checked and _enemy_smoke_elapsed >= 3.9:
		_enemy_retarget_smoke_client_checked = true
		var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
		var retargeted: bool = local_player != null and basic_enemy.brain.target_peer_id == local_player.peer_id
		print("[ENEMY] Retarget client observed retargeted_to_revived=%s" % retargeted)


func _run_enemy_closure_client_smoke(delta: float) -> void:
	_enemy_smoke_elapsed += delta
	if _enemy_smoke_client_attack_requested or _enemy_smoke_elapsed < 1.20:
		return
	_enemy_smoke_client_attack_requested = true
	var clean: bool = basic_enemy.health.current_health == basic_enemy.profile.max_health and basic_enemy.state == EnemyState.Value.IDLE and basic_enemy.brain.target_peer_id == 0 and basic_enemy.combat.replicated_phase == AttackPhase.Value.READY and basic_enemy.launch_count == 0
	print("[ENEMY] Closure client converged clean=%s count=%d" % [clean, get_tree().get_nodes_in_group(&"basic_melee_enemy_instances").size()])
