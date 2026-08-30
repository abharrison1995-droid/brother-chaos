class_name PrototypePlayer
extends CharacterBody2D

const GRAVITY: float = 980.0
const REMOTE_INTERPOLATION_SPEED: float = 14.0
const NETWORK_SPAWN_SYNC_DELAY: float = 0.75
const COMBAT_DEBUG_SETTING: StringName = &"brother_chaos/combat_debug_enabled"
const SPRITE_CELL_SIZE: int = 128
const BUTTERS_NORMAL_ATTACK_FRAME_COUNT: int = 5
const BUTTERS_BELLY_BASH_FRAME_COUNT: int = 7
const VOID_UPPERCLAW_FRAME_COUNT: int = 6
const REVIVE_INPUT_TIMEOUT: float = 0.20

@export var movement_profile: CharacterMovementProfile
@export var combat_profile: CharacterCombatProfile
@export var survival_profile: CharacterSurvivalProfile
@export var revive_tuning: ReviveTuning

var peer_id: int = 0
var character_id: StringName = StringName()
var _controller: PlayerMovementController
var _remote_position: Vector2
var _remote_velocity: Vector2
var _remote_state: MovementState.Value = MovementState.Value.AIRBORNE
var _network_sync_age: float = 0.0
var _replicated_attack: AttackData
var _replicated_phase: AttackPhase.Value = AttackPhase.Value.READY
var _presented_attack_id: StringName = StringName()
var _external_knockback_remaining: float = 0.0
var _revive_input_held: bool = false
var _revive_input_age: float = 0.0
var _revive_rejection_logged: bool = false
var _last_replicated_revive_target: int = 0
var _last_replicated_revive_progress: float = 0.0
var _last_replicated_revive_channeling: bool = false
var _narrative_control_locked: bool = false

@onready var _body_visual: Polygon2D = $BodyVisual
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _debug_label: Label = $DebugLabel
@onready var _camera: Camera2D = $LocalCamera
var _combat: CombatComponent
@onready var health: HealthComponent = $HealthComponent
@onready var revive: ReviveComponent = $ReviveComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox

func configure(new_peer_id: int, new_character_id: StringName, profile: CharacterMovementProfile, new_combat_profile: CharacterCombatProfile, new_survival_profile: CharacterSurvivalProfile, new_revive_tuning: ReviveTuning) -> void:
	peer_id = new_peer_id
	character_id = new_character_id
	movement_profile = profile
	combat_profile = new_combat_profile
	survival_profile = new_survival_profile
	revive_tuning = new_revive_tuning
	_controller = PlayerMovementController.new(movement_profile)
	_combat = get_node("CombatComponent") as CombatComponent
	health = get_node("HealthComponent") as HealthComponent
	revive = get_node("ReviveComponent") as ReviveComponent
	hurtbox = get_node("Hurtbox") as HurtboxComponent
	_combat.configure(combat_profile)
	health.configure(survival_profile)
	revive.configure(revive_tuning)
	hurtbox.configure(self, &"players")
	set_multiplayer_authority(peer_id)
	add_to_group(&"session_players")
	_remote_position = global_position
	_setup_sprite()
	_update_presentation()

func _ready() -> void:
	if _combat == null:
		_combat = $CombatComponent
	if health == null:
		health = $HealthComponent
	if revive == null:
		revive = $ReviveComponent
	if hurtbox == null:
		hurtbox = $Hurtbox
	if _controller == null and movement_profile != null:
		_controller = PlayerMovementController.new(movement_profile)
	if _combat.controller == null and combat_profile != null:
		_combat.configure(combat_profile)
	if health.profile == null and survival_profile != null:
		health.configure(survival_profile)
	if revive.tuning == null and revive_tuning != null:
		revive.configure(revive_tuning)
	if hurtbox.combat_owner == null:
		hurtbox.configure(self, &"players")
	_setup_sprite()
	_update_presentation()

