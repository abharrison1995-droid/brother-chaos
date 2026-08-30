class_name Level1EnemyTestRoom
extends MovementTestRoom

## Phase 11 greybox room proving the Level 1 standard enemy roster (Fast/Tank/
## Ranged Street Cat) coexists safely. It intentionally does not extend
## CombatTestRoom: that room's single `basic_enemy` reference is the Phase 10
## regression fixture and is preserved untouched elsewhere. This room instead
## generalises hit routing and both-down reset over however many StandardEnemy
## instances actually exist, per the Phase 11 multiple-enemy requirement.
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")

@onready var fast_cat: BasicMeleeEnemy = $FastStreetCat
@onready var tank_cat: BasicMeleeEnemy = $TankStreetCat
@onready var ranged_cat: RangedStreetCat = $RangedStreetCat
@onready var projectiles: Node2D = $Projectiles
@onready var damage_source: DeterministicDamageSource = $DeterministicDamageSource

var _both_down_reset_pending: bool = false
var _multi_enemy_smoke: bool = false
var _multi_enemy_smoke_elapsed: float = 0.0
var _multi_enemy_smoke_fast_done: bool = false
var _multi_enemy_smoke_tank_done: bool = false
var _multi_enemy_smoke_client_positioned: bool = false
var _multi_enemy_smoke_client_teleported: bool = false
var _multi_enemy_smoke_client_requested: bool = false
var _multi_enemy_smoke_client_checked: bool = false
var _projectile_smoke: bool = false
var _projectile_smoke_elapsed: float = 0.0
var _projectile_smoke_positioned: bool = false
var _projectile_smoke_checked: bool = false
var _multi_enemy_reset_smoke: bool = false
var _multi_enemy_reset_smoke_elapsed: float = 0.0
var _multi_enemy_reset_smoke_dirty: bool = false
var _multi_enemy_reset_smoke_triggered: bool = false
var _multi_enemy_reset_smoke_checked: bool = false


func _ready() -> void:
	player_spawned.connect(_on_player_spawned)
	super()
	ranged_cat.set_projectile_container(projectiles)
	for enemy: Node in get_tree().get_nodes_in_group(StandardEnemy.GROUP_NAME):
		if enemy is BasicMeleeEnemy:
			(enemy as BasicMeleeEnemy).combat.authoritative_hit_detected.connect(_on_enemy_authoritative_hit)
	damage_source.authoritative_player_hit.connect(_on_authoritative_player_hit)
	_multi_enemy_smoke = OS.get_cmdline_user_args().has("--multi-enemy-smoke")
	_projectile_smoke = OS.get_cmdline_user_args().has("--projectile-smoke")
	_multi_enemy_reset_smoke = OS.get_cmdline_user_args().has("--multi-enemy-reset-smoke")


func _on_player_spawned(player: PrototypePlayer) -> void:
	var combat: CombatComponent = player.get_node("CombatComponent") as CombatComponent
	combat.authoritative_hit_detected.connect(_on_player_authoritative_hit)


func _on_player_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server():
		return
	if COMBAT_RESULT_BRIDGE.resolve_player_attack_hit_any(hurtbox, attack, facing_direction):
		var enemy: StandardEnemy = hurtbox.combat_owner as StandardEnemy
		print("[ENEMY] Room resolved enemy hit: name=%s attack=%s" % [enemy.name, attack.attack_id])


func _on_enemy_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if multiplayer.is_server() and COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing_direction):
		var player := hurtbox.combat_owner as PrototypePlayer
		if player != null:
			print("[ENEMY] Room resolved player hit: target=%d hp=%d" % [player.peer_id, player.health.current_health])


func _on_authoritative_player_hit(target: PrototypePlayer, damage: float, knockback: Vector2) -> void:
	if target.receive_authoritative_damage(damage, knockback):
		print("[SURVIVAL] Host resolved test-source hit: target=%d hp=%d" % [target.peer_id, target.health.current_health])


func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and _spawned_players.size() == NetworkConstants.MAX_PLAYERS:
		_handle_both_downed_reset()
		_run_multi_enemy_smoke(delta)
		_run_projectile_smoke(delta)
		_run_multi_enemy_reset_smoke(delta)
	if not multiplayer.is_server() and (_multi_enemy_smoke or _multi_enemy_reset_smoke):
		_run_client_checks(delta)


