extends Node2D
## Standalone presentation rigs; existing game entities never reference this script.
var identity: String
var actor: Node2D
var art: Dictionary[String, Sprite2D] = {}
var source_regions: Dictionary = {}
var clip_name: String = "idle"
var phase_value: float = 0.0

func configure(source: Image, character: String) -> void:
	identity = character
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor = Node2D.new()
	add_child(actor)
	var names: Array = ["head", "body", "trail", "left_arm", "right_arm", "face"] if identity == "mama_kuo" else ["head", "body", "net", "left_arm", "right_arm", "left_leg", "right_leg", "face", "orb"]
	var rows: int = 2 if identity == "mama_kuo" else 3
	var cell := Vector2i(source.get_width() / 3, source.get_height() / rows)
	var texture := ImageTexture.create_from_image(source)
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 c=texture(TEXTURE,UV);
 float key=max(step(.28,min(c.r,c.b)-c.g),step(.055,min(c.r,c.b)-c.g)*(1.0-step(.30,c.g)));
 COLOR=vec4(c.rgb,c.a*(1.0-key))*tint;
}"""
	material.shader = shader
	for i: int in range(names.size()):
		var area := Rect2i(Vector2i(i % 3, i / 3) * cell, cell)
		var minimum: Vector2i = area.end
		var maximum: Vector2i = area.position
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				var c: Color = source.get_pixel(x,y)
				var matte: bool = identity == "mama_kuo" and minf(c.r,c.b)-c.g > .1
				if c.a > .1 and not matte:
					minimum = minimum.min(Vector2i(x,y))
					maximum = maximum.max(Vector2i(x,y))
		assert(maximum.x > minimum.x and maximum.y > minimum.y)
		var bounds := Rect2i(minimum, maximum-minimum+Vector2i.ONE)
		source_regions[names[i]] = [bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y]
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(bounds)
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		if identity == "mama_kuo": sprite.material = material
		actor.add_child(sprite)
		art[names[i]] = sprite
	art.face.visible = false
	for key: String in (["trail","left_arm","right_arm","body","head"] if identity == "mama_kuo" else ["left_leg","right_leg","left_arm","body","right_arm","head","net","orb"]):
		actor.move_child(art[key],actor.get_child_count()-1)
	neutral_head = art.head.texture
	pose("idle",0.0)

func place(key: String, at: Vector2, size: Vector2, angle: float = 0.0) -> void:
	var sprite: Sprite2D = art[key]
	sprite.position = at.round()
	sprite.rotation = angle
	sprite.scale = size / sprite.texture.get_size()
	sprite.modulate = Color.WHITE
	sprite.visible = true

func pose(animation: String, phase: float) -> void:
	clip_name = animation
	phase_value = phase
	actor.position = Vector2(64,108)
	actor.rotation = 0.0
	actor.modulate = Color.WHITE
	art.head.texture = art.face.texture if animation in ["talk","taunt","cast","hurt","concern"] and int(phase*8.0)%2 == 0 else _head_texture()
	if identity == "mama_kuo": _mama_pose(animation,phase)
	else: _catcher_pose(animation,phase)
	queue_redraw()

var neutral_head: Texture2D
func _head_texture() -> Texture2D:
	return neutral_head

func _mama_pose(animation: String, phase: float) -> void:
	var a: float = phase*TAU
	var pulse: float = sin(phase*PI)
	var bob: float = sin(a)*(2.5 if animation == "float" else 1.0)
	actor.position.y += bob
	if animation == "appear": actor.modulate.a = phase; actor.position.y += (1-phase)*10
	if animation == "disappear": actor.modulate.a = 1-phase; actor.position.y -= phase*10
	if animation == "hurt": actor.position.x -= pulse*4; actor.rotation = -pulse*.09
	var expressive: bool = animation in ["gesture","blessing","telepathy","concern"]
	place("trail",Vector2(sin(a)*1.5,-16),Vector2(28+sin(a)*1.0,36),sin(a)*.04)
	place("body",Vector2(0,-48),Vector2(25,30),sin(a)*.012)
	place("left_arm",Vector2(-14,-47),Vector2(13,30),pulse*.65 if expressive else sin(a)*.035)
	place("right_arm",Vector2(15,-49),Vector2(17,25),-pulse*.5 if expressive else sin(a+.5)*.04)
	place("head",Vector2(0,-75),Vector2(36,43),-pulse*.08 if animation == "concern" else sin(a)*.02)
	art.left_arm.position = Vector2(-13,-59) + Vector2(0,13).rotated(art.left_arm.rotation)
	art.right_arm.position = Vector2(14,-59) + Vector2(0,11).rotated(art.right_arm.rotation)
	if animation == "blessing": art.trail.modulate = Color(1,1,.8)

func _catcher_pose(animation: String, phase: float) -> void:
	var a: float = phase*TAU
	var pulse: float = sin(phase*PI)
	var moving: bool = animation in ["walk","run"]
	var windup: float = sin(clampf(phase/.45,0,1)*PI)
	var strike: float = sin(clampf((phase-.3)/.5,0,1)*PI)
	var bob: float = -absf(sin(a))*(2.5 if animation == "run" else 1.0)
	actor.position.y += bob
	if animation == "hurt": actor.position.x -= pulse*5; actor.rotation = -pulse*.1
	if animation == "stagger": actor.position.x += sin(a*2)*pulse*4; actor.rotation = sin(a)*pulse*.12
	if animation == "dead":
		var fall: float = smoothstep(0,.85,phase)
		actor.position = Vector2(64+fall*36,108-fall*8)
		actor.rotation = -fall*PI/2
	place("left_leg",Vector2(-7,-13),Vector2(13,28),sin(a)*.3 if moving else .04)
	place("right_leg",Vector2(6,-13),Vector2(13,28),-sin(a)*.3 if moving else -.04)
	art.left_leg.modulate = Color(.82,.85,.92)
	place("body",Vector2(-2,-43),Vector2(29,44),.05 if animation == "run" else sin(a)*.018)
	place("head",Vector2(0,-76),Vector2(31,39),pulse*.1 if animation == "taunt" else sin(a)*.025)
	place("left_arm",Vector2(-15,-44),Vector2(11,31),sin(a)*.25 if moving else .06)
	place("right_arm",Vector2(14,-44),Vector2(12,31),-.25)
	place("net",Vector2(24,-45),Vector2(22,62),.22+sin(a)*.035)
	if animation in ["net_sweep","capture"]:
		actor.position.x -= strike*7.0
		art.net.position += Vector2(strike*5,-windup*5)
		art.net.rotation = .22-windup*.45 + strike*.45
		art.right_arm.rotation -= strike*.6
	if animation == "taunt": art.left_arm.rotation = pulse*.9
	if animation == "cast": art.left_arm.rotation = pulse*1.0; art.right_arm.rotation = -pulse*.5
	# Rotate from the shoulders and pin the net handle to the gripping hand.
	art.left_arm.position = Vector2(-13,-57) + Vector2(0,14).rotated(art.left_arm.rotation)
	art.right_arm.position = Vector2(11,-56) + Vector2(0,13).rotated(art.right_arm.rotation)
	var grip: Vector2 = art.right_arm.position + Vector2(0,12).rotated(art.right_arm.rotation)
	art.net.position = grip - Vector2(0,20).rotated(art.net.rotation)
	place("orb",Vector2(-28,-55),Vector2(16,16)*(0.75+pulse*.5),-a*.2)
	art.orb.visible = animation == "cast"
	art.orb.modulate.a = pulse
	if animation == "capture":
		art.orb.visible = true
		art.orb.position = art.net.position + Vector2(0,-20)
		art.orb.modulate.a = strike*.7
	if animation == "dead": art.net.visible = false

func _draw() -> void:
	if identity != "mama_kuo" or clip_name not in ["telepathy","blessing"]: return
	var strength: float = sin(phase_value*PI)
	var color := Color(.88,.76,1,strength) if clip_name == "telepathy" else Color(1,.9,.45,strength)
	for i: int in range(10):
		var a: float = TAU*float(i)/10 + phase_value*.5
		var point := Vector2(64,29)+Vector2(cos(a)*24,sin(a)*15)
		draw_rect(Rect2(point.round(),Vector2(2,2)),color)


