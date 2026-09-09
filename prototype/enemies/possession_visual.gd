extends Node2D
## Cosmetic only. Death/reset is read from existing replicated health.
var _phase: float = 0.0

func _process(delta: float) -> void:
	_phase += delta * 2.0
	var health := get_parent().get("health") as EnemyHealthComponent
	visible = health != null and not health.is_dead
	if visible:
		queue_redraw()

func _draw() -> void:
	var alpha: float = 0.45 + sin(_phase) * 0.15
	draw_arc(Vector2(0, -25), 48, PI, TAU, 20, Color(0.75, 0.4, 0.95, alpha), 2, true)
	for i: int in range(3):
		var angle: float = _phase + float(i) * TAU / 3.0
		draw_circle(Vector2(cos(angle) * 25, -75 + sin(angle) * 7), 3, Color("cfa2ee"))
