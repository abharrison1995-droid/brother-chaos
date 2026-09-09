extends SceneTree
const OUTPUT: String = "res://assets/sprite-cleanup/characters-v2/"
const RIG: Script = preload("res://tools/sprite_animation/story_character_rig.gd")
var failures: int = 0
func _initialize() -> void:
	bake.call_deferred()
func bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Baking needs a rendering backend.")
		quit(1)
		return
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUTPUT+"clips.json"))
	var manifest: Dictionary = {"cell_size":128,"columns":12,"characters":{}}
	for identity: String in definitions:
		var definition: Dictionary = definitions[identity]
		var source: Image = Image.load_from_file(ProjectSettings.globalize_path(OUTPUT+"source/"+identity+"-parts.png"))
		var viewport := SubViewport.new()
		viewport.size = Vector2i(128,128)
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.snap_2d_transforms_to_pixel = true
		root.add_child(viewport)
		var rig := Node2D.new()
		rig.set_script(RIG)
		viewport.add_child(rig)
		rig.configure(source,identity)
		var sheet := Image.create(1536,128*definition.clips.size(),false,Image.FORMAT_RGBA8)
		sheet.fill(Color.TRANSPARENT)
		var bounds: Array = []
		for row: int in range(definition.clips.size()):
			var animation: String = definition.clips[row]
			for frame: int in range(12):
				rig.pose(animation,float(frame)/(12 if definition.loops[row] else 11))
				await process_frame
				await RenderingServer.frame_post_draw
				var rendered: Image = viewport.get_texture().get_image()
				var used: Rect2i = rendered.get_used_rect()
				var intentional_empty: bool = (animation == "appear" and frame == 0) or (animation == "disappear" and frame == 11)
				if not intentional_empty and (used.size.x == 0 or used.position.x <= 0 or used.position.y <= 0 or used.end.x >= 128 or used.end.y >= 128):
					push_error("Empty or clipped: %s %s %d %s" % [identity,animation,frame,used])
					failures += 1
				bounds.append([used.position.x,used.position.y,used.size.x,used.size.y])
				sheet.blit_rect(rendered,Rect2i(0,0,128,128),Vector2i(frame*128,row*128))
			sheet.get_region(Rect2i(0,row*128,1536,128)).save_png(OUTPUT+identity+"-"+animation+".png")
		assert(sheet.save_png(OUTPUT+identity+"-animations.png") == OK)
		write_frames(identity,definition)
		rig.pose("idle",0)
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(OUTPUT+identity+"-idle-128.png")
		viewport.size = Vector2i(512,512)
		rig.scale = Vector2(4,4)
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(OUTPUT+identity+"-master.png")
		manifest.characters[identity] = {"clips":definition,"bounds":bounds,"source_regions":rig.source_regions}
		print("[BAKE] %s: %d frames" % [identity,definition.clips.size()*12])
		viewport.queue_free()
		await process_frame
	var file := FileAccess.open(OUTPUT+"manifest.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"\t"))
	print("[BAKE] %d invalid frames" % failures)
	quit(failures)
func write_frames(identity: String, definition: Dictionary) -> void:
	var count: int = definition.clips.size()*12
	var content: String = "[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]\n\n[ext_resource type=\"Texture2D\" path=\"%s%s-animations.png\" id=\"1\"]\n" % [count+2,OUTPUT,identity]
	for index: int in range(count):
		content += "\n[sub_resource type=\"AtlasTexture\" id=\"f%d\"]\natlas = ExtResource(\"1\")\nregion = Rect2(%d, %d, 128, 128)\n" % [index,index%12*128,index/12*128]
	content += "\n[resource]\nanimations = ["
	for row: int in range(definition.clips.size()):
		if row > 0: content += ", "
		content += "{\n\"frames\": ["
		for frame: int in range(12):
			if frame > 0: content += ", "
			content += "{\"duration\": 1.0, \"texture\": SubResource(\"f%d\")}" % (row*12+frame)
		content += "],\n\"loop\": %s,\n\"name\": &\"%s\",\n\"speed\": %.1f\n}" % ["true" if definition.loops[row] else "false",definition.clips[row],definition.fps[row]]
	content += "]\n"
	var file := FileAccess.open(OUTPUT+identity+"-animations.tres",FileAccess.WRITE)
	file.store_string(content)

