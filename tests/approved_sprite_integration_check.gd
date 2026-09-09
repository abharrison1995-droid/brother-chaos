extends SceneTree
var failed: int = 0
var passed: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	if value: passed += 1
	else:
		failed += 1
		push_error(message)

func texture_path(sprite: AnimatedSprite2D, clip: StringName) -> String:
	var texture := sprite.sprite_frames.get_frame_texture(clip,0) as AtlasTexture
	return texture.atlas.resource_path if texture != null else ""

func check_all_frames(sprite: AnimatedSprite2D, identity: String) -> void:
	var valid: bool = true
	for clip: StringName in sprite.sprite_frames.get_animation_names():
		for index: int in range(sprite.sprite_frames.get_frame_count(clip)):
			var atlas := sprite.sprite_frames.get_frame_texture(clip,index) as AtlasTexture
			if atlas == null or not atlas.atlas.resource_path.begins_with(ApprovedSpriteLibrary.ROOT): valid = false
	check(valid,identity+" uses no legacy texture in any frame")

func run() -> void:
	var room := (load("res://prototype/rooms/level1_vertical_slice.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame
	var players: Array[Node] = room.get_node("Players").get_children()
	check(not players.is_empty(),"Real level spawns a player")
	for player: Node in players:
		var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
		check_all_frames(sprite,"Player")
		check(texture_path(sprite,&"idle").contains("animation-v1/"),"Player uses approved idle")
		check(texture_path(sprite,&"jump").contains("animation-v2/"),"Player uses approved traversal")
		check(sprite.sprite_frames.has_animation(&"landing"),"Player contains approved landing")
		check(sprite.sprite_frames.has_animation(&"lick_revive"),"Uncovered revive action remains available")
		player._replicate_survival_state(player.health.current_health,player.health.life_state,Vector2.ZERO,.2,player.global_position)
		player._update_animation()
		check(sprite.animation == &"hurt","Survival replication triggers replacement hurt clip")
		player._replicate_survival_state(player.health.current_health,player.health.life_state,Vector2.ZERO,0.0,player.global_position)
		room._replicate_slice_complete()
		player._update_animation()
		check(sprite.animation == &"victory","Level completion triggers replacement victory clip")
	for id: String in ["butters","void"]:
		var frames := SpriteFrames.new()
		ApprovedSpriteLibrary.apply_player(frames,id)
		var standalone := AnimatedSprite2D.new()
		standalone.sprite_frames = frames
		check_all_frames(standalone,id)
		standalone.free()
		check(frames.get_frame_count(&"run") == 12 and frames.get_frame_count(&"dash") == 12,id+" approved movement clips")
	for pair: Array in [["fast_street_cat","scrapper_noir"],["tank_street_cat","siam_bruiser"],["ranged_street_cat","biscuit_spitter"],["jabba_the_cat","jabba"]]:
		var enemy := (load("res://prototype/enemies/"+pair[0]+".tscn") as PackedScene).instantiate()
		root.add_child(enemy)
		var sprite: AnimatedSprite2D = enemy.get_node("AnimatedSprite2D")
		check_all_frames(sprite,pair[0])
		check(texture_path(sprite,&"idle").ends_with(pair[1]+"-animations.png"),pair[0]+" approved identity")
		check(sprite.sprite_frames.get_frame_count(&"dead") == 12,pair[0]+" new defeat frames")
		if pair[1] == "jabba":
			check(texture_path(sprite,&"slam").contains("enemies-v2/"),"Jabba uses new slam")
			check(sprite.sprite_frames.has_animation(&"charge"),"Jabba uncovered charge remains available")
			check(texture_path(sprite,&"charge").contains("action-completion-v1/"),"Jabba replacement roll")
			check(texture_path(sprite,&"swat").contains("action-completion-v1/"),"Jabba replacement swat")
		enemy.queue_free()
	var mama := (load("res://prototype/narrative/mama_kuo_presentation.tscn") as PackedScene).instantiate()
	root.add_child(mama)
	var mama_sprite: AnimatedSprite2D = mama.get_node("AnimatedSprite2D")
	check_all_frames(mama_sprite,"Mama Kuo")
	check(texture_path(mama_sprite,&"idle").contains("mama-kuo-v3/"),"Mama uses young black-haired v3")
	mama.set_telepathic_style(true)
	check(mama_sprite.animation == &"telepathy","Mama telepathy plays approved clip")
	var catcher := (load("res://prototype/narrative/cat_catcher_presentation.tscn") as PackedScene).instantiate()
	root.add_child(catcher)
	var catcher_sprite: AnimatedSprite2D = catcher.get_node("AnimatedSprite2D")
	check_all_frames(catcher_sprite,"Cat Catcher")
	check(texture_path(catcher_sprite,&"idle").contains("characters-v2/cat_catcher"),"Cat Catcher approved default")
	catcher.play_presentation(&"net_sweep")
	check(catcher_sprite.animation == &"net_sweep","Cat Catcher actions available")
	var projectile := (load("res://core/enemy/enemy_projectile.tscn") as PackedScene).instantiate()
	root.add_child(projectile)
	var projectile_sprite: AnimatedSprite2D = projectile.get_node("AnimatedSprite2D")
	check_all_frames(projectile_sprite,"Biscuit projectile")
	check(texture_path(projectile_sprite,&"default").contains("action-completion-v1/"),"Projectile uses new effect")
	projectile.queue_free()
	room.queue_free()
	mama.queue_free()
	catcher.queue_free()
	await process_frame
	print("[APPROVED ART] %d passed, %d failed" % [passed,failed])
	quit(failed)
