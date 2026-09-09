@tool
extends StaticBody2D
## A presentation of replicated encounter state, never an authority source.
@export var encounter_path: NodePath
@export var boss_path: NodePath
var _shape: CollisionShape2D
var _open: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(24, 1400)
	_shape.shape = rectangle
	_shape.position.y = -700
	add_child(_shape)

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var opened: bool = false
	if not encounter_path.is_empty():
		var region := get_node_or_null(encounter_path) as EncounterRegion
		opened = region != null and region.is_completed
	elif not boss_path.is_empty():
		var boss := get_node_or_null(boss_path) as JabbaTheCat
		opened = boss != null and boss.health.is_dead
	if opened != _open:
		_open = opened
		_shape.set_deferred("disabled", opened)
		queue_redraw()

func _draw() -> void:
	if _open:
		return
	for i: int in range(5):
		draw_line(Vector2(-14 + i * 7, -235), Vector2(-14 + i * 7, -1400), Color(0.65, 0.5, 0.82, 0.25), 2)
		draw_line(Vector2(-14 + i * 7, 0), Vector2(-14 + i * 7, -235), Color("a68bd0"), 2)
	draw_rect(Rect2(-19, -240, 38, 12), Color("463759"))
	draw_circle(Vector2(0, -255), 8, Color("d2a0ec"))
