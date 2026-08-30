class_name JabbaTheCat
extends StandardEnemy

## Level 1's first miniboss. Reuses every shared foundation unmodified
## (EnemyHealthComponent, CombatComponent/HitboxComponent/HurtboxComponent,
## EnemyBrain.select_target, StandardEnemy.compute_hit_reaction,
## CombatResultBridge) and adds only what is genuinely Jabba-specific: an
## authored Swat/Slam/Charge/Reposition vocabulary chosen by JabbaAttackBrain,
## large-body movement, a non-launchable/committed-attack reaction policy,
## and miniboss encounter-activation/defeat state. It is intentionally NOT a
## "TankCat HP*5 Scale*2" and does not add branches to EnemyBrain or
## StandardEnemy.
const GRAVITY: float = 980.0
const REPLICATION_INTERVAL: float = 0.10
const VISUAL_SCALE: float = 3.0
const SPRITE_CELL_SIZE: int = 128

@export var profile: JabbaProfile

var brain: EnemyBrain = EnemyBrain.new()
var state: EnemyState.Value = EnemyState.Value.IDLE
var facing_direction: float = -1.0
var launch_count: int = 0

## True once the pre-fight narrative sequence's final GameplayTriggerBeat has
## fired (set by the room via activate_encounter()). While false, Jabba only
## applies gravity/movement damping — no AI, no attack selection, no
## hitboxes — so he cannot damage players during the Mama Kuo reveal
## (Section 23). Replicated on the existing periodic state RPC so both peers
## can gate miniboss HUD/arena presentation from this single flag without a
## second dedicated "encounter state" RPC.
var encounter_active: bool = false

var last_attack: JabbaAttackType.Value = JabbaAttackType.Value.NONE
var replicated_attack_id: StringName = StringName()

var _spawn_position: Vector2
var _hit_reaction_remaining: float = 0.0
var _reposition_remaining: float = 0.0
var _attack_cooldown_remaining: float = 0.0
var _charge_locked_direction: float = 1.0
var _replication_age: float = 0.0
var _combat_profile: CharacterCombatProfile

@onready var health: EnemyHealthComponent = $EnemyHealthComponent
@onready var combat: CombatComponent = $CombatComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var body_visual: Polygon2D = $BodyVisual
@onready var label: Label = $DebugLabel
@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


func _ready() -> void:
	add_to_group(&"jabba_the_cat_instances")
	add_to_group(StandardEnemy.GROUP_NAME)
	_spawn_position = global_position
	set_multiplayer_authority(NetworkConstants.HOST_PEER_ID)
	health.configure(profile)
	hurtbox.configure(self, &"enemies")
	_combat_profile = CharacterCombatProfile.new()
	_combat_profile.character_id = &"jabba_the_cat"
	_combat_profile.grounded_combo = []
	combat.configure(_combat_profile, &"enemies")
	health.died.connect(_on_died)
	_setup_sprite()
	_update_presentation()
	print("[JABBA] Spawned: host=%s name=%s" % [multiplayer.is_server(), name])


## Called by the arena room once the pre-fight narrative sequence completes.
## Jabba's own code has no knowledge of dialogue/sequencing — it only reacts
## to this single boolean, keeping NarrativeSequenceRunner untouched.
func activate_encounter() -> void:
	if not multiplayer.is_server():
		return
	encounter_active = true


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		launch_count = 0
	if health.is_dead:
		_advance_dead(delta)
		return
	if not encounter_active:
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		move_and_slide()
		_replicate_periodically(delta)
		return
	if _hit_reaction_remaining > 0.0:
		_hit_reaction_remaining = maxf(0.0, _hit_reaction_remaining - delta)
		state = EnemyState.Value.HIT_REACTION
		brain.state = state
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		move_and_slide()
		_replicate_periodically(delta)
		return
	if _reposition_remaining > 0.0:
		_advance_reposition(delta)
		move_and_slide()
		_replicate_periodically(delta)
		return
	if combat.phase() != AttackPhase.Value.READY:
		_advance_active_attack(delta)
		move_and_slide()
		_replicate_periodically(delta)
		return
	_attack_cooldown_remaining = maxf(0.0, _attack_cooldown_remaining - delta)
	_advance_decision(delta)
	move_and_slide()
	_replicate_periodically(delta)


