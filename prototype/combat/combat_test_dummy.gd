class_name CombatTestDummy
extends CharacterBody2D

const GRAVITY: float = 980.0

@export var max_health: float = 160.0
@export var launchable: bool = true
@export var maximum_launches_before_resistance: int = 3

var health: float
var launch_count: int = 0
var _spawn_position: Vector2
var _pending_reset: bool = false
var _network_sync_age: float = 0.0

@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var label: Label = $DebugLabel


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	hurtbox.configure(self, &"targets")
	_update_label()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	velocity.y += GRAVITY * delta
	move_and_slide()
	if is_on_floor():
		launch_count = 0
	_network_sync_age += delta
	if _network_sync_age >= 0.10 and not velocity.is_zero_approx():
		_network_sync_age = 0.0
		_sync_state.rpc(global_position, velocity, health, launch_count)


func receive_authoritative_hit(attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server() or _pending_reset:
		return
	health = maxf(0.0, health - attack.damage)
	velocity.x = attack.knockback.x * facing_direction
	velocity.y = attack.knockback.y
	if attack.launch_force > 0.0 and launchable and launch_count < maximum_launches_before_resistance:
		velocity.y = -attack.launch_force
		launch_count += 1
	elif not is_on_floor() and launch_count >= maximum_launches_before_resistance:
		# Minimal anti-juggle guard: later launches do not reset upward velocity.
		velocity.y = maxf(velocity.y, 150.0)
	_sync_state.rpc(global_position, velocity, health, launch_count)
	if health <= 0.0:
		_pending_reset = true
		get_tree().create_timer(1.0).timeout.connect(_reset_authoritatively)


func _reset_authoritatively() -> void:
	if not multiplayer.is_server():
		return
	global_position = _spawn_position
	velocity = Vector2.ZERO
	health = max_health
	launch_count = 0
	_pending_reset = false
	_sync_state.rpc(global_position, velocity, health, launch_count)


@rpc("authority", "call_local", "reliable")
func _sync_state(new_position: Vector2, new_velocity: Vector2, new_health: float, new_launch_count: int) -> void:
	var health_changed: bool = not is_equal_approx(health, new_health)
	var launch_changed: bool = launch_count != new_launch_count
	global_position = new_position
	velocity = new_velocity
	health = new_health
	launch_count = new_launch_count
	_update_label()
	if health_changed or launch_changed:
		print("[COMBAT] Dummy replicated: hp=%.0f launch=%d" % [health, launch_count])


func _update_label() -> void:
	if is_node_ready():
		label.text = "DUMMY  HP %.0f | launch %d" % [health, launch_count]