func _setup_sprite() -> void:
	if _sprite == null:
		_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite == null:
		return
	var char_key = "butters" if character_id == NetworkConstants.HOST_CHARACTER or character_id == &"butters" else "void"
	var path = "res://assets/sprites/%s_master_spritesheet_128x128.png" % char_key
	var tex = load(path) as Texture2D
	if tex == null:
		return
	var sf := SpriteFrames.new()
	_add_anim(sf, tex, "idle", 0, 8, 8.0, true)
	_add_anim(sf, tex, "run", 1, 8, 14.0, true)
	_add_anim(sf, tex, "attack", 2, BUTTERS_NORMAL_ATTACK_FRAME_COUNT, 14.0, false)
	if char_key == "void":
		_add_anim(sf, tex, "upperclaw", 3, VOID_UPPERCLAW_FRAME_COUNT, 12.0, false)
	else:
		_add_anim(sf, tex, "belly_bash", 3, BUTTERS_BELLY_BASH_FRAME_COUNT, 12.0, false)
	_add_anim_slice(sf, tex, "jump", 4, 0, 2, 8.0, false)
	_add_anim_slice(sf, tex, "fall", 4, 2, 2, 8.0, false)
	_add_anim(sf, tex, "dash", 5, 4, 14.0, false)
	_add_anim(sf, tex, "hurt", 6, 4, 10.0, false)
	_add_anim(sf, tex, "downed", 7, 4, 6.0, true)
	_add_anim(sf, tex, "lick_revive", 8, 6, 10.0, true)
	_add_anim(sf, tex, "victory", 9, 4, 8.0, true)
	_sprite.sprite_frames = sf
	_sprite.play("idle")

func _add_anim(sf: SpriteFrames, base_tex: Texture2D, anim_name: String, row: int, frame_count: int, fps: float, loop: bool) -> void:
	if not sf.has_animation(anim_name): sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for col in range(frame_count):
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = base_tex
		atlas_tex.region = Rect2(col * SPRITE_CELL_SIZE, row * SPRITE_CELL_SIZE, SPRITE_CELL_SIZE, SPRITE_CELL_SIZE)
		sf.add_frame(anim_name, atlas_tex)

func _add_anim_slice(sf: SpriteFrames, base_tex: Texture2D, anim_name: String, row: int, start_col: int, count: int, fps: float, loop: bool) -> void:
	if not sf.has_animation(anim_name): sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for col in range(start_col, start_col + count):
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = base_tex
		atlas_tex.region = Rect2(col * SPRITE_CELL_SIZE, row * SPRITE_CELL_SIZE, SPRITE_CELL_SIZE, SPRITE_CELL_SIZE)
		sf.add_frame(anim_name, atlas_tex)

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_simulate_local_movement(delta)
		_request_local_attack()
		_request_local_revive()
	if multiplayer.is_server():
		_advance_authoritative_combat(delta)
		_advance_authoritative_revive(delta)
	elif is_multiplayer_authority():
		_apply_replicated_combat_motion()
	if is_multiplayer_authority():
		_network_sync_age += delta
		if _network_sync_age >= NETWORK_SPAWN_SYNC_DELAY:
			_send_state.rpc(global_position, velocity, _controller.state)
	else:
		_simulate_remote_movement(delta)
		
	_update_animation()

func _update_animation() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var facing: float = _controller.facing_direction() if _controller != null else (1.0 if velocity.x >= 0 else -1.0)
	_sprite.flip_h = (facing < 0.0)

	# 1. Combat attack animations take priority
	if _combat != null and _combat.replicated_phase != AttackPhase.Value.READY:
		var atk_id: StringName = _combat.replicated_attack_id
		var attack_animation: StringName = animation_for_attack(character_id, atk_id)
		if _sprite.animation != attack_animation or _presented_attack_id != atk_id:
			_play_attack_animation(attack_animation)
		_presented_attack_id = atk_id
		return

	# 2. Movement state animation
	_presented_attack_id = StringName()
	var state = _controller.state if is_multiplayer_authority() and _controller != null else _remote_state
	match state:
		MovementState.Value.DASHING:
			if _sprite.animation != "dash": _sprite.play("dash")
		MovementState.Value.AIRBORNE:
			if velocity.y < 0.0:
				if _sprite.animation != "jump": _sprite.play("jump")
			else:
				if _sprite.animation != "fall": _sprite.play("fall")
		MovementState.Value.GROUNDED:
			if abs(velocity.x) > 10.0:
				if _sprite.animation != "run": _sprite.play("run")
			else:
				if _sprite.animation != "idle": _sprite.play("idle")


