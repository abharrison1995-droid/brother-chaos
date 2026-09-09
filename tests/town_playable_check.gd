extends SceneTree
## Real scene regression check. Optional --town-capture saves rendered previews.
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
	print("[TOWN] %s %s" % ["PASS" if condition else "FAIL", description])

func _run() -> void:
	var packed := load("res://prototype/rooms/level1_vertical_slice.tscn") as PackedScene
	var room := packed.instantiate()
	root.add_child(room)
	current_scene = room
	await create_timer(0.3).timeout
	var player := room.get_node("Players").get_child(0) as PrototypePlayer
	_check(player != null, "normal scene spawns player")
	var region: EncounterRegion = room.get_node("Encounters/Fast")
	var gate: StaticBody2D = room.get_node("TownGates/FastGate")
	_check(not gate.get("_open"), "encounter gate starts closed")
	region.activate_authoritatively()
	for enemy: StandardEnemy in region.enemies():
		var health := enemy.get("health") as EnemyHealthComponent
		health.receive_authoritative_damage(float(health.max_health()))
	await create_timer(0.1).timeout
	_check(region.is_completed and gate.get("_open"), "defeat opens gate")
	region.reset_authoritatively()
	await create_timer(0.1).timeout
	_check(gate.get("_open"), "cleared gate survives checkpoint reset")
	var tank: EncounterRegion = room.get_node("Encounters/Tank")
	tank.activate_authoritatively()
	tank.reset_authoritatively()
	await create_timer(0.1).timeout
	_check(not room.get_node("TownGates/TankGate").get("_open"), "unfinished encounter stays gated after reset")
	player.health.receive_authoritative_damage(float(player.health.max_health()))
	await process_frame
	player._update_animation()
	_check(player.get_node("AnimatedSprite2D").animation == &"downed", "downed sprite overrides movement")
	player.health.restore_full()
	player.revive.apply_replicated_state(2, 0.5, true)
	player._update_animation()
	_check(player.get_node("AnimatedSprite2D").animation == &"lick_revive", "revive sprite overrides movement")
	player.revive.reset()
	if OS.get_cmdline_user_args().has("--town-capture"):
		var capture_directory: String = ProjectSettings.globalize_path("user://town-review")
		DirAccess.make_dir_recursive_absolute(capture_directory)
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture_directory.path_join("town.png"))
		room.runner.start_sequence(&"level1_intro")
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture_directory.path_join("dialogue.png"))
		room.dialogue_box.hide_dialogue()
		player.restore_camera_focus()
		player.global_position = Vector2(6030, 390)
		player.get_node("LocalCamera").reset_smoothing()
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture_directory.path_join("facility.png"))
		print("[TOWN] Captures: %s" % capture_directory)
	room.queue_free()
	await process_frame
	root.get_node("NetworkSession").shutdown()
	print("[TOWN] failures=%d" % failures)
	quit(failures)