func _handle_both_downed_reset() -> void:
	if _both_down_reset_pending:
		return
	if not CombatTestRoom.should_reset_encounter(_spawned_players.values()):
		return
	_both_down_reset_pending = true
	print("[SURVIVAL] Both players downed; resetting encounter")
	for player: PrototypePlayer in _spawned_players.values():
		player.reset_encounter_authoritatively(_spawn_position(player.peer_id))
	var enemies: Array = get_tree().get_nodes_in_group(StandardEnemy.GROUP_NAME)
	for enemy: Node in enemies:
		enemy.reset_authoritatively()
	if _multi_enemy_reset_smoke:
		var clean: bool = true
		for enemy: Node in enemies:
			if enemy.health.is_dead or enemy.health.current_health != enemy.health.max_health():
				clean = false
		# queue_free() on a stale projectile is deferred to end-of-frame, so an
		# immediate count here would race that cleanup; the client's later
		# convergence check (_run_client_checks) is the meaningful proof point
		# for "no stale projectiles survive reset".
		print("[ENEMY] Multi-enemy reset immediate clean=%s enemy_count=%d" % [clean, enemies.size()])
	_both_down_reset_pending = false


func _run_multi_enemy_smoke(delta: float) -> void:
	if not _multi_enemy_smoke:
		return
	_multi_enemy_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	if host_player == null:
		return
	# The first scripted attack waits notably longer than "both players are
	# spawned" alone would suggest is necessary: with three enemies replicating
	# state every physics tick, the reliable channel's initial burst of traffic
	# can still be delivering the client's own Player_1 mirror-spawn RPC when
	# _spawned_players first reports both peers present server-side. Firing an
	# authoritative-attack RPC (which references that same not-yet-locally-
	# existing node) into that window produces a harmless but noisy transient
	# "Node not found" error on the client; this buffer gives that backlog time
	# to drain before the first cross-referencing RPC goes out.
	if not _multi_enemy_smoke_fast_done and _multi_enemy_smoke_elapsed >= 0.75:
		_multi_enemy_smoke_fast_done = true
		host_player.global_position = fast_cat.global_position - Vector2(45.0, 0.0)
		host_player._start_authoritative_attack(AttackIntent.Value.NORMAL, true)
		print("[ENEMY] Multi-enemy smoke: host attacked Fast Cat")
	if not _multi_enemy_smoke_tank_done and _multi_enemy_smoke_elapsed >= 1.3:
		_multi_enemy_smoke_tank_done = true
		host_player.global_position = tank_cat.global_position - Vector2(50.0, 0.0)
		host_player._start_authoritative_attack(AttackIntent.Value.NORMAL, true)
		print("[ENEMY] Multi-enemy smoke: host attacked Tank Cat")
	if _multi_enemy_smoke_tank_done and not _multi_enemy_smoke_client_positioned and _multi_enemy_smoke_elapsed >= 1.8:
		_multi_enemy_smoke_client_positioned = true
		host_player.global_position = ranged_cat.global_position + Vector2(400.0, 0.0)
		# Freeze the Ranged Cat's own AI for this one deterministic melee-hit
		# proof only; its preferred-range retreat would otherwise make it a
		# moving target and race the attack's short hitbox window. This does
		# not change its gameplay logic, only whether this harness ticks it.
		ranged_cat.set_physics_process(false)
		print("[ENEMY] Multi-enemy smoke: host moved clear, Ranged Cat held for client attack")


