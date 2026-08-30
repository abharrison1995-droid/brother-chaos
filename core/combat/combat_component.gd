class_name CombatComponent
extends Node2D

signal authoritative_hit_detected(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float)

@onready var hitbox: HitboxComponent = $Hitbox

var controller: CombatController
var attacker_team: StringName = &"players"
var _last_phase: AttackPhase.Value = AttackPhase.Value.READY
var replicated_attack_id: StringName = StringName()
var replicated_phase: AttackPhase.Value = AttackPhase.Value.READY


func configure(combat_profile: CharacterCombatProfile, new_attacker_team: StringName = &"players") -> void:
	controller = CombatController.new(combat_profile)
	attacker_team = new_attacker_team
	if is_node_ready():
		hitbox.configure(get_parent(), attacker_team)


func _ready() -> void:
	hitbox.configure(get_parent(), attacker_team)
	hitbox.hit_confirmed.connect(_on_hit_confirmed)
	hitbox.deactivate()


func request(intent: AttackIntent.Value, is_grounded: bool) -> bool:
	if controller == null:
		return false
	var accepted: bool = controller.request(intent, is_grounded)
	if accepted and _last_phase == AttackPhase.Value.READY:
		_last_phase = controller.phase
	return accepted


## Mirrors request() for an authored, non-combo attack (see
## CombatController.start_specific). Used by Jabba the Cat's attack selector.
func request_specific(attack: AttackData, is_grounded: bool) -> bool:
	if controller == null:
		return false
	var accepted: bool = controller.start_specific(attack, is_grounded)
	if accepted and _last_phase == AttackPhase.Value.READY:
		_last_phase = controller.phase
	return accepted


func advance_authoritative(delta: float, is_grounded: bool, facing_direction: float) -> bool:
	if controller == null:
		return false
	var changed: bool = controller.advance(delta, is_grounded)
	var phase: AttackPhase.Value = controller.phase
	if phase == AttackPhase.Value.ACTIVE and controller.current_attack != null:
		hitbox.activate(controller.current_attack, facing_direction, controller.activation_id)
		hitbox.scan()
	else:
		hitbox.deactivate()
	if changed or phase != _last_phase:
		_last_phase = phase
		return true
	return false


func resolve_slam_landing(is_grounded: bool) -> bool:
	if controller == null or not controller.terminate_slam_on_landing(is_grounded):
		return false
	hitbox.deactivate()
	_last_phase = AttackPhase.Value.READY
	return true


func current_gravity_multiplier() -> float:
	return controller.current_gravity_multiplier() if controller != null else 1.0


func cancel_authoritative() -> void:
	if controller == null:
		return
	controller.cancel()
	hitbox.deactivate()
	_last_phase = AttackPhase.Value.READY


func current_attack() -> AttackData:
	return controller.current_attack if controller != null else null


func phase() -> AttackPhase.Value:
	return controller.phase if controller != null else AttackPhase.Value.READY


func activation_id() -> int:
	return controller.activation_id if controller != null else 0


func set_replicated_state(attack_id: StringName, new_phase: AttackPhase.Value) -> void:
	replicated_attack_id = attack_id
	replicated_phase = new_phase


func _on_hit_confirmed(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	authoritative_hit_detected.emit(hurtbox, attack, facing_direction)