func _play_attack_animation(attack_animation: StringName) -> void:
	_sprite.stop()
	_sprite.frame = 0
	_sprite.play(attack_animation)

func _simulate_local_movement(delta: float) -> void:
	if _controller == null:
		return
	if _narrative_control_locked:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVITY * movement_profile.gravity_scale * delta
		move_and_slide()
		return
	var command: MovementCommand = MovementCommand.from_input()
	if is_downed():
		velocity.x = command.horizontal * survival_profile.crawl_speed
		if not is_on_floor():
			velocity.y += GRAVITY * movement_profile.gravity_scale * delta
		move_and_slide()
		return
	if _external_knockback_remaining > 0.0:
		_external_knockback_remaining = maxf(0.0, _external_knockback_remaining - delta)
		if not is_on_floor():
			velocity.y += GRAVITY * movement_profile.gravity_scale * delta
		move_and_slide()
		return
	velocity = _controller.simulate(command, is_on_floor(), delta, GRAVITY, _combat_gravity_multiplier())
	move_and_slide()

func _simulate_remote_movement(delta: float) -> void:
	global_position = global_position.lerp(_remote_position, minf(REMOTE_INTERPOLATION_SPEED * delta, 1.0))
	velocity = _remote_velocity

@rpc("authority", "unreliable")
func _send_state(new_position: Vector2, new_velocity: Vector2, new_state: MovementState.Value) -> void:
	if multiplayer.get_remote_sender_id() != peer_id:
		return
	_remote_position = new_position
	_remote_velocity = new_velocity
	_remote_state = new_state

func is_locally_controlled() -> bool:
	return is_multiplayer_authority()

func _request_local_attack() -> void:
	if not can_attack():
		return
	if Input.is_action_just_pressed(&"toggle_combat_debug"):
		var debug_enabled: bool = bool(ProjectSettings.get_setting(COMBAT_DEBUG_SETTING, true))
		ProjectSettings.set_setting(COMBAT_DEBUG_SETTING, not debug_enabled)
		_combat.hitbox.queue_redraw()
	var intent: AttackIntent.Value = AttackIntent.from_input(_combat_is_grounded())
	if intent == AttackIntent.Value.NONE:
		return
	if multiplayer.is_server():
		_start_authoritative_attack(intent, _combat_is_grounded())
	else:
		_request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, intent, is_on_floor(), global_position)


func _request_local_revive() -> void:
	if revive == null:
		return
	var smoke_holding: bool = multiplayer.is_server() and (OS.get_cmdline_user_args().has("--revive-smoke") or OS.get_cmdline_user_args().has("--enemy-retarget-smoke")) and _teammate() != null
	var holding: bool = (Input.is_action_pressed(&"interact") or smoke_holding or (not multiplayer.is_server() and OS.get_cmdline_user_args().has("--revive-forge"))) and can_revive()
	if multiplayer.is_server():
		_set_revive_hold(holding)
	else:
		_request_revive_hold.rpc_id(NetworkConstants.HOST_PEER_ID, holding)

@rpc("any_peer", "reliable")
func _request_attack(intent: AttackIntent.Value, reported_grounded: bool, reported_position: Vector2) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	var host_known_grounded: bool = _combat_is_grounded()
	if not attack_state_is_compatible(reported_grounded, host_known_grounded):
		print("[COMBAT] Attack rejected: peer=%d grounded mismatch" % peer_id)
		return
	if reported_position.distance_to(_remote_position) > 100.0:
		return
	global_position = reported_position
	_start_authoritative_attack(intent, host_known_grounded)

