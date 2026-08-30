class_name AttackData
extends Resource

## One prototype attack's tunable gameplay contract. It intentionally has no
## stamina, elemental, equipment, critical-hit, or status-effect fields.
@export var attack_id: StringName
@export var damage: float = 1.0

@export_category("Lifecycle")
@export_range(0.0, 2.0, 0.01) var startup_time: float = 0.10
@export_range(0.01, 2.0, 0.01) var active_time: float = 0.08
@export_range(0.0, 2.0, 0.01) var recovery_time: float = 0.20
@export_range(0.0, 1.0, 0.01) var combo_queue_window: float = 0.45

@export_category("Hit")
@export var hitbox_size: Vector2 = Vector2(46.0, 32.0)
@export var hitbox_offset: Vector2 = Vector2(34.0, 0.0)
@export var knockback: Vector2 = Vector2(180.0, -40.0)
@export var launch_force: float = 0.0
@export_range(0.0, 0.3, 0.01) var hitstop_duration: float = 0.0

@export_category("Motion")
@export var movement_impulse: Vector2 = Vector2.ZERO
@export var gravity_scale_during_attack: float = 1.0
@export var slam_descent_speed: float = 0.0

@export_category("Availability")
@export var allowed_in_air: bool = false
@export var allowed_on_ground: bool = true
