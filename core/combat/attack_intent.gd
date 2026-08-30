class_name AttackIntent
extends RefCounted

enum Value { NONE, NORMAL, UPPERCLAW, SLAM }


static func from_input(is_grounded: bool) -> Value:
	if not Input.is_action_just_pressed(&"attack"):
		return Value.NONE
	if not is_grounded and Input.is_action_pressed(&"move_down"):
		return Value.SLAM
	if Input.is_action_pressed(&"move_up"):
		return Value.UPPERCLAW
	return Value.NORMAL
