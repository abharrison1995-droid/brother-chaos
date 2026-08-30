class_name CharacterMovementProfile
extends Resource

## All ordinary movement tuning is data. The shared controller contains no
## character-name branches for these values.
@export_category("Ground")
@export var walk_speed: float = 220.0
@export var sprint_speed: float = 320.0
@export var ground_acceleration: float = 1600.0
@export var ground_deceleration: float = 1900.0

@export_category("Air")
@export var air_acceleration: float = 950.0
@export var gravity_scale: float = 1.0
@export var jump_velocity: float = -440.0
@export var double_jump_velocity: float = -405.0

@export_category("Dash")
@export var dash_speed: float = 520.0
@export var air_dash_speed: float = 470.0
@export var dash_duration: float = 0.16