func _advance_decision(delta: float) -> void:
	var target: PrototypePlayer = brain.select_target(_active_players(), global_position, profile.detection_range, profile.target_switch_hysteresis)
	if target == null:
		state = EnemyState.Value.IDLE
		brain.state = state
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
		return
	var distance: float = global_position.distance_to(target.global_position)
	facing_direction = signf(target.global_position.x - global_position.x)
	if is_zero_approx(facing_direction):
		facing_direction = 1.0
	var decision: JabbaAttackType.Value = JabbaAttackBrain.select_attack(distance, profile, last_attack, _attack_cooldown_remaining)
	if decision == JabbaAttackType.Value.REPOSITION:
		state = EnemyState.Value.ATTACK
		_reposition_remaining = profile.reposition_duration
		velocity.x = 0.0
		brain.state = state
		return
	var attack: AttackData = _attack_data_for(decision)
	if attack != null and combat.request_specific(attack, true):
		state = EnemyState.Value.ATTACK
		last_attack = decision
		_attack_cooldown_remaining = profile.attack_cooldown
		if decision == JabbaAttackType.Value.CHARGE:
			_charge_locked_direction = facing_direction
		velocity.x = 0.0
	else:
		state = EnemyState.Value.CHASE
		if _has_floor_ahead(facing_direction):
			velocity.x = move_toward(velocity.x, facing_direction * profile.movement_speed, profile.acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	brain.state = state


func _advance_reposition(delta: float) -> void:
	_reposition_remaining = maxf(0.0, _reposition_remaining - delta)
	state = EnemyState.Value.ATTACK
	brain.state = state
	velocity.x = -facing_direction * profile.reposition_speed
	if _reposition_remaining <= 0.0:
		last_attack = JabbaAttackType.Value.NONE


func _advance_active_attack(delta: float) -> void:
	state = EnemyState.Value.ATTACK
	brain.state = state
	if combat.current_attack() == profile.charge_attack and combat.phase() == AttackPhase.Value.ACTIVE:
		velocity.x = _charge_locked_direction * profile.charge_speed
		if is_on_wall():
			velocity.x = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	if combat.advance_authoritative(delta, is_on_floor(), facing_direction):
		_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, combat.phase(), _current_attack_id(), health.current_health, health.is_dead, launch_count, encounter_active)


func receive_authoritative_hit(attack: AttackData, attacker_facing: float) -> bool:
	if not multiplayer.is_server() or health.is_dead:
		return false
	if not health.receive_authoritative_damage(attack.damage):
		return false
	if health.is_dead:
		_on_died()
		_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, AttackPhase.Value.READY, StringName(), health.current_health, true, launch_count, encounter_active)
		return true
	# Interruption policy (Jabba-specific prototype behaviour, not universal
	# boss canon): an ordinary hit always damages Jabba, but only interrupts
	# him into a hit-reaction/knockback when he is not mid-attack. A hit that
	# lands during a committed Swat/Slam/Charge does damage without cancelling
	# the attack's STARTUP/ACTIVE/RECOVERY progression — this is the smallest
	# rule that avoids both "every light hit cancels the boss" and a full
	# poise/posture system. Defeat (handled above) always cancels regardless.
	if combat.phase() == AttackPhase.Value.READY:
		var reaction: Dictionary = StandardEnemy.compute_hit_reaction(attack, attacker_facing, profile, launch_count)
		velocity = reaction.velocity
		launch_count = reaction.launch_count
		_hit_reaction_remaining = profile.hit_reaction_duration
		state = EnemyState.Value.HIT_REACTION
	_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, combat.phase(), _current_attack_id(), health.current_health, false, launch_count, encounter_active)
	return true


