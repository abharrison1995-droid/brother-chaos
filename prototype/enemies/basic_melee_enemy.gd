class_name BasicMeleeEnemy
extends StandardEnemy

const GRAVITY: float = 980.0
const REPLICATION_INTERVAL: float = 0.10
const VISUAL_SCALE: float = 1.4

@export var profile: EnemyProfile

var brain: EnemyBrain = EnemyBrain.new()
var state: EnemyState.Value = EnemyState.Value.IDLE
var facing_direction: float = -1.0
var launch_count: int = 0
var _spawn_position: Vector2
var _hit_reaction_remaining: float = 0.0
var _replication_age: float = 0.0
var _respawn_remaining: float = 0.0
var _combat_profile: CharacterCombatProfile

@onready var health: EnemyHealthComponent = $EnemyHealthComponent
@onready var combat: CombatComponent = $CombatComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var body_visual: Polygon2D = $BodyVisual
@onready var label: Label = $DebugLabel
@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


func _ready() -> void:
	add_to_group(&"basic_melee_enemy_instances")
	add_to_group(StandardEnemy.GROUP_NAME)
	_spawn_position = global_position
	set_multiplayer_authority(NetworkConstants.HOST_PEER_ID)
	health.configure(profile)
	hurtbox.configure(self, &"enemies")
	_combat_profile = CharacterCombatProfile.new()
	_combat_profile.character_id = &"basic_melee_enemy"
	_combat_profile.grounded_combo = [profile.melee_attack]
	combat.configure(_combat_profile, &"enemies")
	health.died.connect(_on_died)
	_setup_sprite()
	_update_presentation()
	print("[ENEMY] Spawned: host=%s name=%s" % [multiplayer.is_server(), name])


func _setup_sprite() -> void:
	if _sprite == null or profile == null or profile.sprite_sheet_path.is_empty():
		return
	_sprite.sprite_frames = EnemySpriteSetup.build(profile)
	_sprite.play("idle")
	ApprovedSpriteLibrary.align_feet(_sprite, 26.0, -30.0)
	body_visual.visible = false


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if health.is_dead:
		_advance_dead(delta)
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		launch_count = 0
	if _hit_reaction_remaining > 0.0:
		_hit_reaction_remaining = maxf(0.0, _hit_reaction_remaining - delta)
		state = EnemyState.Value.HIT_REACTION
		brain.state = state
		move_and_slide()
		_replicate_periodically(delta)
		return
	var target := brain.select_target(_active_players(), global_position, profile.detection_range, profile.target_switch_hysteresis)
	if combat.phase() != AttackPhase.Value.READY:
		state = EnemyState.Value.ATTACK
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		if combat.advance_authoritative(delta, is_on_floor(), facing_direction):
			_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, combat.phase(), health.current_health, health.is_dead, launch_count)
		move_and_slide()
		_replicate_periodically(delta)
		return
	var distance: float = global_position.distance_to(target.global_position) if target != null else INF
	state = brain.choose_ordinary_state(target, distance, profile.attack_range)
	brain.state = state
	if state == EnemyState.Value.CHASE and target != null:
		facing_direction = signf(target.global_position.x - global_position.x)
		if is_zero_approx(facing_direction):
			facing_direction = 1.0
		if _has_floor_ahead(facing_direction):
			velocity.x = move_toward(velocity.x, facing_direction * profile.movement_speed, profile.acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	elif state == EnemyState.Value.ATTACK and target != null:
		facing_direction = signf(target.global_position.x - global_position.x)
		if is_zero_approx(facing_direction):
			facing_direction = 1.0
		velocity.x = 0.0
		combat.request(AttackIntent.Value.NORMAL, true)
	else:
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	move_and_slide()
	_replicate_periodically(delta)


func receive_authoritative_hit(attack: AttackData, attacker_facing: float) -> bool:
	if not multiplayer.is_server() or health.is_dead or not health.receive_authoritative_damage(attack.damage):
		return false
	combat.cancel_authoritative()
	velocity.x = attack.knockback.x * attacker_facing * profile.knockback_resistance
	velocity.y = attack.knockback.y * profile.knockback_resistance
	if attack.launch_force > 0.0 and launch_count < profile.maximum_launches_before_resistance:
		velocity.y = -attack.launch_force
		launch_count += 1
	elif attack.launch_force > 0.0:
		velocity.y = maxf(velocity.y, 150.0)
	_hit_reaction_remaining = profile.hit_reaction_duration
	state = EnemyState.Value.HIT_REACTION if not health.is_dead else EnemyState.Value.DEAD
	_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, AttackPhase.Value.READY, health.current_health, health.is_dead, launch_count)
	return true