func _start_authoritative_attack(intent: AttackIntent.Value, reported_grounded: bool) -> void:
	if not _combat.request(intent, reported_grounded):
		return
	var attack: AttackData = _combat.current_attack()
	if attack == null:
		return
	_apply_combat_impulse(attack)
	print("[COMBAT] Attack lifecycle started: peer=%d attack=%s" % [peer_id, attack.attack_id])
	_replicate_combat_state.rpc(attack.attack_id, _combat.phase(), _controller.facing_direction())

func _advance_authoritative_combat(delta: float) -> void:
	if is_downed():
		return
	if _combat.resolve_slam_landing(_combat_is_grounded()):
		_replicate_combat_state.rpc(StringName(), AttackPhase.Value.READY, _controller.facing_direction())
		return
	var attack: AttackData = _combat.current_attack()
	if attack != null and attack.slam_descent_speed > 0.0 and _combat.phase() != AttackPhase.Value.READY:
		velocity.y = maxf(velocity.y, attack.slam_descent_speed)
	if _combat.advance_authoritative(delta, _combat_is_grounded(), _controller.facing_direction()):
		attack = _combat.current_attack()
		print("[COMBAT] Attack lifecycle phase: peer=%d phase=%s" % [peer_id, AttackPhase.Value.keys()[_combat.phase()]])
		_replicate_combat_state.rpc(attack.attack_id if attack != null else StringName(), _combat.phase(), _controller.facing_direction())

func _apply_combat_impulse(attack: AttackData) -> void:
	var facing: float = _controller.facing_direction()
	velocity += Vector2(attack.movement_impulse.x * facing, attack.movement_impulse.y)


func is_downed() -> bool:
	return health != null and health.is_downed()


func can_attack() -> bool:
	return not is_downed() and _external_knockback_remaining <= 0.0 and not _narrative_control_locked


func can_revive() -> bool:
	return not is_downed() and not _narrative_control_locked


func can_use_movement_actions() -> bool:
	return not is_downed() and _external_knockback_remaining <= 0.0 and not _narrative_control_locked


## Called by NarrativeSequenceRunner on every session player when a
## ControlBeat locks/unlocks gameplay. Setting the flag is safe on every
## peer (each peer only ever reads Input for its own locally-authoritative
## player); actually cancelling in-flight state below is host-only.
func set_narrative_control_locked(locked: bool) -> void:
	_narrative_control_locked = locked


## Host-only. Settles any transient movement/combat/revive state instead of
## leaving it stuck mid-action when a narrative sequence locks control
## (Phase 12 brief items 17/18). Reuses existing reset/cancel interfaces
## rather than duplicating their internals.
func cancel_transient_actions_for_narrative_lock() -> void:
	if not multiplayer.is_server():
		return
	_controller.reset_transient_state()
	velocity = Vector2.ZERO
	_combat.cancel_authoritative()
	_replicate_combat_state.rpc(StringName(), AttackPhase.Value.READY, _controller.facing_direction())
	_set_revive_hold(false)
	revive.reset()
	_replicate_revive_state_if_changed()


## Local-only presentation hook for CameraBeat (Phase 12 brief item 21):
## nudges this device's own local camera without touching any other peer's
## camera or the underlying player transform.
func focus_camera_on(target: Vector2) -> void:
	if _camera != null and is_multiplayer_authority():
		_camera.position = target - global_position


func restore_camera_focus() -> void:
	if _camera != null and is_multiplayer_authority():
		_camera.position = Vector2.ZERO


func crawl_speed() -> float:
	return survival_profile.crawl_speed if survival_profile != null else 0.0


