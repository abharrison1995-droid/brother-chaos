class_name RuntimeEnemyFixture
extends Node2D

## Small physics-capable test-only fixture. It instantiates the production enemy
## scene and production player scene; it does not duplicate enemy behaviour.
const ENEMY_SCENE: PackedScene = preload("res://prototype/enemies/basic_melee_enemy.tscn")
const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")

var enemy: BasicMeleeEnemy
var butters: PrototypePlayer
var void_player: PrototypePlayer
var left_floor: StaticBody2D
var right_floor: StaticBody2D
var bridge_floor: StaticBody2D


func setup() -> void:
	# The fixture begins with a real gap from x=450 to x=550.  The enemy's
	# production floor ray must therefore stop it before the edge.  Restoring
	# bridge_floor closes that same physical gap for the resume assertion.
	left_floor = _make_floor(Vector2(225.0, 470.0), Vector2(450.0, 48.0))
	right_floor = _make_floor(Vector2(800.0, 470.0), Vector2(500.0, 48.0))
	bridge_floor = _make_floor(Vector2(500.0, 470.0), Vector2(100.0, 48.0))
	bridge_floor.collision_layer = 0
	bridge_floor.collision_mask = 0
	enemy = ENEMY_SCENE.instantiate() as BasicMeleeEnemy
	enemy.global_position = Vector2(320.0, 390.0)
	add_child(enemy)
	butters = _spawn_player(1, &"butters", Vector2(520.0, 390.0))
	void_player = _spawn_player(2, &"void", Vector2(620.0, 390.0))
	butters.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)
	void_player.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)
	enemy.combat.authoritative_hit_detected.connect(_resolve_enemy_hit)


func step(frames: int = 1, delta: float = 0.016) -> void:
	for index: int in frames:
		enemy._physics_process(delta)
		butters._physics_process(delta)
		void_player._physics_process(delta)


func set_gap_open(open: bool) -> void:
	bridge_floor.collision_layer = 0 if open else 1
	bridge_floor.collision_mask = 0 if open else 1


func player_attack(player: PrototypePlayer, intent: AttackIntent.Value, grounded: bool, frames: int = 40) -> void:
	player._start_authoritative_attack(intent, grounded)
	for index: int in frames:
		# Full player hitbox -> production room bridge -> production enemy result
		# path, while keeping the enemy AI out of authored player-verb placement.
		# Enemy reaction is invoked by the bridge itself.
		butters._physics_process(0.016)
		void_player._physics_process(0.016)


func enemy_count() -> int:
	return get_tree().get_nodes_in_group(&"basic_melee_enemy_instances").size()


func _make_floor(position: Vector2, size: Vector2) -> StaticBody2D:
	var floor := StaticBody2D.new()
	floor.position = position
	var floor_shape := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	floor_shape.shape = shape
	floor.add_child(floor_shape)
	add_child(floor)
	return floor


func _spawn_player(peer: int, character: StringName, position: Vector2) -> PrototypePlayer:
	var player := PLAYER_SCENE.instantiate() as PrototypePlayer
	player.global_position = position
	add_child(player)
	var movement: CharacterMovementProfile = preload("res://data/characters/butters_movement_profile.tres") if character == &"butters" else preload("res://data/characters/void_movement_profile.tres")
	var combat: CharacterCombatProfile = preload("res://data/combat/butters_combat_profile.tres") if character == &"butters" else preload("res://data/combat/void_combat_profile.tres")
	var survival: CharacterSurvivalProfile = preload("res://data/survival/butters_survival_profile.tres") if character == &"butters" else preload("res://data/survival/void_survival_profile.tres")
	player.configure(peer, character, movement, combat, survival, preload("res://data/revive/revive_tuning.tres"))
	return player


func _resolve_player_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	COMBAT_RESULT_BRIDGE.resolve_player_attack_hit(hurtbox, attack, facing, enemy)


func _resolve_enemy_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing)
