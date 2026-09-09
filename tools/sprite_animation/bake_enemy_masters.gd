extends SceneTree
## Render generated master art through a chroma material. Sources stay intact.
const OUTPUT: String = "res://assets/sprite-cleanup/enemies-v1/"
const IDS: Array[String] = ["scrapper_noir", "siam_bruiser", "biscuit_spitter", "jabba"]
const RIG: Script = preload("res://tools/sprite_animation/cat_pose_rig.gd")
var failures: int = 0

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Master rendering needs a graphics backend; omit --headless.")
		quit(1)
		return
	var helper := Node2D.new()
	helper.set_script(RIG)
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    float chroma = min(c.r, c.b) - c.g;
    float matte = max(step(0.28, chroma), step(0.065, chroma) * (1.0 - step(0.22, c.g)));
    COLOR = vec4(c.rgb, c.a * (1.0 - matte));
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var manifest: Dictionary = {"stage": "master-pose review, not animation sheets", "characters": {}}
	for identity: String in IDS:
		var source: Image = Image.load_from_file(ProjectSettings.globalize_path(OUTPUT + "source/" + identity + ".png"))
		var region: Rect2i = helper._part_bounds(source, Rect2i(Vector2i.ZERO, source.get_size()))
		var atlas := AtlasTexture.new()
		atlas.atlas = ImageTexture.create_from_image(source)
		atlas.region = Rect2(region)
		var bounds: Dictionary = {}
		for size: int in [512, 128]:
			var viewport := SubViewport.new()
			viewport.size = Vector2i(size, size)
			viewport.transparent_bg = true
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(viewport)
			var sprite := Sprite2D.new()
			sprite.texture = atlas
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.material = material
			var fit: Vector2 = Vector2(448, 416) if size == 512 else (Vector2(110, 94) if identity == "jabba" else Vector2(88, 72))
			var ratio: float = minf(fit.x / region.size.x, fit.y / region.size.y)
			sprite.scale = Vector2.ONE * ratio
			var baseline: float = 472.0 if size == 512 else 108.0
			sprite.position = Vector2(size / 2.0, baseline - region.size.y * ratio / 2.0)
			viewport.add_child(sprite)
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered: Image = viewport.get_texture().get_image()
			var used: Rect2i = rendered.get_used_rect()
			var bad: int = 0
			for y: int in range(size):
				for x: int in range(size):
					var c: Color = rendered.get_pixel(x, y)
					if c.a > 0.1 and RIG.is_matte(c): bad += 1
			if used.size.x == 0 or used.position.x <= 0 or used.position.y <= 0 or used.end.x >= size or used.end.y >= size or bad > 0 or rendered.detect_alpha() == Image.ALPHA_NONE:
				failures += 1
				push_error("Invalid rendered master: %s %d" % [identity, size])
			var suffix: String = "-master.png" if size == 512 else "-idle-128.png"
			assert(rendered.save_png(OUTPUT + identity + suffix) == OK)
			bounds[str(size)] = [used.position.x, used.position.y, used.size.x, used.size.y]
			viewport.queue_free()
			await process_frame
		manifest.characters[identity] = bounds
		print("[ENEMY ART] %s: transparent 512px master and 128px idle sample" % identity)
	helper.free()
	var file := FileAccess.open(OUTPUT + "manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t"))
	file.close()
	print("[ENEMY ART] invalid outputs: %d" % failures)
	quit(failures)