func receive_authoritative_damage(amount: float, knockback: Vector2) -> bool:
	if not multiplayer.is_server() or health == null or not health.receive_authoritative_damage(amount):
		return false
	_external_knockback_remaining = survival_profile.knockback_lock_duration
	_controller.reset_transient_state()
	velocity = knockback
	_combat.cancel_authoritative()
	_replicate_combat_state.rpc(StringName(), AttackPhase.Value.READY, _controller.facing_direction())
	_replicate_survival_state.rpc(health.current_health, health.life_state, velocity, _external_knockback_remaining, global_position)
	print("[SURVIVAL] Host damage: peer=%d hp=%d state=%s" % [peer_id, health.current_health, PlayerLifeState.Value.keys()[health.life_state]])
	return true


func reset_encounter_authoritatively(new_position: Vector2) -> void:
	if not multiplayer.is_server():
		return
	health.restore_full()
	revive.reset()
	_clear_revive_input()
	_replicate_revive_state_if_changed()
	_combat.cancel_authoritative()
	_controller.reset_transient_state()
	global_position = new_position
	_remote_position = new_position
	velocity = Vector2.ZERO
	_external_knockback_remaining = 0.0
	_replicate_combat_state.rpc(StringName(), AttackPhase.Value.READY, _controller.facing_direction())
	_replicate_survival_state.rpc(health.current_health, health.life_state, velocity, 0.0, global_position)
	print("[SURVIVAL] Encounter reset: peer=%d hp=%d" % [peer_id, health.current_health])


@rpc("any_peer", "unreliable")
func _request_revive_hold(holding: bool) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_set_revive_hold(holding)


func _set_revive_hold(holding: bool) -> void:
	_revive_input_held = holding
	_revive_input_age = 0.0
	if not holding:
		_revive_rejection_logged = false


func _advance_authoritative_revive(delta: float) -> void:
	if revive == null:
		return
	_revive_input_age += delta
	var target: PrototypePlayer = _teammate()
	var holding: bool = _revive_input_held and _revive_input_age <= REVIVE_INPUT_TIMEOUT
	if holding and (target == null or not revive.is_valid_pair(self, target)) and not _revive_rejection_logged:
		_revive_rejection_logged = true
		print("[REVIVE] Host rejected invalid revive intent: peer=%d" % peer_id)
	if not holding:
		_revive_rejection_logged = false
	var completed: bool = revive.begin_or_continue(self, target, holding, delta) if target != null else false
	_replicate_revive_state_if_changed()
	if not completed or target == null:
		return
	target.health.restore_after_revive()
	target._controller.reset_transient_state()
	target.velocity = Vector2.ZERO
	target._remote_position = target.global_position
	target._external_knockback_remaining = 0.0
	target._clear_revive_input()
	target._replicate_survival_state.rpc(target.health.current_health, target.health.life_state, Vector2.ZERO, 0.0, target.global_position)
	revive.reset()
	_replicate_revive_state_if_changed()
	print("[REVIVE] Host completed: reviver=%d target=%d hp=%d" % [peer_id, target.peer_id, target.health.current_health])


func _teammate() -> PrototypePlayer:
	for node: Node in get_tree().get_nodes_in_group(&"session_players"):
		if node is PrototypePlayer and node != self:
			return node as PrototypePlayer
	return null


func _replicate_revive_state_if_changed() -> void:
	if revive.target_peer_id == _last_replicated_revive_target \
		and is_equal_approx(revive.progress, _last_replicated_revive_progress) \
		and revive.is_channeling == _last_replicated_revive_channeling:
		return
	_last_replicated_revive_target = revive.target_peer_id
	_last_replicated_revive_progress = revive.progress
	_last_replicated_revive_channeling = revive.is_channeling
	_replicate_revive_state.rpc(revive.target_peer_id, revive.progress, revive.is_channeling)


func _clear_revive_input() -> void:
	_revive_input_held = false
	_revive_input_age = REVIVE_INPUT_TIMEOUT
	_revive_rejection_logged = false

func _combat_is_grounded() -> bool:
	return is_on_floor() if is_multiplayer_authority() else _remote_state == MovementState.Value.GROUNDED

