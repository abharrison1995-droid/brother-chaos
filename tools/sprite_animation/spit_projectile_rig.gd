extends Node2D
var orb: Sprite2D
var source_regions: Dictionary = {}
var phase_value: float = 0.0
func configure(source: Image, _identity: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cell := Vector2i(source.get_width()/3,source.get_height()/3)
	var area := Rect2i(cell*2,cell)
	var used: Rect2i = source.get_region(area).get_used_rect()
	used.position += area.position
	var atlas := AtlasTexture.new()
	atlas.atlas = ImageTexture.create_from_image(source)
	atlas.region = Rect2(used)
	source_regions.orb = [used.position.x,used.position.y,used.size.x,used.size.y]
	orb = Sprite2D.new()
	orb.texture = atlas
	add_child(orb)
	pose("default",0)
func pose(_animation: String, phase: float) -> void:
	phase_value = phase
	orb.position = Vector2(64,64)
	orb.rotation = phase*TAU
	orb.scale = Vector2.ONE*(29+sin(phase*TAU)*2)/orb.texture.get_width()
	queue_redraw()
func _draw() -> void:
	for i: int in range(4):
		var x: float = 41-i*5+fposmod(phase_value*12,5)
		draw_rect(Rect2(x,62+sin(phase_value*TAU+i)*3,3,3),Color(.1,.85,.85,.8-i*.16))

