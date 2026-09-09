class_name RangedStreetCat
extends StandardEnemy

## Phase 11 spacing/ranged-pressure archetype. Reuses the same shared
## EnemyBrain target-selection philosophy, EnemyHealthComponent, HurtboxComponent,
## and CombatController lifecycle timing as the melee archetypes; it has no
## body-mounted melee Hitbox because its only damage source is EnemyProjectile.
const GRAVITY: float = 980.0
const REPLICATION_INTERVAL: float = 0.10
const VISUAL_SCALE: float = 1.4

@export var profile: RangedEnemyProfile

var brain: EnemyBrain = EnemyBrain.new()
var state: EnemyState.Value = EnemyState.Value.IDLE
var facing_direction: float = -1.0
var launch_count: int = 0
var _spawn_position: Vector2
var _hit_reaction_remaining: float = 0.0
var _replication_age: float = 0.0
var _respawn_remaining: float = 0.0
var _controller: CombatController
var _projectile_container: Node2D
var _projectile_spawn_count: int = 0
var _replicated_phase: AttackPhase.Value = AttackPhase.Value.READY

@onready var health: EnemyHealthComponent = $EnemyHealthComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var body_visual: Polygon2D = $BodyVisual
@onready var label: Label = $DebugLabel
@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


func _ready() -> void:
	add_to_group(&"ranged_street_cat_instances")
	add_to_group(StandardEnemy.GROUP_NAME)
	_spawn_position = global_position
	set_multiplayer_authority(NetworkConstants.HOST_PEER_ID)
	health.configure(profile)
	hurtbox.configure(self, &"enemies")
	var combat_profile := CharacterCombatProfile.new()
	combat_profile.character_id = &"ranged_street_cat"
	combat_profile.grounded_combo = [profile.ranged_attack]
	_controller = CombatController.new(combat_profile)
	health.died.connect(_on_died)
	_setup_sprite()
	_update_presentation()
	print("[ENEMY] Spawned: host=%s name=%s" % [multiplayer.is_server(), name])