## Both-down encounter reset (Section 31). Deliberately does not replay the
## pre-fight narrative: NarrativeSequenceRunner already refuses to restart a
## one_shot sequence once completed, so the fight simply resets directly and
## resumes ACTIVE — the room does not call start_sequence() again here.
func reset_authoritatively() -> void:
	if not multiplayer.is_server():
		return
	health.restore_full()
	brain.clear_target()
	state = EnemyState.Value.IDLE
	velocity = Vector2.ZERO
	launch_count = 0
	_hit_reaction_remaining = 0.0
	_reposition_remaining = 0.0
	_attack_cooldown_remaining = 0.0
	last_attack = JabbaAttackType.Value.NONE
	global_position = _spawn_position
	combat.cancel_authoritative()
	encounter_active = true
	_replicate_state.rpc(global_position, velocity, state, 0, facing_direction, AttackPhase.Value.READY, StringName(), health.current_health, false, 0, encounter_active)


## No auto-respawn (Section 29, unlike BasicMeleeEnemy's 2-second timer):
## defeat is an encounter victory, not a debug-loop reset. Jabba only leaves
## the DEAD state via an explicit reset_authoritatively() call from the room.
func _on_died() -> void:
	state = EnemyState.Value.DEAD
	brain.clear_target()
	combat.cancel_authoritative()
	velocity = Vector2.ZERO
	print("[JABBA] Defeated")


func _advance_dead(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, profile.acceleration * delta)
	move_and_slide()
	_replicate_periodically(delta)


func _attack_data_for(attack_type: JabbaAttackType.Value) -> AttackData:
	match attack_type:
		JabbaAttackType.Value.SWAT:
			return profile.swat_attack
		JabbaAttackType.Value.SLAM:
			return profile.slam_attack
		JabbaAttackType.Value.CHARGE:
			return profile.charge_attack
		JabbaAttackType.Value.FOURTH:
			return profile.fourth_attack
	return null


func _current_attack_id() -> StringName:
	var attack: AttackData = combat.current_attack()
	return attack.attack_id if attack != null else StringName()


func _active_players() -> Array[PrototypePlayer]:
	var result: Array[PrototypePlayer] = []
	for node: Node in get_tree().get_nodes_in_group(&"session_players"):
		if node is PrototypePlayer:
			result.append(node as PrototypePlayer)
	return result


func _has_floor_ahead(direction: float) -> bool:
	if not is_on_floor():
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(direction * 40.0, 30.0), global_position + Vector2(direction * 40.0, 110.0))
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _replicate_periodically(delta: float) -> void:
	_replication_age += delta
	if _replication_age < REPLICATION_INTERVAL:
		return
	_replication_age = 0.0
	_replicate_state.rpc(global_position, velocity, state, brain.target_peer_id, facing_direction, combat.phase(), _current_attack_id(), health.current_health, health.is_dead, launch_count, encounter_active)


