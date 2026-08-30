class_name HurtboxComponent
extends Area2D

const DEBUG_SETTING: StringName = &"brother_chaos/combat_debug_enabled"

## A reusable damageable region. It owns no HP or damage rules.
@export var team: StringName = &"targets"
var combat_owner: Node


func _ready() -> void:
	add_to_group(&"combat_hurtboxes")


func configure(owner_node: Node, owner_team: StringName) -> void:
	combat_owner = owner_node
	team = owner_team
	queue_redraw()


func _draw() -> void:
	if not bool(ProjectSettings.get_setting(DEBUG_SETTING, true)):
		return
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return
	var size: Vector2 = (shape_node.shape as RectangleShape2D).size
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, Color(0.22, 0.92, 0.55, 0.12), true)
	draw_rect(rect, Color(0.30, 1.0, 0.64, 0.7), false, 1.0)
