extends SceneTree
## Run with a rendering backend (not --headless); writes only animation-v1.
const RIG_SCRIPT: Script = preload("res://tools/sprite_animation/cat_pose_rig.gd")
const OUTPUT: String = "res://assets/sprite-cleanup/animation-v1/"
const FRAME_SIZE: int = 128
const FRAME_COUNT: int = 12
var failures: int = 0

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Baking requires a rendering backend; omit --headless.")
		quit(1)
		return
	var manifest: Dictionary = {"cell_size": 128, "columns": 12, "rows": {"idle": 0, "run": 1}, "characters": {}}
	for identity: String in ["butters", "void"]:
		var source: Image = Image.load_from_file(ProjectSettings.globalize_path(OUTPUT + "source/" + identity + "-parts.png"))
		assert(source != null)
		var viewport := SubViewport.new()
		viewport.size = Vector2i(FRAME_SIZE, FRAME_SIZE)
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.snap_2d_transforms_to_pixel = true
		root.add_child(viewport)
		var rig := Node2D.new()
		rig.set_script(RIG_SCRIPT)
		viewport.add_child(rig)
		rig.configure(source, identity)
		var sheet := Image.create(FRAME_SIZE * FRAME_COUNT, FRAME_SIZE * 2, false, Image.FORMAT_RGBA8)
		sheet.fill(Color.TRANSPARENT)
		var bounds: Array = []
		for row: int in range(2):
			var animation: String = "idle" if row == 0 else "run"
			for frame: int in range(FRAME_COUNT):
				rig.pose(animation, float(frame) / FRAME_COUNT)
				await process_frame
				await RenderingServer.frame_post_draw
				var rendered: Image = viewport.get_texture().get_image()
				var used: Rect2i = rendered.get_used_rect()
				if used.size.x == 0 or used.position.x <= 0 or used.position.y <= 0 or used.end.x >= FRAME_SIZE or used.end.y >= FRAME_SIZE:
					push_error("Empty or clipped frame: %s %s %d %s" % [identity, animation, frame, used])
					failures += 1
				bounds.append([used.position.x, used.position.y, used.size.x, used.size.y])
				sheet.blit_rect(rendered, Rect2i(0, 0, FRAME_SIZE, FRAME_SIZE), Vector2i(frame * FRAME_SIZE, row * FRAME_SIZE))
		var error: Error = sheet.save_png(OUTPUT + identity + "-locomotion.png")
		assert(error == OK)
		_write_sprite_frames(identity)
		var regions: Dictionary = {}
		for part: String in rig.source_regions:
			var region: Rect2i = rig.source_regions[part]
			regions[part] = [region.position.x, region.position.y, region.size.x, region.size.y]
		manifest.characters[identity] = {"idle_fps": 6, "run_fps": 14 if identity == "butters" else 18, "bounds": bounds, "source_regions": regions}
		print("[BAKE] %s: 24 RGBA frames, 128x128 cells" % identity)
		viewport.queue_free()
		await process_frame
	var file := FileAccess.open(OUTPUT + "manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t"))
	file.close()
	print("[BAKE] clipped/empty frames: %d" % failures)
	quit(failures)

func _write_sprite_frames(identity: String) -> void:
	var content: String = "[gd_resource type=\"SpriteFrames\" load_steps=26 format=3]\n\n[ext_resource type=\"Texture2D\" path=\"%s%s-locomotion.png\" id=\"1\"]\n" % [OUTPUT, identity]
	for index: int in range(24):
		content += "\n[sub_resource type=\"AtlasTexture\" id=\"f%d\"]\natlas = ExtResource(\"1\")\nregion = Rect2(%d, %d, 128, 128)\n" % [index, (index % 12) * 128, (index / 12) * 128]
	content += "\n[resource]\nanimations = ["
	for row: int in range(2):
		if row > 0: content += ", "
		content += "{\n\"frames\": ["
		for frame: int in range(12):
			if frame > 0: content += ", "
			content += "{\"duration\": 1.0, \"texture\": SubResource(\"f%d\")}" % (row * 12 + frame)
		content += "],\n\"loop\": true,\n\"name\": &\"%s\",\n\"speed\": %.1f\n}" % ["idle" if row == 0 else "run", 6.0 if row == 0 else (14.0 if identity == "butters" else 18.0)]
	content += "]\n"
	var file := FileAccess.open(OUTPUT + identity + "-locomotion.tres", FileAccess.WRITE)
	file.store_string(content)
	file.close()
