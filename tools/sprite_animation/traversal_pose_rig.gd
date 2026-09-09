extends "res://tools/sprite_animation/cat_pose_rig.gd"
## Additional poses reuse the approved parts and leave the v1 rig unchanged.
func pose(animation: String, phase: float) -> void:
	if animation == "idle" or animation == "run":
		super.pose(animation, phase)
		return
	super.pose("idle", 0.0)
	var t: float = clampf(phase * 12.0 / 11.0, 0.0, 1.0)
	var heavy: bool = character_id == "butters"
	var origin := Vector2.ZERO
	var squash := Vector2.ONE
	var tilt: float = 0.0
	var tail_angle: float = 0.0
	var hip_positions: Array[Vector2] = [Vector2(60, 85), Vector2(92, 85), Vector2(52, 86), Vector2(84, 86)]
	var rest: Array[Vector2] = [Vector2(65, 108), Vector2(97, 108), Vector2(51, 108), Vector2(84, 108)]
	var feet: Array[Vector2] = rest.duplicate()
	match animation:
		"jump":
			if t < 0.25:
				var amount: float = sin(t / 0.25 * PI / 2)
				origin.y = amount * (7.0 if heavy else 5.0)
				squash = Vector2(1.0 + 0.08 * amount, 1.0 - 0.16 * amount)
				tilt = amount * -0.05
			else:
				var flight: float = smoothstep(0.25, 1.0, t)
				origin.y = lerpf(6.0, -8.0, minf((t - 0.25) * 5.0, 1.0))
				tilt = -sin(flight * PI) * (0.12 if heavy else 0.18)
				var tucked: Array[Vector2] = [Vector2(66, 92), Vector2(102, 84), Vector2(57, 94), Vector2(90, 86)]
				for i: int in range(4): feet[i] = rest[i].lerp(tucked[i], flight)
				squash = Vector2(1.0 - sin(flight * PI) * 0.05, 1.0 + sin(flight * PI) * 0.07)
			tail_angle = 0.16 * sin(t * PI)
		"fall":
			var wave: float = sin(phase * TAU)
			origin.y = -7.0 + wave * 0.8
			tilt = 0.04 + wave * 0.02
			tail_angle = -0.18 + wave * 0.06
			feet = [Vector2(58, 100), Vector2(101, 105), Vector2(47, 103), Vector2(89, 107)]
			for i: int in range(4): feet[i].x += wave * (1.0 if i % 2 == 0 else -1.0)
		"landing":
			var impact: float = sin(smoothstep(0.0, 1.0, t) * PI)
			origin.y = impact * (8.0 if heavy else 5.0)
			squash = Vector2(1.0 + impact * 0.10, 1.0 - impact * 0.20)
			tilt = impact * 0.06
			tail_angle = -impact * 0.18
			for i: int in range(4): feet[i].x += impact * (-3.0 if i % 2 == 0 else 3.0)
		"dash":
			var burst: float = sin(smoothstep(0.0, 1.0, t) * PI)
			origin = Vector2(burst * 1.5, burst * (4.0 if heavy else 2.0))
			squash = Vector2(1.0 + burst * (0.12 if heavy else 0.18), 1.0 - burst * 0.14)
			tilt = burst * -0.09
			tail_angle = burst * 0.12
			var streamlined: Array[Vector2] = [Vector2(41, 89), Vector2(81, 98), Vector2(33, 93), Vector2(74, 101)]
			for i: int in range(4): feet[i] = rest[i].lerp(streamlined[i], burst)
	body.position += origin.round()
	body.rotation = tilt
	body.scale = (Vector2(49, 30) if heavy else Vector2(47, 28)) * squash / body.texture.get_size()
	head.position += (origin + Vector2(0, tilt * 25.0)).round()
	head.rotation = tilt * 0.4
	tail.position += origin.round()
	tail.rotation = tail_angle
	for i: int in range(4):
		var hip: Vector2 = hip_positions[i] + origin
		# The animation changes the silhouette, not the actor's world position.
		_pose_limb(limbs[i], hip, feet[i], 13 if i % 2 == 0 else 10)
