class_name PlayerMovementController
extends RefCounted

## Pure movement state and velocity logic. Player owns collision and networking.
var profile: CharacterMovementProfile
var state: MovementState.Value = MovementState.Value.AIRBORNE
var velocity: Vector2 = Vector2.ZERO
var jump_count: int = 0
var air_dash_used: bool = false
var _dash_elapsed: float = 0.0
var _dash_direction: float = 1.0
var _dash_is_airborne: bool = false
var _facing_direction: float = 1.0

func _init(movement_profile: CharacterMovementProfile) -> void:
	profile = movement_profile

func simulate(command: MovementCommand, is_grounded: bool, delta: float, gravity: float, transient_gravity_multiplier: float = 1.0) -> Vector2:
	if is_grounded:
		_on_grounded()
	if state == MovementState.Value.DASHING:
		_simulate_dash(is_grounded, delta)
		return velocity
	if not is_grounded:
		velocity.y += gravity * profile.gravity_scale * transient_gravity_multiplier * delta
	_apply_horizontal_movement(command, is_grounded, delta)
	if command.jump_pressed:
		_try_jump(is_grounded)
	if command.dash_pressed:
		_try_dash(is_grounded, command.horizontal)
	return velocity

func _on_grounded() -> void:
	if state != MovementState.Value.DASHING:
		state = MovementState.Value.GROUNDED
	jump_count = 0
	air_dash_used = false

func _apply_horizontal_movement(command: MovementCommand, is_grounded: bool, delta: float) -> void:
	if not is_zero_approx(command.horizontal):
		_facing_direction = signf(command.horizontal)
		var target_speed: float = profile.sprint_speed if command.sprint_held else profile.walk_speed
		var acceleration: float = profile.ground_acceleration if is_grounded else profile.air_acceleration
		velocity.x = move_toward(velocity.x, command.horizontal * target_speed, acceleration * delta)
		return
	var deceleration: float = profile.ground_deceleration if is_grounded else profile.air_acceleration
	velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)

func _try_jump(is_grounded: bool) -> void:
	if is_grounded:
		jump_count = 1
		velocity.y = profile.jump_velocity
		state = MovementState.Value.AIRBORNE
		return
	if jump_count == 1:
		jump_count = 2
		velocity.y = profile.double_jump_velocity

func _try_dash(is_grounded: bool, horizontal_input: float) -> void:
	if not is_grounded and air_dash_used:
		return
	_dash_elapsed = 0.0
	_dash_is_airborne = not is_grounded
	if _dash_is_airborne:
		air_dash_used = true
	_dash_direction = signf(horizontal_input) if not is_zero_approx(horizontal_input) else _facing_direction
	velocity.x = _dash_direction * (profile.air_dash_speed if _dash_is_airborne else profile.dash_speed)
	velocity.y = 0.0
	state = MovementState.Value.DASHING

func _simulate_dash(is_grounded: bool, delta: float) -> void:
	_dash_elapsed += delta
	velocity.x = _dash_direction * (profile.air_dash_speed if _dash_is_airborne else profile.dash_speed)
	velocity.y = 0.0
	if _dash_elapsed >= profile.dash_duration:
		state = MovementState.Value.GROUNDED if is_grounded else MovementState.Value.AIRBORNE

func dash_elapsed() -> float:
	return _dash_elapsed


func facing_direction() -> float:
	return _facing_direction


func reset_transient_state() -> void:
	velocity = Vector2.ZERO
	state = MovementState.Value.GROUNDED
	jump_count = 0
	air_dash_used = false
	_dash_elapsed = 0.0
	_dash_is_airborne = false