@rpc("any_peer", "call_local", "unreliable")
func _replicate_state(new_position: Vector2, new_velocity: Vector2, new_state: EnemyState.Value, target_peer: int, new_facing: float, attack_phase: AttackPhase.Value, attack_id: StringName, current_health: int, dead: bool, new_launch_count: int, new_encounter_active: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	global_position = new_position
	velocity = new_velocity
	state = new_state
	brain.target_peer_id = target_peer
	facing_direction = new_facing
	launch_count = new_launch_count
	encounter_active = new_encounter_active
	health.apply_replicated_state(current_health, dead)
	replicated_attack_id = attack_id
	combat.set_replicated_state(attack_id, attack_phase)
	_update_presentation()
	print("[JABBA] State replicated: hp=%d state=%s target=%d encounter_active=%s" % [health.current_health, EnemyState.Value.keys()[state], brain.target_peer_id, encounter_active])


## Builds Jabba's real sprite presentation (Section 20/Sprite Integration
## Closure) from the supplied master spritesheet if the profile declares one.
## If sprite_sheet_path is empty or the texture fails to load, _sprite is
## left with no frames and _update_presentation's fallback keeps BodyVisual
## (the original placeholder polygon) visible instead — the same graceful
## degrade BasicMeleeEnemy already uses. Gameplay never reads this node.
func _setup_sprite() -> void:
	if _sprite == null or profile == null or profile.sprite_sheet_path.is_empty():
		return
	var texture: Texture2D = load(profile.sprite_sheet_path) as Texture2D
	if texture == null:
		return
	var sf := SpriteFrames.new()
	_add_sprite_anim(sf, texture, &"idle", profile.sprite_idle_row, profile.sprite_idle_frames, 8.0, true)
	_add_sprite_anim(sf, texture, &"walk", profile.sprite_walk_row, profile.sprite_walk_frames, 8.0, true)
	_add_sprite_anim(sf, texture, &"slam", profile.sprite_slam_row, profile.sprite_slam_frames, 10.0, false)
	_add_sprite_anim(sf, texture, &"charge", profile.sprite_charge_row, profile.sprite_charge_frames, 12.0, true)
	_add_sprite_anim(sf, texture, &"hurt", profile.sprite_hurt_row, profile.sprite_hurt_frames, 10.0, false)
	_add_sprite_anim(sf, texture, &"dead", profile.sprite_dead_row, profile.sprite_dead_frames, 8.0, false)
	if sf.get_animation_names().is_empty():
		return
	_sprite.sprite_frames = sf
	_sprite.play(&"idle")
	body_visual.visible = false


func _add_sprite_anim(sf: SpriteFrames, texture: Texture2D, anim_name: StringName, row: int, frame_count: int, fps: float, loop: bool) -> void:
	if row < 0 or frame_count <= 0:
		return
	if not sf.has_animation(anim_name):
		sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for col: int in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(col * SPRITE_CELL_SIZE, row * SPRITE_CELL_SIZE, SPRITE_CELL_SIZE, SPRITE_CELL_SIZE)
		sf.add_frame(anim_name, atlas)


## Semantic state -> animation name. Reads only already-replicated fields
## (state/phase/attack id) and never Jabba's own frame/animation state, so
## presentation can never feed back into gameplay (Section 3/9 of the sprite
## closure brief). The supplied sprite set has no dedicated Heavy Swat
## animation, so Swat (and the non-damaging Reposition/Turn, which never
## touches CombatComponent and so never sets an attack id) both fall back to
## "walk" rather than inventing unknown frames — documented in the handoff.
func _animation_for_presentation(phase: AttackPhase.Value, attack_id: StringName) -> StringName:
	if state == EnemyState.Value.DEAD:
		return &"dead"
	if state == EnemyState.Value.HIT_REACTION:
		return &"hurt"
	if phase != AttackPhase.Value.READY:
		match attack_id:
			&"jabba_body_slam":
				return &"slam"
			&"jabba_body_roll_charge":
				return &"charge"
		return &"walk"
	if state == EnemyState.Value.ATTACK or state == EnemyState.Value.CHASE:
		return &"walk"
	return &"idle"


func _update_presentation() -> void:
	if not is_node_ready():
		return
	var phase: AttackPhase.Value = combat.phase() if multiplayer.is_server() else combat.replicated_phase
	var attack_id: StringName = _current_attack_id() if multiplayer.is_server() else replicated_attack_id
	body_visual.color = Color(0.85, 0.55, 0.15, 0.95)
	if state == EnemyState.Value.HIT_REACTION:
		body_visual.color = Color(0.95, 0.75, 0.30, 0.95)
	if phase != AttackPhase.Value.READY:
		body_visual.color = Color(0.95, 0.35, 0.15, 0.95) if phase == AttackPhase.Value.STARTUP else Color(0.75, 0.20, 0.15, 0.95)
	if state == EnemyState.Value.DEAD:
		body_visual.color = Color(0.16, 0.16, 0.18, 0.45)
	body_visual.scale = Vector2(VISUAL_SCALE * facing_direction, VISUAL_SCALE)
	if _sprite != null and _sprite.sprite_frames != null:
		_sprite.flip_h = facing_direction < 0.0
		var desired_anim: StringName = _animation_for_presentation(phase, attack_id)
		if _sprite.sprite_frames.has_animation(desired_anim) and _sprite.animation != desired_anim:
			_sprite.play(desired_anim)
	label.text = "JABBA %s | HP %d/%d | phase %s | attack %s | encounter=%s | host=%s" % [EnemyState.Value.keys()[state], health.current_health, health.max_health(), AttackPhase.Value.keys()[phase], replicated_attack_id, encounter_active, multiplayer.is_server()]
