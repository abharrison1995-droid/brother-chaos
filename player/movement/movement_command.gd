class_name MovementCommand
extends RefCounted

var horizontal: float = 0.0
var sprint_held: bool = false
var jump_pressed: bool = false
var dash_pressed: bool = false

static func from_input() -> MovementCommand:
	var command := MovementCommand.new()
	command.horizontal = Input.get_axis(&"move_left", &"move_right")
	command.sprint_held = Input.is_action_pressed(&"sprint")
	command.jump_pressed = Input.is_action_just_pressed(&"jump")
	command.dash_pressed = Input.is_action_just_pressed(&"dash")
	return command
