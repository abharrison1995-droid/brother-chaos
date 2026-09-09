@tool
extends Node2D
## Decorative only: the level scene owns all collision and encounter positions.
@export var facility_start: float = 5400.0:
	set(value):
		facility_start = value
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-1000, -1200, 9000, 2200), Color("101c30"))
	draw_circle(Vector2(440, -110), 62, Color("d6ddcb"))
	for i: int in range(34):
		var x: float = float(i * 173)
		draw_rect(Rect2(x, 100 - (i % 4) * 42, 145, 350), Color("1b2d43"))
	for i: int in range(15):
		var x: float = float(i * 360 - 80)
		var top: float = float(110 + (i % 3) * 36)
		draw_rect(Rect2(x, top, 326, 446 - top), Color("344452") if i % 2 == 0 else Color("3b3b4c"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 12, top), Vector2(x + 163, top - 85), Vector2(x + 338, top)]), Color("172b3a"))
		draw_line(Vector2(x - 12, top), Vector2(x + 338, top), Color("72818b"), 5)
		for col: int in range(4):
			for row: int in range(2):
				var window := Rect2(x + 25 + col * 75, top + 30 + row * 75, 38, 47)
				draw_rect(window.grow(4), Color("182736"))
				draw_rect(window, Color("b89960") if (i + col + row) % 3 == 0 else Color("536776"))
				draw_line(window.position + Vector2(19, 0), window.position + Vector2(19, 47), Color("283847"), 3)
		draw_rect(Rect2(x + 140, 351, 48, 95), Color("182736"))
		if i % 3 == 1:
			draw_rect(Rect2(x + 12, 322, 300, 15), Color("987966"))
	# The RSPCA is an occupied setting; the Cat Catcher is the antagonist.
	draw_rect(Rect2(facility_start, 30, 1600, 416), Color("526668"))
	draw_rect(Rect2(facility_start, 30, 1600, 22), Color("a3b3a3"))
	draw_rect(Rect2(facility_start + 110, 150, 1400, 296), Color("233f47"))
	for i: int in range(7):
		var x: float = facility_start + 150 + i * 200
		draw_rect(Rect2(x, 195, 140, 235), Color("132b36"))
		for bar: int in range(6):
			draw_line(Vector2(x + bar * 28, 195), Vector2(x + bar * 28, 430), Color("617a7e"), 3)
		draw_rect(Rect2(x, 160, 140, 7), Color("bfd5c6"))
	draw_rect(Rect2(facility_start - 45, 235, 110, 211), Color("162b35"))
	draw_rect(Rect2(facility_start - 53, 230, 126, 10), Color("acb8a0"))
	draw_rect(Rect2(-100, 446, 7300, 38), Color("71817d"))
	draw_rect(Rect2(-100, 454, 7300, 9), Color("b4b49b"))
	draw_rect(Rect2(-100, 484, 7300, 500), Color("162b35"))
	for i: int in range(90):
		draw_line(Vector2(i * 80, 463), Vector2(i * 80, 483), Color("475b61"), 2)
	for i: int in range(8):
		var x: float = float(580 + i * 630)
		draw_line(Vector2(x, 446), Vector2(x, 242), Color("192d39"), 8)
		draw_circle(Vector2(x, 236), 26, Color(0.95, 0.72, 0.35, 0.08))
		draw_rect(Rect2(x - 8, 226, 16, 24), Color("ebbf72"))