func reset_authoritatively() -> void:
	if not multiplayer.is_server():
		return
	health.restore_full()
	brain.clear_target()
	state = EnemyState.Value.IDLE
	velocity = Vector2.ZERO
	launch_count = 0
	_hit_reaction_remaining = 0.0
	_respawn_remaining = 0.0
	global_position = _spawn_position
	combat.cancel_authoritative()
	_replicate_state.rpc(global_position, velocity, state, 0, facing_direction, AttackPhase.Value.READY, health.current_health, false, 0)


func _on_died() -> void:
	state = EnemyState.Value.DEAD
	brain.clear_target()
	combat.cancel_authoritative()
	velocity = Vector2.ZERO
	_respawn_remaining = profile.respawn_delay
	print("[ENEMY] Died")


func _advance_dead(delta: float) -> void:
	_respawn_remaining = maxf(0.0, _respawn_remaining - delta)
	if _respawn_remaining <= 0.0:
		reset_authoritatively()
	else:
		_replicate_periodically(delta)


func _active_players() -> Array[PrototypePlayer]:
	var result: Array[PrototypePlayer] = []
	for node: Node in get_tree().get_nodes_in_group(&"session_players"):
		if node is PrototypePlayer:
			result.append(node as PrototypePlayer)
	return result


func _has_floor_ahead(direction: float) -> bool:
	if not is_on_floor():
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(direction * 24.0, 18.0), global_position + Vector2(direction * 24.0, 78.0))
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _replicate_periodically(delta: float) -> void:
	_replication_age += delta
	if _replication_age < REPLICATION_INTERVAL:
		return
	_replication_age = 0.0
	_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, combat.phase(), health.current_health, health.is_dead, launch_count)


@rpc("any_peer", "call_local", "unreliable")
func _replicate_state(new_position: Vector2, new_velocity: Vector2, new_state: EnemyState.Value, target_peer: int, new_facing: float, attack_phase: AttackPhase.Value, current_health: int, dead: bool, new_launch_count: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	global_position = new_position
	velocity = new_velocity
	state = new_state
	brain.target_peer_id = target_peer
	facing_direction = new_facing
	launch_count = new_launch_count
	health.apply_replicated_state(current_health, dead)
	combat.set_replicated_state(profile.melee_attack.attack_id if attack_phase != AttackPhase.Value.READY else StringName(), attack_phase)
	_update_presentation()
	print("[ENEMY] State replicated: name=%s hp=%d state=%s target=%d" % [name, health.current_health, EnemyState.Value.keys()[state], brain.target_peer_id])


func _update_presentation() -> void:
	if not is_node_ready():
		return
	var phase: AttackPhase.Value = combat.phase() if multiplayer.is_server() else combat.replicated_phase
	body_visual.color = Color(0.95, 0.25, 0.20, 0.90) if phase == AttackPhase.Value.STARTUP else Color(0.55, 0.18, 0.20, 0.95)
	if state == EnemyState.Value.DEAD:
		body_visual.color = Color(0.16, 0.16, 0.18, 0.45)
	body_visual.scale = Vector2(VISUAL_SCALE * facing_direction, VISUAL_SCALE)
	label.text = "ENEMY %s | HP %d | target %d | %s | host=%s | launch %d" % [EnemyState.Value.keys()[state], health.current_health, brain.target_peer_id, AttackPhase.Value.keys()[phase], multiplayer.is_server(), launch_count]
	_update_sprite_presentation(phase)


func _update_sprite_presentation(phase: AttackPhase.Value) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	_sprite.flip_h = facing_direction < 0.0
	var desired_anim: String = "idle"
	if state == EnemyState.Value.DEAD:
		desired_anim = "dead"
	elif state == EnemyState.Value.HIT_REACTION:
		desired_anim = "hurt"
	elif phase != AttackPhase.Value.READY:
		desired_anim = "attack"
	elif state == EnemyState.Value.CHASE:
		desired_anim = "walk"
	if _sprite.sprite_frames.has_animation(desired_anim) and _sprite.animation != desired_anim:
		_sprite.play(desired_anim)
	_sprite.modulate = Color(1.0, 0.55, 0.5) if phase == AttackPhase.Value.STARTUP else Color.WHITE
