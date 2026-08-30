class_name Level1EnemyFixture
extends Node2D

## Physics-capable test-only fixture instantiating the production Fast/Tank/
## Ranged Street Cat scenes together with production player scenes and a real
## collision floor, mirroring RuntimeEnemyFixture's approach for the Phase 10
## BasicMeleeEnemy. It duplicates no enemy behaviour of its own.
const FAST_CAT_SCENE: PackedScene = preload("res://prototype/enemies/fast_street_cat.tscn")
const TANK_CAT_SCENE: PackedScene = preload("res://prototype/enemies/tank_street_cat.tscn")
const RANGED_CAT_SCENE: PackedScene = preload("res://prototype/enemies/ranged_street_cat.tscn")
const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")

var fast_cat: BasicMeleeEnemy
var tank_cat: BasicMeleeEnemy
var ranged_cat: RangedStreetCat
var butters: PrototypePlayer
var void_player: PrototypePlayer
var projectiles: Node2D
var floor_body: StaticBody2D


## Offset well clear of any other native fixture's coordinate space (e.g.
## RuntimeEnemyFixture's ~0-1300 range). queue_free() on a prior fixture is
## deferred (see PHASE_10 test-runner precedent), so its bodies can still
## physically exist in the same shared PhysicsServer2D world when this
## fixture's own bodies start moving; without this offset, a leftover body
## from an earlier test can produce a spurious move_and_slide() collision.
const ORIGIN_OFFSET: Vector2 = Vector2(50000.0, 0.0)


func setup() -> void:
	floor_body = _make_floor(ORIGIN_OFFSET + Vector2(1500.0, 470.0), Vector2(3000.0, 48.0))
	projectiles = Node2D.new()
	add_child(projectiles)
	fast_cat = FAST_CAT_SCENE.instantiate() as BasicMeleeEnemy
	fast_cat.global_position = ORIGIN_OFFSET + Vector2(300.0, 390.0)
	add_child(fast_cat)
	tank_cat = TANK_CAT_SCENE.instantiate() as BasicMeleeEnemy
	tank_cat.global_position = ORIGIN_OFFSET + Vector2(700.0, 390.0)
	add_child(tank_cat)
	ranged_cat = RANGED_CAT_SCENE.instantiate() as RangedStreetCat
	ranged_cat.global_position = ORIGIN_OFFSET + Vector2(1100.0, 390.0)
	add_child(ranged_cat)
	ranged_cat.set_projectile_container(projectiles)
	butters = _spawn_player(1, &"butters", ORIGIN_OFFSET + Vector2(150.0, 390.0))
	void_player = _spawn_player(2, &"void", ORIGIN_OFFSET + Vector2(1600.0, 390.0))
	fast_cat.combat.authoritative_hit_detected.connect(_resolve_enemy_hit)
	tank_cat.combat.authoritative_hit_detected.connect(_resolve_enemy_hit)
	butters.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)
	void_player.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)


func step(frames: int = 1, delta: float = 0.016) -> void:
	for index: int in frames:
		# void_player's peer_id (2) never matches this no-multiplayer-peer
		# harness's default local unique id (1), so PrototypePlayer treats it
		# as a REMOTE player and _simulate_remote_movement() would otherwise
		# continuously lerp its position back toward a stale _remote_position
		# (last synced at spawn) instead of wherever a test just placed it.
		# Syncing both every frame makes that lerp a no-op; harmless for
		# butters, which is already its own authority here.
		butters._remote_position = butters.global_position
		void_player._remote_position = void_player.global_position
		# is_physics_processing() (set via set_physics_process) is honoured
		# explicitly because this harness always drives _physics_process
		# manually for determinism; the engine's own automatic invocation
		# (which set_physics_process normally gates) never runs here.
		if fast_cat.is_physics_processing():
			fast_cat._physics_process(delta)
		if tank_cat.is_physics_processing():
			tank_cat._physics_process(delta)
		if ranged_cat.is_physics_processing():
			ranged_cat._physics_process(delta)
		butters._physics_process(delta)
		void_player._physics_process(delta)
		for projectile: Node in projectiles.get_children():
			if projectile is EnemyProjectile:
				(projectile as EnemyProjectile)._physics_process(delta)


func projectile_count() -> int:
	return projectiles.get_child_count()


func player_attack(player: PrototypePlayer, intent: AttackIntent.Value, grounded: bool, frames: int = 30) -> void:
	player._start_authoritative_attack(intent, grounded)
	step(frames)


func _resolve_player_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	COMBAT_RESULT_BRIDGE.resolve_player_attack_hit_any(hurtbox, attack, facing)


func _resolve_enemy_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing)


func _make_floor(position: Vector2, size: Vector2) -> StaticBody2D:
	var floor_node := StaticBody2D.new()
	floor_node.position = position
	var floor_shape := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	floor_shape.shape = shape
	floor_node.add_child(floor_shape)
	add_child(floor_node)
	return floor_node


func _spawn_player(peer: int, character: StringName, position: Vector2) -> PrototypePlayer:
	var player := PLAYER_SCENE.instantiate() as PrototypePlayer
	player.global_position = position
	add_child(player)
	var movement: CharacterMovementProfile = preload("res://data/characters/butters_movement_profile.tres") if character == &"butters" else preload("res://data/characters/void_movement_profile.tres")
	var combat: CharacterCombatProfile = preload("res://data/combat/butters_combat_profile.tres") if character == &"butters" else preload("res://data/combat/void_combat_profile.tres")
	var survival: CharacterSurvivalProfile = preload("res://data/survival/butters_survival_profile.tres") if character == &"butters" else preload("res://data/survival/void_survival_profile.tres")
	player.configure(peer, character, movement, combat, survival, preload("res://data/revive/revive_tuning.tres"))
	return player