func _combat_gravity_multiplier() -> float:
	if multiplayer.is_server():
		return _combat.current_gravity_multiplier()
	if _replicated_attack != null and _replicated_phase != AttackPhase.Value.READY and _replicated_attack.allowed_in_air:
		return _replicated_attack.gravity_scale_during_attack
	return 1.0

static func attack_state_is_compatible(reported_grounded: bool, host_known_grounded: bool) -> bool:
	return reported_grounded == host_known_grounded


static func animation_for_attack(owner_character_id: StringName, attack_id: StringName) -> StringName:
	if owner_character_id == &"void" and attack_id == &"void_upperclaw":
		return &"upperclaw"
	if owner_character_id == &"butters" and attack_id == &"butters_slam":
		return &"belly_bash"
	return &"attack"

func _apply_replicated_combat_motion() -> void:
	if _replicated_attack != null and _replicated_attack.slam_descent_speed > 0.0 and _replicated_phase != AttackPhase.Value.READY:
		velocity.y = maxf(velocity.y, _replicated_attack.slam_descent_speed)

@rpc("any_peer", "call_local", "reliable")
func _replicate_combat_state(attack_id: StringName, new_phase: AttackPhase.Value, facing_direction: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	_replicated_attack = _attack_for_id(attack_id)
	_replicated_phase = new_phase
	_combat.set_replicated_state(attack_id, new_phase)
	if new_phase == AttackPhase.Value.STARTUP and _replicated_attack != null and is_multiplayer_authority() and not multiplayer.is_server():
		_apply_combat_impulse(_replicated_attack)
	_update_presentation()


@rpc("any_peer", "call_local", "reliable")
func _replicate_survival_state(new_health: int, new_life_state: PlayerLifeState.Value, knockback_velocity: Vector2, lock_duration: float, new_position: Vector2) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	health.apply_replicated_state(new_health, new_life_state)
	velocity = knockback_velocity
	_external_knockback_remaining = lock_duration
	global_position = new_position
	_remote_position = new_position
	_update_presentation()
	print("[SURVIVAL] Player state replicated: peer=%d hp=%d state=%s" % [peer_id, health.current_health, PlayerLifeState.Value.keys()[health.life_state]])


@rpc("any_peer", "call_local", "unreliable")
func _replicate_revive_state(target_peer: int, new_progress: float, new_channeling: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	revive.apply_replicated_state(target_peer, new_progress, new_channeling)
	_update_presentation()

func _attack_for_id(attack_id: StringName) -> AttackData:
	if combat_profile == null:
		return null
	for attack: AttackData in combat_profile.grounded_combo:
		if attack.attack_id == attack_id:
			return attack
	for attack: AttackData in [combat_profile.upperclaw, combat_profile.aerial_normal, combat_profile.slam]:
		if attack != null and attack.attack_id == attack_id:
			return attack
	return null

func _update_presentation() -> void:
	if not is_node_ready():
		return
	var local_player: bool = is_multiplayer_authority()
	_camera.enabled = local_player
	var attack_text: String = _combat.replicated_attack_id if _combat.replicated_phase != AttackPhase.Value.READY else &"ready"
	var phase_text: String = AttackPhase.Value.keys()[_combat.replicated_phase]
	var health_text: String = "%d/%d %s" % [health.current_health, health.max_health(), PlayerLifeState.Value.keys()[health.life_state]]
	var revive_text: String = "revive %.0f%%" % (revive.progress_fraction() * 100.0)
	_debug_label.text = "%s | peer %d | %s | %s | %s\nHP %s | %s" % [character_id.capitalize(), peer_id, "LOCAL" if local_player else "REMOTE", attack_text, phase_text, health_text, revive_text]
	if _body_visual:
		_body_visual.color = Color("e6a34a") if character_id == NetworkConstants.HOST_CHARACTER else Color("7e6ae6")
	if _sprite:
		_sprite.modulate = Color(0.55, 0.55, 0.55, 1.0) if is_downed() else Color.WHITE
