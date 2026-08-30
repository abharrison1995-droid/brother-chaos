class_name JabbaEnemyFixture
extends Node2D

## Physics-capable test-only fixture instantiating the production JabbaTheCat
## scene together with production player scenes and a real collision floor,
## mirroring Level1EnemyFixture/RuntimeEnemyFixture's approach. It duplicates
## no Jabba behaviour of its own.
const JABBA_SCENE: PackedScene = preload("res://prototype/enemies/jabba_the_cat.tscn")
const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")

var jabba: JabbaTheCat
var butters: PrototypePlayer
var void_player: PrototypePlayer
var floor_body: StaticBody2D

## Offset well clear of any other native fixture's coordinate space.
const ORIGIN_OFFSET: Vector2 = Vector2(90000.0, 0.0)


func setup() -> void:
	floor_body = _make_floor(ORIGIN_OFFSET + Vector2(1500.0, 470.0), Vector2(3000.0, 48.0))
	jabba = JABBA_SCENE.instantiate() as JabbaTheCat
	jabba.global_position = ORIGIN_OFFSET + Vector2(700.0, 350.0)
	add_child(jabba)
	butters = _spawn_player(1, &"butters", ORIGIN_OFFSET + Vector2(150.0, 390.0))
	void_player = _spawn_player(2, &"void", ORIGIN_OFFSET + Vector2(1600.0, 390.0))
	jabba.combat.authoritative_hit_detected.connect(_resolve_enemy_hit)
	butters.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)
	void_player.get_node("CombatComponent").authoritative_hit_detected.connect(_resolve_player_hit)


func step(frames: int = 1, delta: float = 0.016) -> void:
	for index: int in frames:
		butters._remote_position = butters.global_position
		void_player._remote_position = void_player.global_position
		if jabba.is_physics_processing():
			jabba._physics_process(delta)
		butters._physics_process(delta)
		void_player._physics_process(delta)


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