func _run_client_checks(delta: float) -> void:
	if _multi_enemy_smoke:
		_multi_enemy_smoke_elapsed += delta
		# The client teleports itself first and only attacks after a short
		# buffer: PrototypePlayer._send_state fires every physics frame once
		# past its initial delay, continuously refreshing the host's cached
		# _remote_position for this peer from the client's own real position.
		# Requesting the attack in the same frame as the teleport would still
		# race that in-flight state and read as a forged, too-far-away report.
		if not _multi_enemy_smoke_client_teleported and _multi_enemy_smoke_elapsed >= 2.2:
			_multi_enemy_smoke_client_teleported = true
			var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
			if local_player != null:
				local_player.global_position = ranged_cat.global_position - Vector2(55.0, 0.0)
		if _multi_enemy_smoke_client_teleported and not _multi_enemy_smoke_client_requested and _multi_enemy_smoke_elapsed >= 2.5:
			_multi_enemy_smoke_client_requested = true
			var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
			if local_player != null:
				local_player._request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, AttackIntent.Value.NORMAL, true, local_player.global_position)
				print("[ENEMY] Multi-enemy smoke: client attack requested on Ranged Cat")
		if _multi_enemy_smoke_client_requested and not _multi_enemy_smoke_client_checked and _multi_enemy_smoke_elapsed >= 2.8:
			_multi_enemy_smoke_client_checked = true
			print("[ENEMY] Multi-enemy smoke client convergence: fast_hp=%d tank_hp=%d ranged_hp=%d" % [fast_cat.health.current_health, tank_cat.health.current_health, ranged_cat.health.current_health])
	if _multi_enemy_reset_smoke:
		_multi_enemy_reset_smoke_elapsed += delta
		# Checked at 2.3s: the two projectiles above fire at 0.35s, so by this
		# point 1.95s has elapsed since the first one spawned — comfortably
		# past its own 1.6s lifespan (PHASE_11_REPAIR_ADDENDUM.md item 3/5),
		# so a clean/undamaged result here cannot be explained by the
		# projectiles having merely expired naturally on schedule.
		if not _multi_enemy_reset_smoke_checked and _multi_enemy_reset_smoke_elapsed >= 2.3:
			_multi_enemy_reset_smoke_checked = true
			var clean: bool = not fast_cat.health.is_dead and fast_cat.health.current_health == fast_cat.health.max_health() \
				and not tank_cat.health.is_dead and tank_cat.health.current_health == tank_cat.health.max_health() \
				and not ranged_cat.health.is_dead and ranged_cat.health.current_health == ranged_cat.health.max_health()
			print("[ENEMY] Multi-enemy reset client converged clean=%s stale_projectiles=%d" % [clean, projectiles.get_child_count()])


func _run_projectile_smoke(delta: float) -> void:
	if not _projectile_smoke:
		return
	_projectile_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	var client_player: PrototypePlayer = null
	for player: PrototypePlayer in _spawned_players.values():
		if player.peer_id != NetworkConstants.HOST_PEER_ID:
			client_player = player
	if host_player == null or client_player == null:
		return
	if not _projectile_smoke_positioned and _projectile_smoke_elapsed >= 0.35:
		_projectile_smoke_positioned = true
		var band_position: float = ranged_cat.global_position.x - ranged_cat.profile.preferred_range_min - 30.0
		host_player.global_position = Vector2(band_position, ranged_cat.global_position.y)
		client_player.global_position = Vector2(band_position, ranged_cat.global_position.y)
		client_player._remote_position = client_player.global_position
		print("[ENEMY] Projectile smoke positioned")
	if _projectile_smoke_positioned and not _projectile_smoke_checked and _projectile_smoke_elapsed >= 2.2:
		_projectile_smoke_checked = true
		print("[ENEMY] Projectile smoke client_hp=%d" % client_player.health.current_health)


func _run_multi_enemy_reset_smoke(delta: float) -> void:
	if not _multi_enemy_reset_smoke:
		return
	_multi_enemy_reset_smoke_elapsed += delta
	if not _multi_enemy_reset_smoke_dirty and _multi_enemy_reset_smoke_elapsed >= 0.35:
		_multi_enemy_reset_smoke_dirty = true
		fast_cat.health.receive_authoritative_damage(20.0)
		tank_cat.health.receive_authoritative_damage(30.0)
		tank_cat.global_position += Vector2(40.0, 0.0)
		ranged_cat.health.receive_authoritative_damage(10.0)
		ranged_cat.global_position += Vector2(-40.0, 0.0)
		# Two projectiles, not one: proves reset invalidates every in-flight
		# projectile from this enemy, not just whichever one a single-shot
		# check happened to catch (PHASE_11_REPAIR_ADDENDUM.md item 4). Their
		# exact names are logged so the integration check can assert, by
		# name, that neither ever resolves a hit later — a precise proof that
		# survives unrelated ongoing melee combat from the other archetypes
		# rather than a broad "no player damage at all" check that would.
		ranged_cat._fire_projectile()
		var dirty_projectile_id_1: int = ranged_cat._projectile_spawn_count
		ranged_cat._fire_projectile()
		var dirty_projectile_id_2: int = ranged_cat._projectile_spawn_count
		print("[ENEMY] Multi-enemy reset smoke dirtied all three archetypes and fired two projectiles: %s_Projectile_%d %s_Projectile_%d" % [ranged_cat.name, dirty_projectile_id_1, ranged_cat.name, dirty_projectile_id_2])
	if _multi_enemy_reset_smoke_dirty and not _multi_enemy_reset_smoke_triggered and _multi_enemy_reset_smoke_elapsed >= 0.55:
		_multi_enemy_reset_smoke_triggered = true
		for player: PrototypePlayer in _spawned_players.values():
			damage_source.damage = float(player.health.max_health())
			damage_source.apply_test_hit(player)
