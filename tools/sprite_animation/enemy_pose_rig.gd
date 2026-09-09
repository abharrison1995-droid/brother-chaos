extends "res://tools/sprite_animation/cat_pose_rig.gd"
## Review-only deterministic enemy rig; does not modify runtime actors.

func configure(source: Image, identity: String) -> void:
	super.configure(source, identity)
	# Remove pale matte fringes as well as saturated magenta before limb shading.
	rig_material.shader.code = rig_material.shader.code.replace("step(0.065, min(c.r, c.b) - c.g) * (1.0 - step(0.22, c.g))", "max(step(0.28, min(c.r, c.b) - c.g), step(0.055, min(c.r, c.b) - c.g) * (1.0 - step(0.30, c.g)))")
	if identity == "jabba":
		limbs[0].modulate = Color.WHITE
		limbs[1].modulate = Color.WHITE
		move_child(limbs[1], get_child_count() - 1)
		move_child(limbs[3], get_child_count() - 1)
	pose("idle", 0.0)

func _part_bounds(source: Image, cell: Rect2i) -> Rect2i:
	if character_id == "jabba":
		# Jabba's large torso crosses the nominal grid; explicit non-overlapping crops.
		var index: int = cell.position.x / 512 + (cell.position.y / 512) * 3
		var regions: Array[Rect2i] = [Rect2i(0, 0, 430, 510), Rect2i(440, 0, 650, 635), Rect2i(1100, 0, 436, 510), Rect2i(0, 640, 512, 384), Rect2i(512, 650, 512, 374), Rect2i(1024, 640, 512, 384)]
		cell = regions[index]
	return super._part_bounds(source, cell)

func pose(animation: String, phase: float) -> void:
	var boss: bool = character_id == "jabba"
	var heavy: bool = character_id == "siam_bruiser"
	var walking: bool = animation == "walk"
	var attack: bool = animation == "attack"
	var hurt: bool = animation == "hurt"
	var dead: bool = animation == "dead"
	var angle: float = phase * TAU
	var strike: float = sin(clampf((phase - 0.28) / 0.5, 0.0, 1.0) * PI) if attack else 0.0
	var windup: float = sin(clampf(phase / 0.4, 0.0, 1.0) * PI) if attack else 0.0
	var recoil: float = sin(phase * PI) if hurt else 0.0
	var collapse: float = smoothstep(0.0, 0.8, phase) if dead else 0.0
	scale = Vector2.ONE
	position = Vector2.ZERO
	var bounce: float = sin(angle) * 1.1
	if walking: bounce = -absf(sin(angle * 2.0)) * (2.0 if boss or heavy else 3.0)
	if dead: bounce = 0.0
	var origin := Vector2(strike * (3.0 if boss else 7.0) - windup * 3.0 - recoil * 5.0, bounce)
	if boss and attack: origin.y -= windup * 9.0
	var body_size := Vector2(76, 61) if boss else (Vector2(53, 35) if heavy else Vector2(49, 29))
	body.scale = body_size / body.texture.get_size()
	body.position = (Vector2(72, 76) if boss else Vector2(66, 82)) + origin
	body.rotation = sin(angle) * 0.025 if walking else -windup * 0.08 + recoil * 0.06
	body.position.y += collapse * (18.0 if boss else 17.0)
	body.scale.y *= 1.0 - collapse * (0.25 if boss else 0.12)
	head.texture = parts["blink" if (attack and phase >= 0.25 and phase < 0.8) or hurt else "head"]
	var head_size := Vector2(35, 29) if boss else (Vector2(34, 38) if heavy else Vector2(35, 36))
	head.scale = head_size / head.texture.get_size()
	head.position = (Vector2(80, 39) if boss else Vector2(88, 62)) + origin + Vector2(strike * 2.0, sin(angle + 0.5))
	head.rotation = -windup * 0.1 + strike * 0.08 - recoil * 0.18 + collapse * 0.35
	head.position.y += collapse * (36.0 if boss else 32.0)
	var tail_size := Vector2(33, 20) if boss else (Vector2(30, 14) if heavy else Vector2(29, 40))
	tail.scale = tail_size / tail.texture.get_size()
	tail.offset = Vector2(-tail.texture.get_width() * 0.95, -tail.texture.get_height() * 0.9)
	tail.flip_h = heavy
	tail.position = (Vector2(38, 99) if boss else Vector2(45, 82)) + origin
	if heavy: tail.position.x += 8.0
	tail.rotation = sin(angle - 0.5) * 0.09 + recoil * 0.15
	tail.rotation -= collapse * (0.0 if boss or heavy else 0.65)
	tail.position.y += collapse * (4.0 if boss else 13.0)
	var hips: Array[Vector2] = [Vector2(55, 86), Vector2(88, 84), Vector2(49, 87), Vector2(81, 86)]
	var feet: Array[Vector2] = [Vector2(58, 108), Vector2(91, 108), Vector2(47, 108), Vector2(79, 108)]
	if boss:
		hips = [Vector2(53, 100), Vector2(54, 64), Vector2(95, 100), Vector2(96, 64)]
		feet = [Vector2(49, 108), Vector2(57, 77), Vector2(99, 108), Vector2(95, 78)]
	for index: int in range(4):
		var foot: Vector2 = feet[index]
		hips[index].y += collapse * (12.0 if boss and index % 2 == 1 else 8.0)
		foot.y = lerpf(foot.y, 108.0 if index % 2 == 0 or not boss else 97.0, collapse)
		if walking:
			var step_phase: float = phase + [0.5, 0.0, 0.0, 0.5][index]
			foot.x += sin(step_phase * TAU) * (3.0 if boss else 8.0)
			foot.y -= maxf(0.0, cos(step_phase * TAU)) * (3.0 if boss else 8.0)
		if attack and index % 2 == 1:
			if boss:
				foot += Vector2(strike * 4.0, -windup * 16.0 + strike * 9.0)
			elif character_id != "biscuit_spitter":
				foot += Vector2(strike * 16.0, -sin(clampf(phase / 0.8, 0.0, 1.0) * PI) * 21.0)
		var width: float = (14.0 if index % 2 == 0 else 11.0) if boss or heavy else (12.0 if index % 2 == 0 else 9.0)
		_pose_limb(limbs[index], hips[index] + origin, foot + Vector2(origin.x, 0), width)
