class_name HitboxComponent
extends Area2D

const HIT_REGISTRY_SCRIPT: Script = preload("res://core/combat/hit_registry.gd")
const DEBUG_SETTING: StringName = &"brother_chaos/combat_debug_enabled"

signal hit_confirmed(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float)

var _attacker: Node
var _attacker_team: StringName = &"players"
var _attack: AttackData
var _facing_direction: float = 1.0
var _registry = HIT_REGISTRY_SCRIPT.new()


func configure(attacker: Node, attacker_team: StringName = &"players") -> void:
	_attacker = attacker
	_attacker_team = attacker_team
	monitoring = false
	monitorable = false
	queue_redraw()


func activate(attack: AttackData, facing_direction: float, activation_id: int) -> void:
	if attack == null:
		return
	_attack = attack
	_facing_direction = facing_direction
	_registry.begin_activation(activation_id)
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape_node != null and shape_node.shape is RectangleShape2D:
		(shape_node.shape as RectangleShape2D).size = attack.hitbox_size
	position = Vector2(attack.hitbox_offset.x * facing_direction, attack.hitbox_offset.y)
	monitoring = true
	queue_redraw()


func deactivate() -> void:
	monitoring = false
	queue_redraw()


func scan() -> void:
	if not monitoring or _attack == null:
		return
	for area: Area2D in get_overlapping_areas():
		if not area is HurtboxComponent:
			continue
		_try_register_hurtbox(area as HurtboxComponent)
	# Area overlap updates can lag one physics tick after activation. The simple
	# rectangle fallback keeps an ACTIVE hit deterministic while preserving the
	# same reusable hurtbox/filter/one-hit path.
	for node: Node in get_tree().get_nodes_in_group(&"combat_hurtboxes"):
		if node is HurtboxComponent and _overlaps_hurtbox(node as HurtboxComponent):
			_try_register_hurtbox(node as HurtboxComponent)


func _try_register_hurtbox(hurtbox: HurtboxComponent) -> void:
	if not can_damage_target(_attacker, _attacker_team, hurtbox):
		return
	if not _registry.register_once(hurtbox):
		return
	hit_confirmed.emit(hurtbox, _attack, _facing_direction)


static func can_damage_target(attacker: Node, attacker_team: StringName, hurtbox: HurtboxComponent) -> bool:
	return hurtbox.combat_owner != attacker and hurtbox.team != attacker_team


func _overlaps_hurtbox(hurtbox: HurtboxComponent) -> bool:
	var shape_node: CollisionShape2D = hurtbox.get_node_or_null("CollisionShape2D")
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return false
	var hurt_size: Vector2 = (shape_node.shape as RectangleShape2D).size
	var hit_rect := Rect2(global_position - _attack.hitbox_size * 0.5, _attack.hitbox_size)
	var hurt_rect := Rect2(hurtbox.global_position - hurt_size * 0.5, hurt_size)
	return hit_rect.intersects(hurt_rect)


func _draw() -> void:
	if not bool(ProjectSettings.get_setting(DEBUG_SETTING, true)) or _attack == null or not monitoring:
		return
	var rect := Rect2(-_attack.hitbox_size * 0.5, _attack.hitbox_size)
	draw_rect(rect, Color(1.0, 0.28, 0.20, 0.28), true)
	draw_rect(rect, Color(1.0, 0.62, 0.25, 0.95), false, 1.5)
