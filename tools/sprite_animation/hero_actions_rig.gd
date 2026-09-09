extends "res://tools/sprite_animation/cat_pose_rig.gd"
var action: String = ""
var action_phase: float = 0.0
func configure(source: Image, identity: String) -> void:
	super.configure(source, identity)
	rig_material.shader.code = rig_material.shader.code.replace("step(0.065, min(c.r, c.b) - c.g) * (1.0 - step(0.22, c.g))", "max(step(0.28, min(c.r, c.b) - c.g), step(0.055, min(c.r, c.b) - c.g) * (1.0 - step(0.30, c.g)))")
	move_child(limbs[3],get_child_count()-1)
func pose(animation: String, phase: float) -> void:
	super.pose("idle",phase)
	body.scale = (Vector2(49,30) if character_id == "butters" else Vector2(47,28))/body.texture.get_size()
	action = animation
	action_phase = phase
	var pulse: float = sin(phase*PI)
	var strike: float = sin(clampf((phase-.2)/.6,0,1)*PI)
	var windup: float = sin(clampf(phase/.4,0,1)*PI)
	head.texture = parts["head"]
	var move := Vector2.ZERO
	if animation == "attack":
		move = Vector2(strike*4-windup*4,-strike*2)
		head.rotation = -windup*.12+strike*.12
		_pose_limb(limbs[3],Vector2(84,84)+move,Vector2(87+strike*29,99-strike*22),10)
		_pose_limb(limbs[1],Vector2(92,84)+move,Vector2(97+strike*9,106-strike*8),10)
	if animation == "upperclaw":
		move = Vector2(-pulse*3,-pulse*17)
		body.rotation = -pulse*.3
		head.rotation = -pulse*.2
		_pose_limb(limbs[3],Vector2(82,80)+move,Vector2(103,94-pulse*57),11)
		_pose_limb(limbs[1],Vector2(90,82)+move,Vector2(102,101-pulse*36),10)
	if animation == "belly_bash":
		move = Vector2(pulse*5,-pulse*9)
		body.rotation = -pulse*.25
		body.scale.y *= 1+pulse*.18
		head.rotation = -pulse*.18
		_pose_limb(limbs[3],Vector2(83,82)+move,Vector2(99,97-pulse*26),11)
		_pose_limb(limbs[1],Vector2(91,82)+move,Vector2(106,101-pulse*24),10)
	if animation == "hurt":
		move = Vector2(-pulse*7,pulse*3)
		head.rotation = -pulse*.18
		tail.rotation -= pulse*.3
		head.texture = parts["blink"]
	if animation == "downed":
		move = Vector2(0,16+sin(phase*TAU)*.6)
		head.position.y += 14
		head.rotation = .35
		head.texture = parts["blink"]
		tail.rotation = -.25
		for i: int in range(4):
			_pose_limb(limbs[i],Vector2(54 if i%2==0 else 86,100),Vector2(63 if i%2==0 else 99,108),10)
	if animation == "lick_revive":
		move = Vector2(-2,5)
		head.position += Vector2(1,12+sin(phase*TAU)*2)
		head.rotation = .25+sin(phase*TAU)*.06
		head.texture = parts["blink"]
	if animation == "victory":
		move = Vector2(0,-absf(sin(phase*TAU))*8)
		tail.rotation = -.2+sin(phase*TAU)*.15
		_pose_limb(limbs[3],Vector2(84,84)+move,Vector2(94,74)+move,10)
		_pose_limb(limbs[1],Vector2(92,84)+move,Vector2(107,79)+move,10)
	body.position += move
	head.position += move
	tail.position += move
	queue_redraw()
func _draw() -> void:
	if action == "lick_revive":
		var length: float = 2+maxf(0,sin(action_phase*TAU))*6
		draw_rect(Rect2(Vector2(head.position.x+10,head.position.y+15).round(),Vector2(3,length)),Color("#ed8091"))
		draw_rect(Rect2(Vector2(head.position.x+11,head.position.y+16).round(),Vector2(1,maxf(1,length-2))),Color("#b94f6e"))
	if action in ["attack","upperclaw"] and action_phase > .3 and action_phase < .7:
		var y: float = 70-sin(action_phase*PI)*30 if action == "upperclaw" else 83
		for i: int in range(3):
			draw_line(Vector2(110+i*3,y+7),Vector2(114+i*3,y),Color("#ede6c8"),1.0)
