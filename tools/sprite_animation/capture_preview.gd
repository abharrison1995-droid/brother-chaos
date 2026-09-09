extends SceneTree

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	var scene := load("res://tools/sprite_animation/locomotion_preview.tscn") as PackedScene
	var preview: Node = scene.instantiate()
	root.add_child(preview)
	current_scene = preview
	await create_timer(0.2).timeout
	for animation: StringName in [&"idle", &"run"]:
		for child_name: String in ["Butters", "Void"]:
			var sprite := preview.get_node(child_name) as AnimatedSprite2D
			sprite.play(animation)
			sprite.frame = 3
			sprite.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://assets/sprite-cleanup/animation-v1/" + animation + "-preview.png")
	preview.queue_free()
	await process_frame
	quit()
