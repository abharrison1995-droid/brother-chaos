extends Node2D
## Deterministic cutout rig. Source art is generated once; poses are not generated.
const PART_NAMES: Array[String] = ["head", "body", "tail", "front", "hind", "blink"]
var parts: Dictionary[String, AtlasTexture] = {}
var source_regions: Dictionary[String, Rect2i] = {}
var limbs: Array[Sprite2D] = []
var body: Sprite2D
var head: Sprite2D
var tail: Sprite2D
var character_id: String = "butters"
var rig_material: ShaderMaterial

func configure(source: Image, identity: String) -> void:
	character_id = identity
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    float matte = step(0.065, min(c.r, c.b) - c.g) * (1.0 - step(0.22, c.g));
    COLOR = vec4(c.rgb, c.a * (1.0 - matte)) * tint;
}
"""
	rig_material = ShaderMaterial.new()
	rig_material.shader = shader
	var texture := ImageTexture.create_from_image(source)
	var cell := Vector2i(source.get_width() / 3, source.get_height() / 2)
	for index: int in range(6):
		var region: Rect2i = _part_bounds(source, Rect2i(Vector2i(index % 3, index / 3) * cell, cell))
		source_regions[PART_NAMES[index]] = region
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(region)
		parts[PART_NAMES[index]] = atlas
	# Far limbs, tail, torso, near limbs, head: concealed joints overlap.
	limbs.append(_part("hind", Vector2(14, 28)))
	limbs.append(_part("front", Vector2(11, 28)))
	limbs[0].modulate = Color(0.8, 0.8, 0.86)
	limbs[1].modulate = Color(0.8, 0.8, 0.86)
	tail = _part("tail", Vector2(38, 27))
	tail.offset = Vector2(-tail.texture.get_width() * 0.86, -tail.texture.get_height() * 0.5)
	body = _part("body", Vector2(49, 30) if identity == "butters" else Vector2(47, 28))
	body.centered = true
	limbs.append(_part("hind", Vector2(14, 28)))
	limbs.append(_part("front", Vector2(11, 28)))
	move_child(limbs[2], 2)
	move_child(limbs[3], 3)
	head = _part("head", Vector2(38, 35) if identity == "butters" else Vector2(32, 36))
	head.centered = true
	pose("idle", 0.0)

static func is_matte(c: Color) -> bool:
	return minf(c.r, c.b) - c.g >= 0.065 and c.g < 0.22

func _part_bounds(source: Image, cell: Rect2i) -> Rect2i:
	var minimum: Vector2i = cell.end
	var maximum: Vector2i = cell.position
	for y: int in range(cell.position.y, cell.end.y):
		for x: int in range(cell.position.x, cell.end.x):
			if not is_matte(source.get_pixel(x, y)):
				minimum = minimum.min(Vector2i(x, y))
				maximum = maximum.max(Vector2i(x, y))
	assert(maximum.x > minimum.x and maximum.y > minimum.y, "Missing rig part")
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)

func _part(part_name: String, target_size: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = parts[part_name]
	sprite.material = rig_material
	sprite.centered = false
	sprite.scale = target_size / sprite.texture.get_size()
	add_child(sprite)
	return sprite

func pose(animation: String, phase: float) -> void:
	var angle: float = phase * TAU
	var running: bool = animation == "run"
	var bounce: float = -2.0 * (1.0 - cos(angle * 2.0)) if running else sin(angle) * 0.65
	var origin := Vector2(0, bounce)
	body.position = (Vector2(70, 82) + origin).round()
	body.rotation = sin(angle) * 0.035 if running else 0.0
	tail.position = (Vector2(49, 76) + origin).round()
	tail.rotation = sin(angle - 0.5) * (0.16 if running else 0.08)
	head.position = (Vector2(94, 64) + origin + Vector2(0, sin(angle + 0.5) * (0.7 if running else 0.35))).round()
	head.rotation = sin(angle + 0.5) * 0.025 if running else 0.0
	var blinking: bool = not running and phase >= 0.75 and phase < 0.82
	head.texture = parts["blink" if blinking else "head"]
	head.scale = (Vector2(38, 35) if character_id == "butters" else Vector2(32, 36)) / head.texture.get_size()
	# Feet are pinned to the ground for each stance half; swing feet lift.
	var hip_positions: Array[Vector2] = [Vector2(60, 85), Vector2(92, 85), Vector2(52, 86), Vector2(84, 86)]
	var foot_positions: Array[Vector2] = [Vector2(65, 108), Vector2(97, 108), Vector2(51, 108), Vector2(84, 108)]
	var phase_offsets: Array[float] = [0.55, 0.5, 0.05, 0.0]
	for index: int in range(4):
		var foot: Vector2 = foot_positions[index]
		if running:
			var stride_phase: float = fposmod(phase + phase_offsets[index], 1.0)
			var stride: float = 17.0 if character_id == "butters" else 20.0
			if stride_phase < 0.5:
				foot.x += lerpf(stride / 2, -stride / 2, stride_phase * 2)
			else:
				foot.x += lerpf(-stride / 2, stride / 2, (stride_phase - 0.5) * 2)
				foot.y -= sin((stride_phase - 0.5) * TAU) * 10.0
		_pose_limb(limbs[index], hip_positions[index] + origin, foot.round(), 13 if index % 2 == 0 else 10)

func _pose_limb(limb: Sprite2D, hip: Vector2, foot: Vector2, width: float) -> void:
	var direction: Vector2 = foot - hip
	limb.position = hip.round()
	limb.offset = Vector2(-limb.texture.get_width() * 0.5, -limb.texture.get_height() * 0.08)
	limb.rotation = Vector2.DOWN.angle_to(direction)
	limb.scale = Vector2(width / limb.texture.get_width(), direction.length() / (limb.texture.get_height() * 0.92))