## Wired by the owning room once, immediately after both nodes are ready, so
## this archetype never assumes a specific room layout on its own.
func set_projectile_container(container: Node2D) -> void:
	_projectile_container = container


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
	if _controller.phase != AttackPhase.Value.READY:
		state = EnemyState.Value.ATTACK
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		var previous_phase: AttackPhase.Value = _controller.phase
		if _controller.advance(delta, is_on_floor()):
			if previous_phase == AttackPhase.Value.STARTUP and _controller.phase == AttackPhase.Value.ACTIVE:
				_fire_projectile()
			_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, _controller.phase, health.current_health, health.is_dead, launch_count)
		move_and_slide()
		_replicate_periodically(delta)
		return
	if target == null:
		state = EnemyState.Value.IDLE
		brain.state = state
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		move_and_slide()
		_replicate_periodically(delta)
		return
	var distance: float = global_position.distance_to(target.global_position)
	facing_direction = signf(target.global_position.x - global_position.x)
	if is_zero_approx(facing_direction):
		facing_direction = 1.0
	if distance > profile.preferred_range_max:
		state = EnemyState.Value.CHASE
		brain.state = state
		if _has_floor_ahead(facing_direction):
			velocity.x = move_toward(velocity.x, facing_direction * profile.movement_speed, profile.acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	elif distance < profile.preferred_range_min:
		var retreat_direction: float = -facing_direction
		if _has_floor_ahead(retreat_direction):
			state = EnemyState.Value.CHASE
			brain.state = state
			velocity.x = move_toward(velocity.x, retreat_direction * profile.movement_speed, profile.acceleration * delta)
		else:
			# Backed against a wall/ledge: reassess and attack instead of
			# retreating further off a platform or into a wall.
			state = EnemyState.Value.ATTACK
			brain.state = state
			velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
			_controller.request(AttackIntent.Value.NORMAL, true)
	else:
		state = EnemyState.Value.ATTACK
		brain.state = state
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		_controller.request(AttackIntent.Value.NORMAL, true)
	move_and_slide()
	_replicate_periodically(delta)


func _fire_projectile() -> void:
	if profile.projectile_scene == null or profile.ranged_attack == null or _projectile_container == null:
		return
	_projectile_spawn_count += 1
	var spawn_name: String = "%s_Projectile_%d" % [name, _projectile_spawn_count]
	var spawn_velocity := Vector2(facing_direction * profile.projectile_speed, 0.0)
	var attack: AttackData = profile.ranged_attack
	_spawn_projectile.rpc(spawn_name, global_position, spawn_velocity, attack.damage, attack.knockback, attack.hitbox_size, profile.projectile_lifespan, _projectile_spawn_count)


@rpc("authority", "call_local", "reliable")
func _spawn_projectile(spawn_name: String, spawn_position: Vector2, spawn_velocity: Vector2, damage: float, knockback: Vector2, hitbox_size: Vector2, lifespan: float, activation_id: int) -> void:
	if _projectile_container == null or _projectile_container.has_node(spawn_name):
		return
	var projectile: EnemyProjectile = profile.projectile_scene.instantiate() as EnemyProjectile
	projectile.name = spawn_name
	_projectile_container.add_child(projectile)
	projectile.global_position = spawn_position
	projectile.configure(damage, knockback, hitbox_size, spawn_velocity, lifespan, activation_id)
	print("[ENEMY] Projectile spawned: name=%s host=%s" % [spawn_name, multiplayer.is_server()])


func receive_authoritative_hit(attack: AttackData, attacker_facing: float) -> bool:
	if not multiplayer.is_server() or health.is_dead or not health.receive_authoritative_damage(attack.damage):
		return false
	_controller.cancel()
	var reaction: Dictionary = StandardEnemy.compute_hit_reaction(attack, attacker_facing, profile, launch_count)
	velocity = reaction["velocity"]
	launch_count = reaction["launch_count"]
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
	_controller.cancel()
	_clear_projectiles()
	_replicate_state.rpc(global_position, velocity, state, 0, facing_direction, AttackPhase.Value.READY, health.current_health, false, 0)


func _clear_projectiles() -> void:
	if _projectile_container == null:
		return
	for child: Node in _projectile_container.get_children():
		if child is EnemyProjectile and (child as EnemyProjectile).name.begins_with(name + "_Projectile_"):
			(child as EnemyProjectile)._destroy.rpc()


func _on_died() -> void:
	state = EnemyState.Value.DEAD
	brain.clear_target()
	_controller.cancel()
	velocity = Vector2.ZERO
	_respawn_remaining = profile.respawn_delay
	print("[ENEMY] Died: name=%s" % name)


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
	_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, _controller.phase, health.current_health, health.is_dead, launch_count)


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
	_replicated_phase = attack_phase
	_update_presentation()
	print("[ENEMY] State replicated: name=%s hp=%d state=%s target=%d" % [name, health.current_health, EnemyState.Value.keys()[state], brain.target_peer_id])


func _update_presentation() -> void:
	if not is_node_ready():
		return
	var phase: AttackPhase.Value = _controller.phase if multiplayer.is_server() and _controller != null else _replicated_phase
	body_visual.color = Color(0.85, 0.55, 0.15, 0.90) if phase == AttackPhase.Value.STARTUP else Color(0.55, 0.42, 0.18, 0.95)
	if state == EnemyState.Value.DEAD:
		body_visual.color = Color(0.16, 0.16, 0.18, 0.45)
	body_visual.scale = Vector2(VISUAL_SCALE * facing_direction, VISUAL_SCALE)
	label.text = "RANGED %s | HP %d | target %d | %s | host=%s" % [EnemyState.Value.keys()[state], health.current_health, brain.target_peer_id, AttackPhase.Value.keys()[phase], multiplayer.is_server()]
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
	_sprite.modulate = Color(1.0, 0.75, 0.4) if phase == AttackPhase.Value.STARTUP else Color.WHITE
