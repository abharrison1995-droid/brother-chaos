extends SceneTree
## Run with a rendering backend (not --headless); writes only enemies-v2.
const RIG_SCRIPT: Script = preload("res://tools/sprite_animation/enemy_pose_rig.gd")
const OUTPUT: String = "res://assets/sprite-cleanup/enemies-v2/"
const CLIPS: Array[String] = ["idle", "walk", "attack", "hurt", "dead"]
const SPEEDS: Array[float] = [8.0, 12.0, 16.0, 18.0, 14.0]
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
	var manifest: Dictionary = {"cell_size": 128, "columns": 12, "rows": {"idle": 0, "walk": 1, "attack": 2, "hurt": 3, "dead": 4}, "characters": {}}
	for identity: String in ["scrapper_noir", "siam_bruiser", "biscuit_spitter", "jabba"]:
		var source: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprite-cleanup/enemies-v2/source/" + identity + "-parts.png"))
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
		var sheet := Image.create(FRAME_SIZE * FRAME_COUNT, FRAME_SIZE * 5, false, Image.FORMAT_RGBA8)
		sheet.fill(Color.TRANSPARENT)
		var bounds: Array = []
		for row: int in range(5):
			var animation: String = CLIPS[row]
			for frame: int in range(FRAME_COUNT):
				rig.pose(animation, float(frame) / (FRAME_COUNT if row < 2 else FRAME_COUNT - 1))
				await process_frame
				await RenderingServer.frame_post_draw
				var rendered: Image = viewport.get_texture().get_image()
				var used: Rect2i = rendered.get_used_rect()
				if used.size.x == 0 or used.position.x <= 0 or used.position.y <= 0 or used.end.x >= FRAME_SIZE or used.end.y >= FRAME_SIZE:
					push_error("Empty or clipped frame: %s %s %d %s" % [identity, animation, frame, used])
					failures += 1
				bounds.append([used.position.x, used.position.y, used.size.x, used.size.y])
				sheet.blit_rect(rendered, Rect2i(0, 0, FRAME_SIZE, FRAME_SIZE), Vector2i(frame * FRAME_SIZE, row * FRAME_SIZE))
		var error: Error = sheet.save_png(OUTPUT + identity + "-animations.png")
		assert(error == OK)
		_write_sprite_frames(identity)
		rig.pose("idle", 0.0)
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(OUTPUT + identity + "-idle-128.png")
		viewport.size = Vector2i(512, 512)
		rig.scale = Vector2(4, 4)
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(OUTPUT + identity + "-master.png")
		var regions: Dictionary = {}
		for part: String in rig.source_regions:
			var region: Rect2i = rig.source_regions[part]
			regions[part] = [region.position.x, region.position.y, region.size.x, region.size.y]
		manifest.characters[identity] = {"fps": SPEEDS, "loops": [true, true, false, false, false], "bounds": bounds, "source_regions": regions}
		print("[BAKE] %s: 60 RGBA frames, 128x128 cells" % identity)
		viewport.queue_free()
		await process_frame
	var file := FileAccess.open(OUTPUT + "manifest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t"))
	file.close()
	print("[BAKE] clipped/empty frames: %d" % failures)
	quit(failures)

func _write_sprite_frames(identity: String) -> void:
	var content: String = "[gd_resource type=\"SpriteFrames\" load_steps=62 format=3]\n\n[ext_resource type=\"Texture2D\" path=\"%s%s-animations.png\" id=\"1\"]\n" % [OUTPUT, identity]
	for index: int in range(60):
		content += "\n[sub_resource type=\"AtlasTexture\" id=\"f%d\"]\natlas = ExtResource(\"1\")\nregion = Rect2(%d, %d, 128, 128)\n" % [index, (index % 12) * 128, (index / 12) * 128]
	content += "\n[resource]\nanimations = ["
	for row: int in range(5):
		if row > 0: content += ", "
		content += "{\n\"frames\": ["
		for frame: int in range(12):
			if frame > 0: content += ", "
			content += "{\"duration\": 1.0, \"texture\": SubResource(\"f%d\")}" % (row * 12 + frame)
		content += "],\n\"loop\": %s,\n\"name\": &\"%s\",\n\"speed\": %.1f\n}" % ["true" if row < 2 else "false", CLIPS[row], SPEEDS[row]]
	content += "]\n"
	var file := FileAccess.open(OUTPUT + identity + "-animations.tres", FileAccess.WRITE)
	file.store_string(content)
	file.close()

