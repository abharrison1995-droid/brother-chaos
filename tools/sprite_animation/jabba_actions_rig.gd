extends "res://tools/sprite_animation/enemy_pose_rig.gd"
func pose(animation: String, phase: float) -> void:
	super.pose("idle",phase)
	rotation = 0
	scale = Vector2.ONE
	position = Vector2.ZERO
	tail.visible = true
	for limb: Sprite2D in limbs: limb.visible = true
	if animation == "charge":
		# Tuck the extremities before rotating a compact silhouette around its centre.
		tail.visible = false
		head.position = Vector2(78,61)
		for i: int in range(4): limbs[i].visible = false
		rotation = phase*TAU
		scale = Vector2(.94,.94)
		position = Vector2(64,67)-Vector2(72,77).rotated(rotation)*.94
	elif animation == "swat":
		var strike: float = sin(clampf((phase-.25)/.6,0,1)*PI)
		var windup: float = sin(clampf(phase/.45,0,1)*PI)
		head.texture = parts["blink"] if strike>.1 else parts["head"]
		head.scale = Vector2(35,29)/head.texture.get_size()
		head.rotation = -windup*.12+strike*.1
		body.rotation = -windup*.04+strike*.06
		_pose_limb(limbs[3],Vector2(95,64),Vector2(94+strike*22,77-windup*22),14)
		_pose_limb(limbs[1],Vector2(54,64),Vector2(57,77-windup*4),11)
