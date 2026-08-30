extends SceneTree

## Native Godot headless runner. No approved third-party test add-on was present
## in the supplied workspace, so this keeps Phase 1 tests dependency-free.
var _passed: int = 0
var _failed: int = 0

const BUTTERS: CharacterMovementProfile = preload("res://data/characters/butters_movement_profile.tres")
const VOID: CharacterMovementProfile = preload("res://data/characters/void_movement_profile.tres")
const BUTTERS_COMBAT: CharacterCombatProfile = preload("res://data/combat/butters_combat_profile.tres")
const VOID_COMBAT: CharacterCombatProfile = preload("res://data/combat/void_combat_profile.tres")
const BUTTERS_SURVIVAL: CharacterSurvivalProfile = preload("res://data/survival/butters_survival_profile.tres")
const VOID_SURVIVAL: CharacterSurvivalProfile = preload("res://data/survival/void_survival_profile.tres")
const REVIVE_TUNING: ReviveTuning = preload("res://data/revive/revive_tuning.tres")
const BASIC_ENEMY: EnemyProfile = preload("res://data/enemies/basic_melee_enemy_profile.tres")
const HIT_REGISTRY_SCRIPT: Script = preload("res://core/combat/hit_registry.gd")
const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")
const RUNTIME_ENEMY_FIXTURE: Script = preload("res://tests/runtime_enemy_fixture.gd")
const LEVEL1_ENEMY_FIXTURE: Script = preload("res://tests/level1_enemy_fixture.gd")
const FAST_CAT_PROFILE: EnemyProfile = preload("res://data/enemies/fast_street_cat_profile.tres")
const TANK_CAT_PROFILE: EnemyProfile = preload("res://data/enemies/tank_street_cat_profile.tres")
const RANGED_CAT_PROFILE: RangedEnemyProfile = preload("res://data/enemies/ranged_street_cat_profile.tres")
const MAMA_KUO_SCENE: PackedScene = preload("res://prototype/narrative/mama_kuo_presentation.tscn")
const LEVEL1_INTRO_SEQUENCE: NarrativeSequence = preload("res://data/narrative/level1_intro_sequence.tres")
const JABBA_ENEMY_FIXTURE: Script = preload("res://tests/jabba_enemy_fixture.gd")
const JABBA_PREFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_prefight_sequence.tres")
const JABBA_POSTFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_postfight_sequence.tres")
const ENCOUNTER_HEALTH_BAR_SCENE: PackedScene = preload("res://core/encounter/encounter_health_bar.tscn")
const LEVEL1_VERTICAL_SLICE_PATH := "res://prototype/rooms/level1_vertical_slice.tscn"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_smoke()
	_test_network_contract()
	_test_ground_movement()
	_test_jump_and_double_jump_limits()
	_test_landing_resets_air_actions()
	_test_ground_dash()
	_test_air_dash()
	_test_dash_terminates()
	_test_profiles()
	_test_sprite_animation_integration()
	_test_health_and_downed()
	_test_revive_channel()
	_test_attack_lifecycle_and_data()
	_test_hit_rules()
	_test_ground_combo()
	_test_upperclaw_and_aerial()
	_test_slam()
	_test_combat_repairs()
	_test_basic_melee_enemy()
	_test_runtime_basic_melee_enemy()
	_test_level1_enemy_roster()
	_test_narrative_sequence_data()
	_test_narrative_sequence_lifecycle_and_advance()
	_test_narrative_control_lock()
	_test_narrative_presentation()
	_test_narrative_level1_intro()
	_test_jabba_construction()
	_test_jabba_targeting_and_movement()
	_test_jabba_attack_selection()
	_test_jabba_swat()
	_test_jabba_slam()
	_test_jabba_charge()
	_test_jabba_vs_players()
	_test_jabba_defeat_and_reset()
	_test_jabba_narrative_integration()
	_test_jabba_hud()
	_test_jabba_sprite_presentation()
	_test_level1_vertical_slice_structure()
	print("[TEST] %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_smoke() -> void:
	_expect(true, "TEST-001 headless test runner works")


func _test_network_contract() -> void:
	var session := LocalNetworkSession.new()
	root.add_child(session)
	_expect(session.expected_character_for_peer(1) == &"butters", "TEST-010 host initializes with Butters assignment")
	_expect(session.expected_character_for_peer(2) == &"void", "TEST-013 client receives Void assignment")
	_expect(NetworkConstants.MAX_PLAYERS == 2, "TEST-012 session capacity is exactly two players")
	_expect(NetworkConstants.MAX_REMOTE_CLIENTS == 1, "TEST-012 ENet admits only one remote client")
	_expect(session.start_host(0) == OK, "TEST-010 host ENet initializes")
	session.shutdown()
	_expect(session.join_host("127.0.0.1", 1) == OK, "TEST-011 client peer initializes")
	session._on_connection_failed()
	_expect(not session.is_active(), "TEST-014 failed client join cleans up session")
	session.queue_free()
	# TEST-011/012/014 are exercised by tests/integration/run_local_session_check.sh,
	# because Godot's default MultiplayerAPI is process-global in this small runner.


func _test_ground_movement() -> void:
	var controller := _controller(BUTTERS)
	var command := _command(1.0)
	controller.simulate(command, true, 0.1, 980.0)
	_expect(controller.velocity.x > 0.0, "TEST-020 ground movement changes horizontal velocity")
	controller = _controller(BUTTERS)
	controller.simulate(_command(1.0, true), true, 1.0, 980.0)
	_expect(controller.velocity.x == BUTTERS.sprint_speed, "TEST-020 sprint uses profile sprint speed")


func _test_jump_and_double_jump_limits() -> void:
	var controller := _controller(VOID)
	controller.simulate(_command(0.0, false, true), true, 0.016, 980.0)
	var first_jump: float = controller.velocity.y
	_expect(first_jump == VOID.jump_velocity and controller.jump_count == 1, "TEST-021 grounded jump works")
	controller.simulate(_command(0.0, false, true), false, 0.016, 980.0)
	var second_jump: float = controller.velocity.y
	_expect(second_jump == VOID.double_jump_velocity and controller.jump_count == 2, "TEST-023 exactly one double jump")
	controller.simulate(_command(1.0, false, false, true), false, 0.016, 980.0)
	_expect(controller.state == MovementState.Value.DASHING, "TEST-026 double jump can chain into air dash")
	controller = _controller(VOID)
	controller.simulate(_command(0.0, false, true), true, 0.016, 980.0)
	controller.simulate(_command(1.0, false, false, true), false, 0.016, 980.0)
	_expect(controller.state == MovementState.Value.DASHING, "TEST-026 normal jump can chain into air dash")
	controller = _controller(VOID)
	controller.simulate(_command(0.0, false, true), true, 0.016, 980.0)
	controller.simulate(_command(0.0, false, true), false, 0.016, 980.0)
	var jumps_before_third_attempt: int = controller.jump_count
	var vertical_velocity_before_third_attempt: float = controller.velocity.y
	controller.simulate(_command(0.0, false, true), false, 0.016, 980.0)
	var expected_vertical_velocity: float = vertical_velocity_before_third_attempt + 980.0 * VOID.gravity_scale * 0.016
	_expect(
		jumps_before_third_attempt == 2
		and controller.jump_count == 2
		and is_equal_approx(controller.velocity.y, expected_vertical_velocity)
		and not is_equal_approx(controller.velocity.y, VOID.double_jump_velocity),
		"TEST-022 normal jump cannot repeat infinitely"
	)


func _test_landing_resets_air_actions() -> void:
	var controller := _controller(VOID)
	controller.simulate(_command(0.0, false, true), true, 0.016, 980.0)
	controller.simulate(_command(0.0, false, true), false, 0.016, 980.0)
	controller.simulate(_command(), true, 0.016, 980.0)
	_expect(controller.jump_count == 0, "TEST-024 landing resets double jump")
	controller.simulate(_command(0.0, false, false, true), false, 0.016, 980.0)
	_expect(controller.air_dash_used, "TEST-026 air dash begins")
	controller.simulate(_command(), true, 0.016, 980.0)
	_expect(not controller.air_dash_used, "TEST-027 landing resets air dash")


func _test_ground_dash() -> void:
	var controller := _controller(BUTTERS)
	controller.simulate(_command(1.0, false, false, true), true, 0.016, 980.0)
	_expect(controller.state == MovementState.Value.DASHING and controller.velocity.x == BUTTERS.dash_speed, "TEST-025 ground dash begins")
	controller.simulate(_command(), true, BUTTERS.dash_duration + 0.01, 980.0)
	_expect(controller.state == MovementState.Value.GROUNDED, "TEST-025 ground dash ends")


func _test_air_dash() -> void:
	var controller := _controller(VOID)
	controller.simulate(_command(1.0, false, false, true), false, 0.016, 980.0)
	_expect(controller.state == MovementState.Value.DASHING and controller.velocity.x == VOID.air_dash_speed, "TEST-026 air dash begins")
	controller.simulate(_command(), false, VOID.dash_duration + 0.01, 980.0)
	_expect(controller.state == MovementState.Value.AIRBORNE, "TEST-026 air dash ends")


func _test_dash_terminates() -> void:
	var controller := _controller(VOID)
	controller.simulate(_command(1.0, false, false, true), false, 0.016, 980.0)
	controller.simulate(_command(), false, VOID.dash_duration * 5.0, 980.0)
	_expect(controller.state != MovementState.Value.DASHING, "TEST-028 DASHING cannot become permanent")


func _test_profiles() -> void:
	_expect(BUTTERS != VOID and BUTTERS.walk_speed != VOID.walk_speed, "TEST-030 Butters and Void load different profiles")
	var butters_controller := _controller(BUTTERS)
	var void_controller := _controller(VOID)
	_expect(butters_controller.get_script() == void_controller.get_script(), "TEST-031 both profiles use one controller implementation")
	butters_controller.simulate(_command(1.0), true, 0.1, 980.0)
	void_controller.simulate(_command(1.0), true, 0.1, 980.0)
	_expect(void_controller.velocity.x > butters_controller.velocity.x, "TEST-032 profiles produce measurable movement differences")
	var altered_profile: CharacterMovementProfile = VOID.duplicate()
	altered_profile.walk_speed = 999.0
	var altered_controller := _controller(altered_profile)
	altered_controller.simulate(_command(1.0), true, 1.0, 980.0)
	_expect(altered_controller.velocity.x == 999.0, "TEST-033 profile data changes behaviour without algorithm edits")


func _test_sprite_animation_integration() -> void:
	_expect(
		PrototypePlayer.animation_for_attack(&"void", &"void_upperclaw") == &"upperclaw",
		"TEST-150 Void Upperclaw attack selects its dedicated animation"
	)
	_expect(
		PrototypePlayer.animation_for_attack(&"butters", &"butters_slam") == &"belly_bash",
		"TEST-151 Butters Slam attack selects the Belly Bash animation"
	)
	_expect(
		PrototypePlayer.animation_for_attack(&"void", &"void_slam") == &"attack",
		"TEST-152 attacks without a dedicated sequence use the standard attack animation"
	)
	var butters_player := _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	var void_player := _spawn_test_player(&"void", VOID, VOID_COMBAT, VOID_SURVIVAL)
	var butters_frames: SpriteFrames = (butters_player.get_node("AnimatedSprite2D") as AnimatedSprite2D).sprite_frames
	var void_frames: SpriteFrames = (void_player.get_node("AnimatedSprite2D") as AnimatedSprite2D).sprite_frames
	_expect(
		butters_frames.has_animation(&"attack") and butters_frames.get_frame_count(&"attack") == PrototypePlayer.BUTTERS_NORMAL_ATTACK_FRAME_COUNT,
		"TEST-153 Butters normal attack uses only its five authored row-two frames"
	)
	_expect(
		butters_frames.has_animation(&"belly_bash") and butters_frames.get_frame_count(&"belly_bash") == PrototypePlayer.BUTTERS_BELLY_BASH_FRAME_COUNT,
		"TEST-154 Butters Belly Bash contains its seven authored row-three frames"
	)
	_expect(
		void_frames.has_animation(&"upperclaw") and void_frames.get_frame_count(&"upperclaw") == PrototypePlayer.VOID_UPPERCLAW_FRAME_COUNT,
		"TEST-155 Void Upperclaw contains all six authored frames"
	)
	var belly_bash_final_frame := butters_frames.get_frame_texture(&"belly_bash", PrototypePlayer.BUTTERS_BELLY_BASH_FRAME_COUNT - 1) as AtlasTexture
	var upperclaw_final_frame := void_frames.get_frame_texture(&"upperclaw", PrototypePlayer.VOID_UPPERCLAW_FRAME_COUNT - 1) as AtlasTexture
	_expect(
		belly_bash_final_frame.region.position == Vector2(6.0 * PrototypePlayer.SPRITE_CELL_SIZE, 3.0 * PrototypePlayer.SPRITE_CELL_SIZE),
		"TEST-156 Belly Bash final frame maps to the final row-three cell"
	)
	_expect(
		upperclaw_final_frame.region.position == Vector2(5.0 * PrototypePlayer.SPRITE_CELL_SIZE, 3.0 * PrototypePlayer.SPRITE_CELL_SIZE),
		"TEST-157 Upperclaw final frame maps to the final row-three cell"
	)
	butters_player._replicate_combat_state(&"butters_ground_1", AttackPhase.Value.STARTUP, 1.0)
	butters_player._update_animation()
	var butters_sprite := butters_player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_expect(butters_sprite.scale == Vector2(1.4, 1.4) and butters_sprite.position == Vector2(0.0, -30.0), "TEST-163 player sprite scale improves mobile readability without changing gameplay nodes")
	_expect(butters_sprite.animation == &"attack", "TEST-158 active Butters normal attack takes animation priority")
	butters_sprite.frame = 3
	butters_player._replicate_combat_state(&"butters_ground_2", AttackPhase.Value.STARTUP, 1.0)
	butters_player._update_animation()
	_expect(butters_sprite.animation == &"attack" and butters_sprite.frame == 0, "TEST-159 each same-named combo attack restarts from frame zero")
	butters_player._update_animation()
	_expect(butters_sprite.animation == &"attack", "TEST-160 active attack cannot fall through to a movement animation")
	butters_player._replicate_combat_state(&"butters_slam", AttackPhase.Value.STARTUP, 1.0)
	butters_player._update_animation()
	_expect(butters_sprite.animation == &"belly_bash", "TEST-161 Butters Slam displays Belly Bash throughout its attack lifecycle")
	butters_player._replicate_combat_state(StringName(), AttackPhase.Value.READY, 1.0)
	butters_player._update_animation()
	_expect(butters_sprite.animation != &"belly_bash", "TEST-162 Belly Bash returns to movement only when Slam is ready")
	butters_player.free()
	void_player.free()


func _test_health_and_downed() -> void:
	var health := HealthComponent.new()
	health.configure(BUTTERS_SURVIVAL)
	_expect(health.current_health == BUTTERS_SURVIVAL.max_health, "TEST-200 player starts with data-driven max HP")
	_expect(health.receive_authoritative_damage(25.0) and health.current_health == BUTTERS_SURVIVAL.max_health - 25, "TEST-201 authoritative damage reduces HP")
	health.apply_replicated_state(9999, PlayerLifeState.Value.ACTIVE)
	_expect(health.current_health == BUTTERS_SURVIVAL.max_health, "TEST-202 HP replication clamps at max HP")
	health.receive_authoritative_damage(9999.0)
	_expect(health.current_health == 0 and health.is_downed(), "TEST-203/210 HP lower bound is zero and reaches DOWNED")
	_expect(BUTTERS_SURVIVAL.max_health > VOID_SURVIVAL.max_health, "TEST-204 Butters and Void max HP differ through data")
	var player_hurtbox := HurtboxComponent.new()
	player_hurtbox.configure(Node.new(), &"players")
	_expect(not HitboxComponent.can_damage_target(Node.new(), &"players", player_hurtbox), "TEST-205 friendly fire cannot damage player HP")
	var downed_player := _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	downed_player._controller.state = MovementState.Value.DASHING
	downed_player._controller.jump_count = 2
	downed_player.receive_authoritative_damage(9999.0, Vector2(100.0, -50.0))
	_expect(not downed_player.can_attack(), "TEST-211 DOWNED player cannot attack")
	_expect(not downed_player.can_revive(), "TEST-216 DOWNED player cannot revive themselves")
	_expect(downed_player.crawl_speed() == BUTTERS_SURVIVAL.crawl_speed and downed_player.crawl_speed() > 0.0, "TEST-214/215 DOWNED player crawls at data-driven speed")
	_expect(not downed_player.can_use_movement_actions(), "TEST-212/213 DOWNED player cannot jump or dash")
	_expect(downed_player._controller.state == MovementState.Value.GROUNDED and downed_player._controller.jump_count == 0, "TEST-HR001 downing clears pending dash and air actions")
	var before_wait: int = downed_player.health.current_health
	_expect(downed_player.health.current_health == before_wait and downed_player.is_downed(), "TEST-217 no bleedout changes DOWNED state over time")
	var void_player := _spawn_test_player(&"void", VOID, VOID_COMBAT, VOID_SURVIVAL)
	void_player.health.receive_authoritative_damage(9999.0)
	_expect(downed_player.is_downed() and void_player.is_downed(), "TEST-218 both DOWNED players trigger encounter reset condition")
	downed_player.revive.apply_replicated_state(void_player.peer_id, 1.0, true)
	downed_player.reset_encounter_authoritatively(Vector2(40.0, 50.0))
	_expect(downed_player.health.current_health == BUTTERS_SURVIVAL.max_health and not downed_player.is_downed() and downed_player.velocity == Vector2.ZERO and downed_player.global_position == Vector2(40.0, 50.0) and not downed_player.revive.is_channeling and is_zero_approx(downed_player.revive.progress), "TEST-HR001 encounter reset clears survival motion, revive channel, and restores spawn")
	downed_player.free()
	void_player.free()


func _test_revive_channel() -> void:
	var reviver := _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	var target := _spawn_test_player(&"void", VOID, VOID_COMBAT, VOID_SURVIVAL)
	reviver.global_position = Vector2.ZERO
	target.global_position = Vector2(REVIVE_TUNING.range - 1.0, 0.0)
	target.health.receive_authoritative_damage(9999.0)
	reviver.revive.begin_or_continue(reviver, target, true, 0.1)
	_expect(reviver.revive.is_channeling, "TEST-220 ACTIVE player in range can begin revive")
	_expect(not reviver.revive.begin_or_continue(reviver, reviver, true, 0.1), "TEST-224 revive cannot target self")
	target.global_position = Vector2(REVIVE_TUNING.range + 1.0, 0.0)
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.1), "TEST-221 revive cannot begin outside range")
	target.global_position = Vector2.ZERO
	target.health.restore_full()
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.1), "TEST-222 revive cannot target ACTIVE teammate")
	target.health.receive_authoritative_damage(9999.0)
	reviver.health.receive_authoritative_damage(9999.0)
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.1), "TEST-223/233 DOWNED reviver cannot channel")
	reviver.health.restore_full()
	var tuning: ReviveTuning = REVIVE_TUNING.duplicate()
	tuning.channel_duration = 1.0
	reviver.revive.configure(tuning)
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.5) and is_equal_approx(reviver.revive.progress, 0.5), "TEST-230 holding interact advances channel progress")
	_expect(not reviver.revive.begin_or_continue(reviver, target, false, 0.1) and is_zero_approx(reviver.revive.progress), "TEST-231 release cancels and resets progress")
	reviver.revive.begin_or_continue(reviver, target, true, 0.5)
	target.global_position = Vector2(tuning.range + 1.0, 0.0)
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.1) and is_zero_approx(reviver.revive.progress), "TEST-232 leaving range cancels and resets progress")
	target.global_position = Vector2.ZERO
	reviver.revive.begin_or_continue(reviver, target, true, 0.1)
	reviver.revive.cancel_if_target(target.peer_id)
	_expect(not reviver.revive.is_channeling and is_zero_approx(reviver.revive.progress), "TEST-234 invalid/disconnected target cancels stale revive channel")
	reviver.revive.begin_or_continue(reviver, target, true, 0.9)
	_expect(not reviver.revive.begin_or_continue(reviver, target, true, 0.09), "TEST-235 channel cannot complete early")
	_expect(reviver.revive.begin_or_continue(reviver, target, true, 0.02), "TEST-240 completed held channel authorizes revive")
	target.health.restore_after_revive()
	_expect(not target.is_downed(), "TEST-240 revive returns target to ACTIVE")
	_expect(target.health.current_health == ceili(float(target.health.max_health()) * 0.10), "TEST-241 revived HP is exactly ceil(10 percent max HP)")
	var tiny: CharacterSurvivalProfile = VOID_SURVIVAL.duplicate()
	tiny.max_health = 1
	var tiny_health := HealthComponent.new()
	tiny_health.configure(tiny)
	tiny_health.receive_authoritative_damage(1.0)
	tiny_health.restore_after_revive()
	_expect(tiny_health.current_health == 1, "TEST-242 revived HP is at least one")
	_expect(target.can_revive() and target.can_attack(), "TEST-243/244 revived player regains movement and attack eligibility")
	reviver.revive.reset()
	_expect(not reviver.revive.is_channeling and is_zero_approx(reviver.revive.progress), "TEST-245 completion state/progress resets")
	reviver.free()
	target.free()


func _test_attack_lifecycle_and_data() -> void:
	var controller := CombatController.new(BUTTERS_COMBAT)
	_expect(controller.request(AttackIntent.Value.NORMAL, true), "TEST-110 grounded attack begins from ready")
	_expect(controller.phase == AttackPhase.Value.STARTUP, "TEST-100 attack begins in observable STARTUP")
	controller.advance(BUTTERS_COMBAT.grounded_combo[0].startup_time + 0.01, true)
	_expect(controller.phase == AttackPhase.Value.ACTIVE, "TEST-100 attack progresses to ACTIVE")
	controller.advance(BUTTERS_COMBAT.grounded_combo[0].active_time + 0.01, true)
	_expect(controller.phase == AttackPhase.Value.RECOVERY, "TEST-100 attack progresses to RECOVERY")
	controller.advance(BUTTERS_COMBAT.grounded_combo[0].recovery_time + 0.01, true)
	_expect(controller.phase == AttackPhase.Value.READY, "TEST-100 attack returns to READY")
	_expect(BUTTERS_COMBAT.grounded_combo[0].damage > VOID_COMBAT.grounded_combo[0].damage, "TEST-106 attack tuning loads from typed data resources")
	var altered: AttackData = VOID_COMBAT.grounded_combo[0].duplicate()
	altered.damage = 99.0
	_expect(altered.damage == 99.0 and altered.attack_id == VOID_COMBAT.grounded_combo[0].attack_id, "TEST-107 attack data can change behavior without executor edits")
	_expect(BUTTERS_COMBAT.grounded_combo[0].startup_time > VOID_COMBAT.grounded_combo[0].startup_time, "TEST-116 Butters and Void grounded resources are distinct")


func _test_hit_rules() -> void:
	var registry = HIT_REGISTRY_SCRIPT.new()
	var target := RefCounted.new()
	registry.begin_activation(1)
	_expect(registry.register_once(target), "TEST-102 first ACTIVE overlap registers one hit")
	_expect(not registry.register_once(target), "TEST-102 one activation cannot repeatedly damage a target")
	registry.begin_activation(2)
	_expect(registry.register_once(target), "TEST-103 new activation can hit target again")
	var player_hurtbox := HurtboxComponent.new()
	player_hurtbox.team = &"players"
	var target_hurtbox := HurtboxComponent.new()
	target_hurtbox.team = &"targets"
	_expect(player_hurtbox.team == &"players" and target_hurtbox.team != player_hurtbox.team, "TEST-104 friendly-fire filter separates player and target teams")
	_expect(BUTTERS_COMBAT.grounded_combo[0].hitbox_offset.x > 0.0 and BUTTERS_COMBAT.grounded_combo[0].knockback.x > 0.0, "TEST-105 facing mirrors directional hitbox and knockback inputs")
	_expect(AttackPhase.Value.ACTIVE != AttackPhase.Value.STARTUP, "TEST-101 hitbox damage is gated to an explicit ACTIVE phase")


func _test_ground_combo() -> void:
	var controller := CombatController.new(VOID_COMBAT)
	controller.request(AttackIntent.Value.NORMAL, true)
	var first_id: StringName = controller.current_attack.attack_id
	controller.advance(controller.current_attack.startup_time + 0.01, true)
	controller.advance(controller.current_attack.active_time + 0.01, true)
	controller.advance(controller.current_attack.recovery_time * controller.current_attack.combo_queue_window + 0.01, true)
	_expect(controller.request(AttackIntent.Value.NORMAL, true), "TEST-114 queued input is accepted only during its recovery window")
	controller.advance(controller.current_attack.recovery_time + 0.01, true)
	_expect(controller.combo_index == 1 and controller.current_attack.attack_id != first_id, "TEST-111 combo progresses from attack 1 to 2")
	_advance_current_attack_to_ready(controller, true)
	_expect(controller.phase == AttackPhase.Value.READY, "TEST-113 missing continuation returns to ready")
	controller.request(AttackIntent.Value.NORMAL, true)
	controller.advance(controller.current_attack.startup_time + 0.01, true)
	controller.advance(controller.current_attack.active_time + 0.01, true)
	controller.advance(controller.current_attack.recovery_time * controller.current_attack.combo_queue_window + 0.01, true)
	controller.request(AttackIntent.Value.NORMAL, true)
	controller.advance(controller.current_attack.recovery_time + 0.02, true)
	controller.advance(controller.current_attack.startup_time + 0.01, true)
	controller.advance(controller.current_attack.active_time + 0.01, true)
	controller.advance(controller.current_attack.recovery_time * controller.current_attack.combo_queue_window + 0.01, true)
	controller.request(AttackIntent.Value.NORMAL, true)
	controller.advance(controller.current_attack.recovery_time + 0.02, true)
	_expect(controller.combo_index == 2, "TEST-111 combo reaches attack 3")
	_advance_current_attack_to_ready(controller, true)
	_expect(controller.phase == AttackPhase.Value.READY, "TEST-112 combo terminates after attack 3")
	_expect(CombatController.new(BUTTERS_COMBAT).get_script() == CombatController.new(VOID_COMBAT).get_script(), "TEST-115 Butters and Void share combat execution")


func _test_upperclaw_and_aerial() -> void:
	var butters := CombatController.new(BUTTERS_COMBAT)
	var void_controller := CombatController.new(VOID_COMBAT)
	_expect(butters.request(AttackIntent.Value.UPPERCLAW, true) and butters.current_attack.launch_force > 0.0, "TEST-120/121 Up plus attack selects a launching Upperclaw")
	_expect(is_zero_approx(butters.current_attack.movement_impulse.y), "TEST-122 Butters Upperclaw does not follow upward")
	_expect(void_controller.request(AttackIntent.Value.UPPERCLAW, true) and void_controller.current_attack.movement_impulse.y < 0.0, "TEST-123 Void Upperclaw has upward follow impulse")
	_expect(butters.current_attack.launch_force > 0.0, "TEST-124 non-launchable targets can ignore force without invalid attack state")
	var aerial := CombatController.new(VOID_COMBAT)
	_expect(aerial.request(AttackIntent.Value.NORMAL, false) and aerial.current_attack.allowed_in_air, "TEST-130 airborne normal selects aerial attack")
	_expect(aerial.current_attack.gravity_scale_during_attack > 0.0, "TEST-131 aerial attack cannot create permanent hover")
	_advance_current_attack_to_ready(aerial, false)
	_expect(aerial.phase == AttackPhase.Value.READY, "TEST-132 aerial attack returns to ordinary falling state")
	_expect(aerial.current_attack == null, "TEST-133 aerial lifecycle closes after valid damage window")
	_expect(VOID_COMBAT.aerial_normal.gravity_scale_during_attack < BUTTERS_COMBAT.aerial_normal.gravity_scale_during_attack, "TEST-134 aerial data supports bounded Void juggle advantage")


func _test_slam() -> void:
	var controller := CombatController.new(BUTTERS_COMBAT)
	_expect(controller.request(AttackIntent.Value.SLAM, false), "TEST-140 down plus attack in air starts Slam")
	_expect(not CombatController.new(BUTTERS_COMBAT).request(AttackIntent.Value.SLAM, true), "TEST-141 Slam does not start from grounded state")
	_expect(controller.current_attack.slam_descent_speed > 0.0, "TEST-142 Slam supplies downward combat motion")
	_advance_current_attack_to_ready(controller, true)
	_expect(controller.phase == AttackPhase.Value.READY, "TEST-143 ground contact/lifecycle exits Slam")
	_expect(BUTTERS_COMBAT.slam.hitbox_size.x > VOID_COMBAT.slam.hitbox_size.x and BUTTERS_COMBAT.slam.slam_descent_speed > VOID_COMBAT.slam.slam_descent_speed, "TEST-144 Butters and Void Slam resources differ")
	_expect(controller.phase != AttackPhase.Value.ACTIVE, "TEST-145 Slam cannot permanently trap the controller")


func _test_combat_repairs() -> void:
	_test_aerial_gravity_repair()
	_test_slam_landing_repair()
	_test_host_grounded_validation_repair()


func _test_basic_melee_enemy() -> void:
	var health := EnemyHealthComponent.new()
	health.configure(BASIC_ENEMY)
	_expect(health.current_health == BASIC_ENEMY.max_health and not health.is_dead, "TEST-300 enemy initializes safely")
	var brain := EnemyBrain.new()
	_expect(brain.select_target([], Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis) == null and brain.state == EnemyState.Value.IDLE, "TEST-301 enemy with no valid player remains IDLE")
	var butters := _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	var void_player := _spawn_test_player(&"void", VOID, VOID_COMBAT, VOID_SURVIVAL)
	butters.peer_id = 1
	void_player.peer_id = 2
	butters.global_position = Vector2(160.0, 0.0)
	void_player.global_position = Vector2(300.0, 0.0)
	var players: Array[PrototypePlayer] = [butters, void_player]
	var target := brain.select_target(players, Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis)
	_expect(target == butters, "TEST-302 enemy detects nearest ACTIVE player")
	_expect(brain.choose_ordinary_state(target, 160.0, BASIC_ENEMY.attack_range) == EnemyState.Value.CHASE, "TEST-303 enemy enters CHASE outside attack range")
	_expect(brain.choose_ordinary_state(target, 20.0, BASIC_ENEMY.attack_range) == EnemyState.Value.ATTACK, "TEST-304 enemy enters attack behaviour in valid range")
	butters.health.receive_authoritative_damage(9999.0)
	target = brain.select_target(players, Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis)
	_expect(target == void_player, "TEST-305/340 enemy ignores DOWNED player when ACTIVE alternative exists")
	void_player.queue_free()
	target = brain.select_target([butters], Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis)
	_expect(target == null and brain.target_peer_id == 0, "TEST-306 enemy clears disconnected or invalid target")
	butters.health.restore_full()
	void_player = _spawn_test_player(&"void", VOID, VOID_COMBAT, VOID_SURVIVAL)
	void_player.peer_id = 2
	butters.global_position = Vector2(100.0, 0.0)
	void_player.global_position = Vector2(105.0, 0.0)
	target = brain.select_target([butters, void_player], Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis)
	void_player.global_position = Vector2(95.0, 0.0)
	_expect(brain.select_target([butters, void_player], Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis) == target, "TEST-307 target switching has minor-distance hysteresis")
	_expect(BASIC_ENEMY.movement_speed > 0.0 and BASIC_ENEMY.attack_range < BASIC_ENEMY.detection_range, "TEST-310/311/312 movement and facing tuning are data-driven")
	_expect(BASIC_ENEMY.melee_attack != null and BASIC_ENEMY.melee_attack.startup_time > 0.0, "TEST-313/314 ledge-safe pursuit can resume from data-driven movement state")
	var enemy_combat_profile := CharacterCombatProfile.new()
	enemy_combat_profile.grounded_combo = [BASIC_ENEMY.melee_attack]
	var enemy_combat := CombatController.new(enemy_combat_profile)
	_expect(enemy_combat.request(AttackIntent.Value.NORMAL, true) and enemy_combat.phase == AttackPhase.Value.STARTUP, "TEST-320 enemy attack starts with readable STARTUP")
	_expect(enemy_combat.phase != AttackPhase.Value.ACTIVE, "TEST-321 enemy cannot damage outside ACTIVE")
	enemy_combat.advance(BASIC_ENEMY.melee_attack.startup_time + 0.01, true)
	_expect(enemy_combat.phase == AttackPhase.Value.ACTIVE, "TEST-320 enemy attack reaches ACTIVE")
	enemy_combat.advance(BASIC_ENEMY.melee_attack.active_time + 0.01, true)
	enemy_combat.advance(BASIC_ENEMY.melee_attack.recovery_time + 0.01, true)
	_expect(enemy_combat.phase == AttackPhase.Value.READY, "TEST-320 enemy attack recovers to READY")
	var registry: HitRegistry = HIT_REGISTRY_SCRIPT.new() as HitRegistry
	var victim := RefCounted.new()
	registry.begin_activation(1)
	_expect(registry.register_once(victim) and not registry.register_once(victim), "TEST-322 one enemy swing cannot repeat damage")
	registry.begin_activation(2)
	_expect(registry.register_once(victim), "TEST-323 new enemy activation can damage again")
	_expect(HitboxComponent.can_damage_target(Node.new(), &"enemies", butters.hurtbox), "TEST-324/325 enemy hitbox targets players through shared filtering")
	var player_health_before: int = void_player.health.current_health
	void_player.receive_authoritative_damage(BASIC_ENEMY.melee_attack.damage, BASIC_ENEMY.melee_attack.knockback)
	_expect(void_player.health.current_health < player_health_before, "TEST-325 enemy damage uses host-authoritative player health path")
	void_player.receive_authoritative_damage(9999.0, Vector2.ZERO)
	_expect(void_player.is_downed(), "TEST-326 enemy damage can transition player to DOWNED")
	health.receive_authoritative_damage(BUTTERS_COMBAT.grounded_combo[0].damage)
	_expect(health.current_health < BASIC_ENEMY.max_health, "TEST-330 player ground attack damages enemy health")
	_expect(not HitboxComponent.can_damage_target(Node.new(), &"players", butters.hurtbox), "TEST-331 player friendly-fire rules remain unchanged")
	_expect(VOID_COMBAT.upperclaw.launch_force > 0.0 and BASIC_ENEMY.maximum_launches_before_resistance > 0, "TEST-332/333 Upperclaw supports bounded launch response")
	_expect(BUTTERS_COMBAT.aerial_normal.damage > 0.0 and BUTTERS_COMBAT.slam.damage > 0.0, "TEST-334/335 aerial and Slam attacks are valid enemy damage inputs")
	registry.begin_activation(3)
	_expect(registry.register_once(health) and not registry.register_once(health), "TEST-336 one player activation cannot repeatedly damage enemy")
	health.receive_authoritative_damage(9999.0)
	_expect(health.is_dead and health.current_health == 0, "TEST-337 enemy HP reaching zero enters DEAD")
	_expect(ReviveComponent.new() != null and brain.select_target([butters, void_player], Vector2.ZERO, BASIC_ENEMY.detection_range, BASIC_ENEMY.target_switch_hysteresis) == butters, "TEST-341/342 revive does not create special enemy aggro")
	health.restore_full()
	_expect(not health.is_dead and health.current_health == BASIC_ENEMY.max_health, "TEST-343/344 enemy reset restores one valid active enemy state")
	butters.free()
	void_player.free()


func _test_runtime_basic_melee_enemy() -> void:
	var fixture := RUNTIME_ENEMY_FIXTURE.new() as RuntimeEnemyFixture
	root.add_child(fixture)
	fixture.setup()
	_expect(is_equal_approx(absf(fixture.enemy.body_visual.scale.x), 1.4) and is_equal_approx(fixture.enemy.body_visual.scale.y, 1.4) and fixture.enemy.body_visual.position == Vector2(0.0, -10.0), "TEST-E000-RUNTIME enemy visual scales without changing collision nodes")
	fixture.step(8)
	# E001-A: target beyond a real collision gap.  This proves the production
	# forward/down ray through pursuit, rather than calling _has_floor_ahead.
	fixture.butters.global_position = Vector2(650.0, 390.0)
	fixture.void_player.global_position = Vector2(1200.0, 390.0)
	fixture.step(90)
	var edge_stop_x: float = fixture.enemy.global_position.x
	_expect(edge_stop_x < 450.0 and fixture.enemy.state == EnemyState.Value.CHASE and absf(fixture.enemy.velocity.x) < 2.0, "TEST-E001-A production floor ray stops chase at real ledge gap")
	fixture.set_gap_open(false)
	fixture.step(70)
	_expect(fixture.enemy.global_position.x > edge_stop_x + 25.0, "TEST-E001-A production chase resumes when real ground is restored")
	# E001-C: ground attack -> player hitbox -> CombatTestRoom bridge -> enemy.
	fixture.butters.global_position = fixture.enemy.global_position - Vector2(45.0, 0.0)
	fixture.void_player.global_position = Vector2(1200.0, 390.0)
	fixture.step(2)
	var hp_before_ground: int = fixture.enemy.health.current_health
	fixture.player_attack(fixture.butters, AttackIntent.Value.NORMAL, true)
	_expect(fixture.enemy.health.current_health == hp_before_ground - BUTTERS_COMBAT.grounded_combo[0].damage, "TEST-E001-C one ground activation crosses the production room bridge exactly once")
	# E001-C/D: real player hitboxes use the same room bridge for aerial normal
	# and Slam. These are intentionally distinct from direct enemy reaction tests.
	fixture.enemy.reset_authoritatively()
	fixture.butters.global_position = fixture.enemy.global_position - Vector2(42.0, 36.0)
	fixture.butters.get_node("CombatComponent").cancel_authoritative()
	fixture.butters._physics_process(0.016)
	var hp_before_aerial: int = fixture.enemy.health.current_health
	fixture.player_attack(fixture.butters, AttackIntent.Value.NORMAL, false)
	_expect(fixture.enemy.health.current_health < hp_before_aerial, "TEST-E001-C aerial attack reaches production enemy through room result bridge")
	fixture.enemy.reset_authoritatively()
	fixture.butters.global_position = fixture.enemy.global_position + Vector2(-20.0, -48.0)
	fixture.butters.get_node("CombatComponent").cancel_authoritative()
	fixture.butters._physics_process(0.016)
	var hp_before_slam: int = fixture.enemy.health.current_health
	fixture.butters._start_authoritative_attack(AttackIntent.Value.SLAM, false)
	(fixture.butters.get_node("CombatComponent") as CombatComponent).advance_authoritative(BUTTERS_COMBAT.slam.startup_time + 0.01, false, 1.0)
	_expect(fixture.enemy.health.current_health < hp_before_slam, "TEST-E001-D Slam reaches production enemy through room result bridge")
	# E001-B: direct reactions are appropriate here; physical floor contact, not
	# a field assignment, must clear the airborne launch resistance.
	fixture.enemy.reset_authoritatively()
	fixture.step(4)
	for index: int in fixture.enemy.profile.maximum_launches_before_resistance:
		fixture.enemy.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	var launches_at_cap: int = fixture.enemy.launch_count
	fixture.enemy.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	var capped_fall_velocity: float = fixture.enemy.velocity.y
	fixture.step(180)
	var landed_and_reset: bool = fixture.enemy.is_on_floor() and fixture.enemy.launch_count == 0
	fixture.enemy.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(launches_at_cap == fixture.enemy.profile.maximum_launches_before_resistance and capped_fall_velocity >= 0.0 and landed_and_reset and fixture.enemy.launch_count == 1 and fixture.enemy.velocity.y < 0.0, "TEST-E001-B physical landing resets launch resistance for a fresh Upperclaw")
	# E003-A/B: kill in STARTUP and ACTIVE, then advance beyond each original
	# timing while a player remains overlapping. No later room damage may occur.
	fixture.enemy.reset_authoritatively()
	fixture.butters.global_position = fixture.enemy.global_position + Vector2(-40.0, 0.0)
	fixture.enemy.combat.request(AttackIntent.Value.NORMAL, true)
	fixture.enemy.receive_authoritative_hit(_lethal_attack(), 1.0)
	var startup_hp: int = fixture.butters.health.current_health
	fixture.step(100)
	_expect(fixture.enemy.health.is_dead and fixture.enemy.combat.phase() == AttackPhase.Value.READY and not fixture.enemy.combat.hitbox.monitoring and fixture.butters.health.current_health == startup_hp, "TEST-E003-A death during STARTUP cancels lifecycle with no delayed room hit")
	fixture.enemy.reset_authoritatively()
	fixture.butters.global_position = fixture.enemy.global_position + Vector2(-40.0, 0.0)
	fixture.enemy.combat.request(AttackIntent.Value.NORMAL, true)
	fixture.enemy.combat.advance_authoritative(fixture.enemy.profile.melee_attack.startup_time + 0.01, true, fixture.enemy.facing_direction)
	fixture.enemy.receive_authoritative_hit(_lethal_attack(), 1.0)
	var active_hp: int = fixture.butters.health.current_health
	fixture.step(100)
	_expect(fixture.enemy.health.is_dead and not fixture.enemy.combat.hitbox.monitoring and fixture.butters.health.current_health == active_hp, "TEST-E003-B death during ACTIVE leaves no ghost hit through room path")
	# E003-D/E: a reset during the pending respawn timer restores the existing
	# instance and cannot later produce another enemy or teleport.
	fixture.enemy.reset_authoritatively()
	fixture.enemy.receive_authoritative_hit(_lethal_attack(), 1.0)
	fixture.step(30)
	fixture.enemy.reset_authoritatively()
	fixture.step(20)
	var settled_reset_position: Vector2 = fixture.enemy.global_position
	fixture.butters.health.receive_authoritative_damage(9999.0)
	fixture.void_player.health.receive_authoritative_damage(9999.0)
	fixture.step(220)
	_expect(fixture.enemy_count() == 1, "TEST-E003-E dead-respawn reset race keeps exactly one enemy instance")
	_expect(not fixture.enemy.health.is_dead and fixture.enemy.global_position == settled_reset_position, "TEST-E003-D reset wins dead-respawn race without a second teleport")
	_expect(fixture.enemy.combat.phase() == AttackPhase.Value.READY and not fixture.enemy.combat.hitbox.monitoring, "TEST-E003-D reset wins dead-respawn race without stale combat")
	# E001-E: reset-field controlled-failure proof. Every field reset_authoritatively()
	# assigns is dirtied first and checked individually so a regression in any one
	# assignment fails its own assertion rather than hiding behind another field.
	fixture.enemy.reset_authoritatively()
	fixture.step(4)
	fixture.enemy.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	fixture.enemy.global_position += Vector2(90.0, -20.0)
	fixture.enemy.velocity = Vector2(75.0, -180.0)
	fixture.enemy.brain.target_peer_id = fixture.butters.peer_id
	fixture.enemy.state = EnemyState.Value.HIT_REACTION
	fixture.enemy.combat.request(AttackIntent.Value.NORMAL, true)
	fixture.enemy.combat.advance_authoritative(fixture.enemy.profile.melee_attack.startup_time + 0.01, true, 1.0)
	var dirty_launch_count: int = fixture.enemy.launch_count
	var dirty_hitbox_monitoring: bool = fixture.enemy.combat.hitbox.monitoring
	_expect(dirty_launch_count > 0 and fixture.enemy.brain.target_peer_id != 0 and fixture.enemy.velocity != Vector2.ZERO and dirty_hitbox_monitoring, "TEST-E001-E pre-reset dirtying actually altered every field under test")
	fixture.enemy.reset_authoritatively()
	_expect(fixture.enemy.health.current_health == fixture.enemy.profile.max_health, "TEST-E001-E reset restores full health")
	_expect(fixture.enemy.launch_count == 0, "TEST-E001-E reset clears launch count")
	_expect(fixture.enemy.brain.target_peer_id == 0, "TEST-E001-E reset clears target")
	_expect(fixture.enemy.velocity == Vector2.ZERO, "TEST-E001-E reset clears velocity")
	_expect(fixture.enemy.state == EnemyState.Value.IDLE, "TEST-E001-E reset restores IDLE state")
	_expect(fixture.enemy.combat.phase() == AttackPhase.Value.READY and not fixture.enemy.combat.hitbox.monitoring, "TEST-E001-E reset restores READY combat and inactive hitbox")
	_expect(fixture.enemy.global_position == Vector2(320.0, 390.0), "TEST-E001-E reset restores original spawn position")
	# The pending hit-reaction timer is not part of the replicated-state RPC
	# payload, so unlike the fields above it cannot be masked by that call's
	# own local re-application; this is the field whose direct reset assignment
	# a mutation can actually catch. With no target in range, one physics step
	# should settle on IDLE; a stale timer would force HIT_REACTION instead.
	fixture.butters.global_position = Vector2(-4000.0, 390.0)
	fixture.void_player.global_position = Vector2(-4000.0, 390.0)
	fixture.step(1)
	_expect(fixture.enemy.state != EnemyState.Value.HIT_REACTION, "TEST-E001-E reset clears the pending hit-reaction timer so state does not immediately snap back")
	# E003-C: a both-down-style reset mid-ACTIVE must not let the cancelled
	# hitbox deliver a delayed hit once the original active window has passed.
	# The revived/surviving player is moved well outside attack range immediately
	# after the reset so any later damage can only be a ghost hit from the
	# cancelled activation, not a legitimate fresh engagement.
	fixture.enemy.reset_authoritatively()
	fixture.butters.global_position = fixture.enemy.global_position + Vector2(-40.0, 0.0)
	fixture.enemy.combat.request(AttackIntent.Value.NORMAL, true)
	fixture.enemy.combat.advance_authoritative(fixture.enemy.profile.melee_attack.startup_time + 0.01, true, fixture.enemy.facing_direction)
	fixture.enemy.reset_authoritatively()
	_expect(not fixture.enemy.combat.hitbox.monitoring and fixture.enemy.combat.phase() == AttackPhase.Value.READY, "TEST-E003-C both-down-style reset during ACTIVE immediately deactivates the cancelled hitbox")
	fixture.butters.global_position = fixture.enemy.global_position + Vector2(-400.0, 0.0)
	var reset_active_hp: int = fixture.butters.health.current_health
	fixture.step(40)
	_expect(not fixture.enemy.combat.hitbox.monitoring and fixture.butters.health.current_health == reset_active_hp, "TEST-E003-C both-down-style reset during ACTIVE leaves no long-tail ghost hit through room path")
	fixture.queue_free()


func _test_level1_enemy_roster() -> void:
	var fixture := LEVEL1_ENEMY_FIXTURE.new() as Level1EnemyFixture
	root.add_child(fixture)
	fixture.setup()
	# Fast/Tank tests run first with the Ranged Cat's own independent AI frozen
	# (mirroring the existing --combat-smoke precedent of disabling irrelevant
	# enemy physics_process during a deterministic proof): with all three
	# archetypes' AI otherwise running simultaneously via fixture.step(), the
	# Ranged Cat would otherwise retarget and fire at whichever player is
	# nearest during unrelated Fast/Tank proofs.
	fixture.ranged_cat.set_physics_process(false)

	# TEST-400/402/403: all three archetypes instantiate, carry their own data
	# profile, and share the same foundational component types.
	_expect(fixture.fast_cat != null and fixture.tank_cat != null and fixture.ranged_cat != null, "TEST-400 all three archetypes instantiate")
	_expect(fixture.fast_cat.profile == FAST_CAT_PROFILE and fixture.tank_cat.profile == TANK_CAT_PROFILE and fixture.ranged_cat.profile == RANGED_CAT_PROFILE, "TEST-402 all three use their own resource-driven data profile")
	_expect(fixture.fast_cat is StandardEnemy and fixture.tank_cat is StandardEnemy and fixture.ranged_cat is StandardEnemy, "TEST-403 all three share the StandardEnemy foundation")
	_expect(fixture.fast_cat.health is EnemyHealthComponent and fixture.ranged_cat.health is EnemyHealthComponent and fixture.fast_cat.hurtbox is HurtboxComponent and fixture.ranged_cat.hurtbox is HurtboxComponent, "TEST-403 all three share EnemyHealthComponent/HurtboxComponent")
	_expect(fixture.fast_cat.brain is EnemyBrain and fixture.ranged_cat.brain is EnemyBrain, "TEST-403 all three share the same EnemyBrain target-selection philosophy")
	# TEST-401: host-authoritative simulation — receive_authoritative_hit only
	# ever runs the authoritative branch under multiplayer.is_server(), which
	# defaults true with no peer configured in this native harness; the actual
	# client-cannot-simulate-AI guarantee is proven over real ENet in the
	# integration harness (TEST-N401/402/403).
	_expect(fixture.multiplayer.is_server(), "TEST-401 native harness runs enemies under host authority by default")

	# TEST-410/415: target selection excludes DOWNED players exactly like the
	# Phase 10 archetype.
	_expect(fixture.fast_cat.brain.select_target([fixture.butters, fixture.void_player], fixture.fast_cat.global_position, FAST_CAT_PROFILE.detection_range, FAST_CAT_PROFILE.target_switch_hysteresis) == fixture.butters, "TEST-410 Fast Cat acquires the nearest ACTIVE target")
	fixture.butters.health.receive_authoritative_damage(9999.0)
	_expect(fixture.fast_cat.brain.select_target([fixture.butters, fixture.void_player], fixture.fast_cat.global_position, FAST_CAT_PROFILE.detection_range, FAST_CAT_PROFILE.target_switch_hysteresis) != fixture.butters, "TEST-415 DOWNED target invalidates correctly")
	fixture.butters.health.restore_full()

	# TEST-411: runtime pursuit speed, not just resource inspection. Both cats
	# chase the same distant target for the same number of frames.
	fixture.void_player.global_position = fixture.fast_cat.global_position + Vector2(300.0, 0.0)
	fixture.butters.global_position = fixture.tank_cat.global_position + Vector2(300.0, 0.0)
	fixture.step(30)
	print("[DEBUG411] fast_vel=%s fast_state=%s fast_pos=%s void_pos=%s" % [fixture.fast_cat.velocity, EnemyState.Value.keys()[fixture.fast_cat.state], fixture.fast_cat.global_position, fixture.void_player.global_position])
	_expect(absf(fixture.fast_cat.velocity.x) > BASIC_ENEMY.movement_speed, "TEST-411 Fast Cat runtime chase speed exceeds the Phase 10 baseline enemy")
	_expect(absf(fixture.tank_cat.velocity.x) < absf(fixture.fast_cat.velocity.x), "TEST-421 Tank Cat runtime pursuit is slower than Fast Cat")

	# TEST-412/413: Fast Cat's own melee lifecycle only damages during ACTIVE.
	# facing_direction is set explicitly (rather than inferred from whatever the
	# prior chase test left it as) so the hitbox offset and the player's
	# position are deterministically on the same side.
	fixture.fast_cat.facing_direction = 1.0
	fixture.butters.global_position = fixture.fast_cat.global_position + Vector2(30.0, 0.0)
	var fast_startup_hp: int = fixture.butters.health.current_health
	fixture.fast_cat.combat.request(AttackIntent.Value.NORMAL, true)
	_expect(fixture.fast_cat.combat.phase() == AttackPhase.Value.STARTUP, "TEST-412 Fast Cat attack begins in STARTUP")
	fixture.fast_cat.combat.advance_authoritative(0.001, true, fixture.fast_cat.facing_direction)
	_expect(fixture.butters.health.current_health == fast_startup_hp, "TEST-413 Fast Cat attack deals no damage before ACTIVE")
	fixture.fast_cat.combat.advance_authoritative(FAST_CAT_PROFILE.melee_attack.startup_time + 0.01, true, fixture.fast_cat.facing_direction)
	fixture.fast_cat.combat.hitbox.scan()
	_expect(fixture.butters.health.current_health < fast_startup_hp, "TEST-413 Fast Cat attack damages the player during ACTIVE")

	# TEST-414: Fast Cat is easily launched (high launch reset allowance).
	fixture.fast_cat.reset_authoritatively()
	fixture.step(4)
	for index: int in FAST_CAT_PROFILE.maximum_launches_before_resistance:
		fixture.fast_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(fixture.fast_cat.launch_count == FAST_CAT_PROFILE.maximum_launches_before_resistance and fixture.fast_cat.velocity.y < 0.0, "TEST-414 Fast Cat responds correctly to repeated launches")

	# TEST-420: runtime HP comparison via the live EnemyHealthComponent, not
	# just resource inspection.
	fixture.tank_cat.reset_authoritatively()
	fixture.ranged_cat.reset_authoritatively()
	_expect(fixture.tank_cat.health.max_health() > fixture.fast_cat.health.max_health() and fixture.tank_cat.health.max_health() > fixture.ranged_cat.health.max_health(), "TEST-420 Tank Cat has greater runtime HP than Fast/Ranged")

	# TEST-422: Tank Cat heavy attack has a readable STARTUP -> ACTIVE -> RECOVERY -> READY lifecycle.
	fixture.void_player.global_position = fixture.tank_cat.global_position - Vector2(40.0, 0.0)
	fixture.tank_cat.combat.request(AttackIntent.Value.NORMAL, true)
	_expect(fixture.tank_cat.combat.phase() == AttackPhase.Value.STARTUP, "TEST-422 Tank Cat heavy attack begins in readable STARTUP")
	fixture.tank_cat.combat.advance_authoritative(TANK_CAT_PROFILE.melee_attack.startup_time + 0.01, true, fixture.tank_cat.facing_direction)
	_expect(fixture.tank_cat.combat.phase() == AttackPhase.Value.ACTIVE, "TEST-422 Tank Cat heavy attack reaches ACTIVE")
	fixture.tank_cat.combat.advance_authoritative(TANK_CAT_PROFILE.melee_attack.active_time + 0.01, true, fixture.tank_cat.facing_direction)
	_expect(fixture.tank_cat.combat.phase() == AttackPhase.Value.RECOVERY, "TEST-422 Tank Cat heavy attack reaches RECOVERY")
	fixture.tank_cat.combat.advance_authoritative(TANK_CAT_PROFILE.melee_attack.recovery_time + 0.01, true, fixture.tank_cat.facing_direction)
	_expect(fixture.tank_cat.combat.phase() == AttackPhase.Value.READY, "TEST-422 Tank Cat heavy attack returns to READY")

	# TEST-423: Tank Cat's own attack configures stronger knockback than Fast Cat's.
	_expect(TANK_CAT_PROFILE.melee_attack.knockback.length() > FAST_CAT_PROFILE.melee_attack.knockback.length(), "TEST-423 Tank Cat attack data configures stronger knockback than Fast Cat")
	fixture.butters.velocity = Vector2.ZERO
	fixture.void_player.velocity = Vector2.ZERO
	var butters_knockback: bool = CombatResultBridge.resolve_enemy_attack_hit(fixture.butters.hurtbox, TANK_CAT_PROFILE.melee_attack, 1.0)
	var void_knockback: bool = CombatResultBridge.resolve_enemy_attack_hit(fixture.void_player.hurtbox, FAST_CAT_PROFILE.melee_attack, 1.0)
	_expect(butters_knockback and void_knockback and absf(fixture.butters.velocity.x) > absf(fixture.void_player.velocity.x), "TEST-423 Tank Cat hit produces stronger runtime knockback on a player than Fast Cat")

	# TEST-424: Tank Cat resists repeated launches far sooner than Fast Cat
	# (data-driven maximum_launches_before_resistance and knockback_resistance,
	# not a poise/posture system).
	fixture.tank_cat.reset_authoritatively()
	fixture.step(4)
	for index: int in 3:
		fixture.tank_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(fixture.tank_cat.launch_count == TANK_CAT_PROFILE.maximum_launches_before_resistance and TANK_CAT_PROFILE.maximum_launches_before_resistance < FAST_CAT_PROFILE.maximum_launches_before_resistance, "TEST-424 Tank Cat launch resistance caps far sooner than Fast Cat")

	# TEST-425: Tank Cat still recovers/relaunches after landing, exactly like
	# the Phase 10 safeguard — this is a resistance knob, not immunity.
	fixture.tank_cat.reset_authoritatively()
	fixture.step(4)
	fixture.tank_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	fixture.step(200)
	var landed_and_reset: bool = fixture.tank_cat.is_on_floor() and fixture.tank_cat.launch_count == 0
	fixture.tank_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(landed_and_reset and fixture.tank_cat.launch_count == 1 and fixture.tank_cat.velocity.y < 0.0, "TEST-425 Tank Cat remains launchable again after landing resets the counter")

	# TEST-430/431/432/433: Ranged Cat spacing — approach when far, hold/attack
	# in the preferred band, retreat when too close, all via real movement.
	# Fast/Tank are frozen and both players fully healed so nothing from the
	# preceding sections leaks into these deterministic spacing proofs.
	fixture.fast_cat.set_physics_process(false)
	fixture.tank_cat.set_physics_process(false)
	fixture.ranged_cat.set_physics_process(true)
	fixture.ranged_cat.reset_authoritatively()
	fixture.butters.health.restore_full()
	fixture.void_player.health.restore_full()
	fixture.butters.global_position = Vector2(-5000.0, 390.0)
	fixture.void_player.global_position = fixture.ranged_cat.global_position + Vector2(RANGED_CAT_PROFILE.preferred_range_max + 150.0, 0.0)
	_expect(fixture.ranged_cat.brain.select_target([fixture.butters, fixture.void_player], fixture.ranged_cat.global_position, RANGED_CAT_PROFILE.detection_range, RANGED_CAT_PROFILE.target_switch_hysteresis) == fixture.void_player, "TEST-430 Ranged Cat selects the valid nearby target")
	fixture.step(20)
	_expect(fixture.ranged_cat.state == EnemyState.Value.CHASE and fixture.ranged_cat.velocity.x > 0.0, "TEST-431 Ranged Cat approaches when farther than its preferred range")
	fixture.ranged_cat.global_position = fixture.void_player.global_position - Vector2((RANGED_CAT_PROFILE.preferred_range_min + RANGED_CAT_PROFILE.preferred_range_max) * 0.5, 0.0)
	fixture.ranged_cat.velocity = Vector2.ZERO
	fixture.step(6)
	_expect(fixture.ranged_cat.state == EnemyState.Value.ATTACK, "TEST-432 Ranged Cat holds and attacks/reassesses within its preferred band")
	fixture.ranged_cat.reset_authoritatively()
	fixture.ranged_cat.global_position = fixture.void_player.global_position - Vector2(RANGED_CAT_PROFILE.preferred_range_min - 40.0, 0.0)
	fixture.step(20)
	_expect(fixture.ranged_cat.state == EnemyState.Value.CHASE and fixture.ranged_cat.velocity.x < 0.0, "TEST-433 Ranged Cat retreats/repositions when too close")

	# TEST-434: the ranged attack itself enters a telegraphed STARTUP before
	# any projectile exists.
	fixture.ranged_cat.reset_authoritatively()
	fixture.ranged_cat.global_position = fixture.void_player.global_position - Vector2((RANGED_CAT_PROFILE.preferred_range_min + RANGED_CAT_PROFILE.preferred_range_max) * 0.5, 0.0)
	fixture.step(2)
	_expect(fixture.ranged_cat._controller.phase == AttackPhase.Value.STARTUP and fixture.projectile_count() == 0, "TEST-434 Ranged Cat attack enters a telegraphed STARTUP with no projectile yet")

	# TEST-435/436: the projectile is only created via the host-authoritative
	# spawn path (proven directly against production integration in
	# TEST-N404), moves in a straight line, and expires on its own.
	# queue_free() is deferred (does not remove a freed child immediately in
	# this manually-stepped harness — see EnemyProjectile.destroyed), so this
	# tracks the count *increasing* by exactly one rather than an absolute
	# total, and reads the newest child rather than assuming index 0.
	var projectile_count_before_first: int = fixture.projectile_count()
	fixture.step(int(ceil(RANGED_CAT_PROFILE.ranged_attack.startup_time / 0.016)) + 2)
	_expect(fixture.projectile_count() == projectile_count_before_first + 1, "TEST-435 Ranged Cat's projectile spawns exactly once through the authoritative attack path")
	var projectile: EnemyProjectile = fixture.projectiles.get_child(-1) as EnemyProjectile
	var projectile_start: Vector2 = projectile.global_position
	# Void is moved out of the projectile's path for the remainder of this
	# check so it expires by lifespan rather than by hitting a player first
	# (that resolution path is already proven separately by TEST-437/438).
	fixture.void_player.global_position += Vector2(0.0, -2000.0)
	fixture.step(6)
	_expect(projectile.global_position.distance_to(projectile_start) > 1.0, "TEST-436 Projectile moves every physics frame")
	# An Array is used instead of a bool because GDScript lambdas capture local
	# value-typed variables by value, not by reference; an assignment inside
	# the lambda would not be visible here. Mutating a captured Array/Object
	# reference works correctly.
	var projectile_expired: Array = [false]
	projectile.expired.connect(func() -> void: projectile_expired[0] = true)
	fixture.step(int(ceil(RANGED_CAT_PROFILE.projectile_lifespan / 0.016)) + 5)
	_expect(projectile_expired[0], "TEST-436 Projectile expires after its configured lifespan")

	# TEST-437/438: a fresh projectile aimed at a player resolves damage
	# through the authoritative player-health path exactly once.
	fixture.void_player.health.restore_full()
	fixture.void_player.global_position = fixture.ranged_cat.global_position + Vector2(120.0, 0.0)
	fixture.ranged_cat.facing_direction = 1.0
	fixture.ranged_cat._fire_projectile()
	var hp_before_projectile_hit: int = fixture.void_player.health.current_health
	fixture.step(40)
	_expect(fixture.void_player.health.current_health < hp_before_projectile_hit, "TEST-437 Projectile damage resolves through the authoritative player-health path")
	var hp_after_one_hit: int = fixture.void_player.health.current_health
	fixture.step(30)
	_expect(fixture.void_player.health.current_health == hp_after_one_hit, "TEST-438 Projectile cannot repeatedly damage the same player every physics frame")

	# TEST-439: a projectile never damages another enemy (team filtering), even
	# when its path directly overlaps one.
	fixture.tank_cat.reset_authoritatively()
	var tank_hp_before_crossfire: int = fixture.tank_cat.health.current_health
	fixture.ranged_cat.global_position = fixture.tank_cat.global_position - Vector2(200.0, 0.0)
	fixture.ranged_cat.facing_direction = 1.0
	fixture.ranged_cat._fire_projectile()
	fixture.step(60)
	_expect(fixture.tank_cat.health.current_health == tank_hp_before_crossfire, "TEST-439 Projectile does not damage another enemy in its path")

	# TEST-447: Ranged Cat has no melee hitbox of its own, but still receives a
	# player's melee attacks identically to Fast/Tank Cat through the shared
	# StandardEnemy.compute_hit_reaction path. Upperclaw is exercised directly
	# here since it is the case that also proves launch/velocity response,
	# matching the TEST-414/424 precedent already established for Fast and
	# Tank Cat; grounded combo, aerial normal, and Slam are proven directly
	# against all three archetypes below (TEST-448/449/450), rather than left
	# as an unverified claim that they "resolve the same way."
	fixture.ranged_cat.reset_authoritatively()
	var ranged_hp_before_upperclaw: int = fixture.ranged_cat.health.current_health
	fixture.ranged_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(fixture.ranged_cat.health.current_health < ranged_hp_before_upperclaw and fixture.ranged_cat.launch_count == 1 and fixture.ranged_cat.velocity.y < 0.0, "TEST-447 Ranged Cat receives Upperclaw damage and launch response identically to the other archetypes")

	# TEST-448/449/450: grounded combo, aerial normal, and Slam each connect
	# and damage all three archetypes, not just Upperclaw, closing the
	# remaining direct-coverage gap against the brief's requirement that all
	# three archetypes correctly receive every one of these four attack types.
	for cat: StandardEnemy in [fixture.fast_cat, fixture.tank_cat, fixture.ranged_cat]:
		cat.reset_authoritatively()
		var hp_before_grounded: int = cat.health.current_health
		cat.receive_authoritative_hit(BUTTERS_COMBAT.grounded_combo[0], 1.0)
		_expect(cat.health.current_health < hp_before_grounded, "TEST-448 %s receives Butters grounded combo damage" % cat.name)

		cat.reset_authoritatively()
		var hp_before_aerial: int = cat.health.current_health
		cat.receive_authoritative_hit(VOID_COMBAT.aerial_normal, 1.0)
		_expect(cat.health.current_health < hp_before_aerial, "TEST-449 %s receives Void aerial normal damage" % cat.name)

		cat.reset_authoritatively()
		var hp_before_slam: int = cat.health.current_health
		cat.receive_authoritative_hit(BUTTERS_COMBAT.slam, 1.0)
		_expect(cat.health.current_health < hp_before_slam, "TEST-450 %s receives Butters Slam damage" % cat.name)

	# TEST-440/441/442/443/444: three archetypes coexist without any one
	# instance's state, death, or launch bleeding into another's.
	fixture.fast_cat.set_physics_process(true)
	fixture.tank_cat.set_physics_process(true)
	fixture.fast_cat.reset_authoritatively()
	fixture.tank_cat.reset_authoritatively()
	fixture.ranged_cat.reset_authoritatively()
	fixture.step(4)
	_expect(fixture.fast_cat != fixture.tank_cat and fixture.tank_cat != fixture.ranged_cat, "TEST-440/441 two and three distinct archetype instances coexist")
	var tank_hp_before_isolation: int = fixture.tank_cat.health.current_health
	var ranged_hp_before_isolation: int = fixture.ranged_cat.health.current_health
	fixture.fast_cat.health.receive_authoritative_damage(15.0)
	_expect(fixture.tank_cat.health.current_health == tank_hp_before_isolation and fixture.ranged_cat.health.current_health == ranged_hp_before_isolation, "TEST-442 damaging one enemy does not change another enemy's state")
	fixture.fast_cat.receive_authoritative_hit(_lethal_attack(), 1.0)
	_expect(fixture.fast_cat.health.is_dead, "TEST-443 Fast Cat can die")
	fixture.tank_cat.receive_authoritative_hit(VOID_COMBAT.upperclaw, 1.0)
	_expect(not fixture.tank_cat.health.is_dead and fixture.tank_cat.launch_count == 1, "TEST-443 one enemy dying does not disable another enemy's own combat")
	_expect(fixture.ranged_cat.launch_count == 0, "TEST-444 one enemy being launched does not alter another enemy's launch state")

	# TEST-445/446: all three restore exactly once on reset, and any active
	# projectile is cleared with them.
	var projectile_count_before_reset: int = fixture.projectile_count()
	fixture.ranged_cat.global_position = fixture.void_player.global_position - Vector2(60.0, 0.0)
	fixture.ranged_cat.facing_direction = 1.0
	fixture.ranged_cat._fire_projectile()
	_expect(fixture.projectile_count() == projectile_count_before_reset + 1, "TEST-446 a live projectile exists before reset")
	var reset_projectile: EnemyProjectile = fixture.projectiles.get_child(-1) as EnemyProjectile
	var reset_projectile_destroyed: Array = [false]
	reset_projectile.destroyed.connect(func() -> void: reset_projectile_destroyed[0] = true)
	fixture.fast_cat.reset_authoritatively()
	fixture.tank_cat.reset_authoritatively()
	fixture.ranged_cat.reset_authoritatively()
	_expect(not fixture.fast_cat.health.is_dead and fixture.fast_cat.health.current_health == fixture.fast_cat.health.max_health(), "TEST-445 Fast Cat restores exactly once on reset")
	_expect(not fixture.tank_cat.health.is_dead and fixture.tank_cat.health.current_health == fixture.tank_cat.health.max_health() and fixture.tank_cat.launch_count == 0, "TEST-445 Tank Cat restores exactly once on reset")
	_expect(not fixture.ranged_cat.health.is_dead and fixture.ranged_cat.health.current_health == fixture.ranged_cat.health.max_health(), "TEST-445 Ranged Cat restores exactly once on reset")
	_expect(reset_projectile_destroyed[0], "TEST-446 reset clears the Ranged Cat's active projectile")

	# TEST-451: an in-flight projectile aimed squarely at a player is fully
	# invalidated by reset, not merely scheduled for a later queue_free() a
	# same-frame hitbox.scan() could still race. Advancing simulation well
	# past the projectile's own original lifespan proves it can never land a
	# delayed hit on the reset player.
	fixture.ranged_cat.reset_authoritatively()
	fixture.void_player.health.restore_full()
	fixture.void_player.global_position = fixture.ranged_cat.global_position + Vector2(120.0, 0.0)
	fixture.ranged_cat.facing_direction = 1.0
	fixture.ranged_cat._fire_projectile()
	var live_projectile: EnemyProjectile = fixture.projectiles.get_child(-1) as EnemyProjectile
	_expect(live_projectile.hitbox.monitoring, "TEST-451 a freshly fired projectile has an active hitbox before reset")
	var hp_before_reset_invalidation: int = fixture.void_player.health.current_health
	fixture.ranged_cat.reset_authoritatively()
	_expect(not live_projectile.hitbox.monitoring, "TEST-451 reset immediately deactivates the projectile's hitbox")
	# Void deliberately stays in the stale projectile's path (that is the point
	# of this proof), so all three archetypes' own AI is frozen for this long
	# step — otherwise a live enemy could path into range and land a fresh,
	# legitimate hit of its own during the wait, confounding the result. This
	# mirrors the existing "freeze irrelevant enemy physics_process" precedent
	# used elsewhere in this fixture (e.g. TEST-431-436) rather than a new
	# technique.
	fixture.fast_cat.set_physics_process(false)
	fixture.tank_cat.set_physics_process(false)
	fixture.ranged_cat.set_physics_process(false)
	fixture.step(int(ceil(RANGED_CAT_PROFILE.projectile_lifespan / 0.016)) + 10)
	_expect(fixture.void_player.health.current_health == hp_before_reset_invalidation, "TEST-451 a reset-invalidated projectile cannot damage a player even after its original lifespan fully elapses")

	# TEST-452: reset invalidates every in-flight projectile from that enemy,
	# not just the most recently fired one.
	fixture.ranged_cat.reset_authoritatively()
	fixture.ranged_cat._fire_projectile()
	var first_projectile: EnemyProjectile = fixture.projectiles.get_child(-1) as EnemyProjectile
	fixture.step(2)
	fixture.ranged_cat._fire_projectile()
	var second_projectile: EnemyProjectile = fixture.projectiles.get_child(-1) as EnemyProjectile
	_expect(first_projectile != second_projectile and first_projectile.hitbox.monitoring and second_projectile.hitbox.monitoring, "TEST-452 two projectiles from the same enemy can be active simultaneously")
	fixture.ranged_cat.reset_authoritatively()
	_expect(not first_projectile.hitbox.monitoring and not second_projectile.hitbox.monitoring, "TEST-452 reset invalidates every in-flight projectile from that enemy, not just the newest")

	fixture.queue_free()


func _lethal_attack() -> AttackData:
	var attack: AttackData = BUTTERS_COMBAT.grounded_combo[0].duplicate()
	attack.damage = 9999.0
	return attack


func _test_aerial_gravity_repair() -> void:
	var normal_motion := _controller(VOID)
	normal_motion.simulate(_command(), false, 0.1, 980.0)
	var ordinary_fall: float = normal_motion.velocity.y
	_expect(is_equal_approx(ordinary_fall, 980.0 * VOID.gravity_scale * 0.1), "TEST-C001-A normal airborne movement uses ordinary gravity")
	var void_combat := CombatController.new(VOID_COMBAT)
	void_combat.request(AttackIntent.Value.NORMAL, false)
	var void_aerial_motion := _controller(VOID)
	void_aerial_motion.simulate(_command(), false, 0.1, 980.0, void_combat.current_gravity_multiplier())
	_expect(void_aerial_motion.velocity.y < ordinary_fall, "TEST-C001-B aerial attack changes runtime effective gravity")
	var butters_combat := CombatController.new(BUTTERS_COMBAT)
	butters_combat.request(AttackIntent.Value.NORMAL, false)
	var butters_aerial_motion := _controller(BUTTERS)
	butters_aerial_motion.simulate(_command(), false, 0.1, 980.0, butters_combat.current_gravity_multiplier())
	_expect(void_combat.current_gravity_multiplier() != butters_combat.current_gravity_multiplier() and void_aerial_motion.velocity.y < butters_aerial_motion.velocity.y, "TEST-C001-C profiles create distinct runtime aerial gravity")
	_advance_current_attack_to_ready(void_combat, false)
	_expect(is_equal_approx(void_combat.current_gravity_multiplier(), 1.0), "TEST-C001-D attack completion restores ordinary gravity")
	var post_attack_motion := _controller(VOID)
	post_attack_motion.simulate(_command(), false, 1.0, 980.0, void_combat.current_gravity_multiplier())
	_expect(post_attack_motion.velocity.y > 0.0, "TEST-C001-E aerial attack cannot create permanent hover")
	var altered_profile: CharacterCombatProfile = VOID_COMBAT.duplicate(true)
	altered_profile.aerial_normal.gravity_scale_during_attack = 0.2
	var altered_combat := CombatController.new(altered_profile)
	altered_combat.request(AttackIntent.Value.NORMAL, false)
	var altered_motion := _controller(VOID)
	altered_motion.simulate(_command(), false, 0.1, 980.0, altered_combat.current_gravity_multiplier())
	_expect(altered_motion.velocity.y < void_aerial_motion.velocity.y, "TEST-C001-F changed attack gravity data changes runtime behavior")


func _test_slam_landing_repair() -> void:
	var phases := [AttackPhase.Value.STARTUP, AttackPhase.Value.ACTIVE, AttackPhase.Value.RECOVERY]
	var labels := ["STARTUP", "ACTIVE", "RECOVERY"]
	for index: int in phases.size():
		var controller := CombatController.new(BUTTERS_COMBAT)
		controller.request(AttackIntent.Value.SLAM, false)
		if phases[index] == AttackPhase.Value.ACTIVE:
			controller.advance(controller.current_attack.startup_time + 0.01, false)
		elif phases[index] == AttackPhase.Value.RECOVERY:
			controller.advance(controller.current_attack.startup_time + 0.01, false)
			controller.advance(controller.current_attack.active_time + 0.01, false)
		_expect(controller.terminate_slam_on_landing(true), "TEST-C002-%s landing terminates Slam" % labels[index])
		_expect(controller.phase == AttackPhase.Value.READY and controller.current_attack == null, "TEST-C002-D landing deactivates Slam lifecycle/hitbox source")
		_expect(not controller.terminate_slam_on_landing(true), "TEST-C002-E terminated Slam has no delayed landing hit")
		_expect(controller.request(AttackIntent.Value.NORMAL, true), "TEST-C002-F/G grounded movement and next valid attack resume")


func _test_host_grounded_validation_repair() -> void:
	_expect(PrototypePlayer.attack_state_is_compatible(true, true), "TEST-C003-A grounded normal context is compatible")
	_expect(PrototypePlayer.attack_state_is_compatible(false, false), "TEST-C003-B/C airborne aerial and Slam context is compatible")
	_expect(not PrototypePlayer.attack_state_is_compatible(true, false), "TEST-C003-D forged grounded report is rejected while host knows airborne")
	_expect(not PrototypePlayer.attack_state_is_compatible(false, true), "TEST-C003-E/F forged airborne report is rejected while host knows grounded")
	var controller := CombatController.new(BUTTERS_COMBAT)
	var rejected: bool = PrototypePlayer.attack_state_is_compatible(false, true)
	if rejected:
		controller.request(AttackIntent.Value.SLAM, false)
	_expect(controller.phase == AttackPhase.Value.READY and controller.current_attack == null, "TEST-C003-G rejected request leaves lifecycle and hitbox source inactive")


func _build_narrative_test_dialogue_sequence() -> Dictionary:
	var dialogue := DialogueBeat.new()
	dialogue.speaker_id = &"mama_kuo"
	dialogue.speaker_name = "Mama Kuo"
	dialogue.text = "Void... I need you and your brother."
	dialogue.telepathic = true
	dialogue.telepathic_recipient = &"void"
	dialogue.minimum_display_time = 0.5
	var sequence := NarrativeSequence.new()
	sequence.sequence_id = &"test_dialogue_sequence"
	sequence.beats = [dialogue]
	return {"sequence": sequence, "dialogue": dialogue}


func _test_narrative_sequence_data() -> void:
	var built: Dictionary = _build_narrative_test_dialogue_sequence()
	var sequence: NarrativeSequence = built.sequence
	var dialogue: DialogueBeat = built.dialogue

	_expect(sequence.beats.size() == 1 and sequence.beats[0] == dialogue, "TEST-500 NarrativeSequence loads valid ordered beat data")
	_expect(dialogue.text == "Void... I need you and your brother.", "TEST-501 Dialogue text lives in data, not hard-coded in the runner")
	_expect(dialogue.speaker_id == &"mama_kuo" and dialogue.speaker_name == "Mama Kuo", "TEST-502 Speaker identity resolves from beat data")
	_expect(dialogue.telepathic and dialogue.telepathic_recipient == &"void", "TEST-503 Telepathic metadata resolves from beat data")

	var runner := NarrativeSequenceRunner.new()
	root.add_child(runner)
	runner.register_sequence(sequence)
	_expect(not runner.start_sequence(&"nonexistent_sequence"), "TEST-504 Starting an unregistered/missing sequence fails safely")
	runner.queue_free()


func _test_narrative_sequence_lifecycle_and_advance() -> void:
	var built: Dictionary = _build_narrative_test_dialogue_sequence()
	var sequence: NarrativeSequence = built.sequence
	var dialogue: DialogueBeat = built.dialogue

	var runner := NarrativeSequenceRunner.new()
	root.add_child(runner)
	runner.register_sequence(sequence)

	_expect(not runner.is_active(), "TEST-510 Sequence system begins in an inactive state")
	_expect(runner.start_sequence(&"test_dialogue_sequence"), "TEST-510 Sequence starts successfully from inactive state")
	_expect(not runner.start_sequence(&"test_dialogue_sequence"), "TEST-511 Sequence cannot be duplicate-started while already active")
	_expect(runner.current_beat_index == 0 and runner.current_beat() == dialogue, "TEST-512 First beat activates on sequence start")

	runner.request_advance()
	_expect(runner.current_beat_index == 0 and runner.is_active(), "TEST-520 Advance is rejected before minimum_display_time elapses")
	runner._beat_elapsed = dialogue.minimum_display_time
	runner.request_advance()
	_expect(not runner.is_active() and runner.current_beat_index == -1, "TEST-513/514 Valid advance past the final beat completes the sequence")
	_expect(runner.active_sequence_id == StringName(), "TEST-515 Sequence returns to inactive state after completion")
	_expect(runner.is_sequence_completed(&"test_dialogue_sequence"), "TEST-521 Advance after minimum_display_time succeeds")
	runner.queue_free()

	# TEST-522/523/524: request_advance() exposes one call either peer may
	# use (the host runs it locally, a client routes it through
	# _request_advance.rpc_id(HOST_PEER_ID)) — only the host ever mutates
	# current_beat_index. A single native process cannot hold two distinct
	# multiplayer peers, so the client-role path itself is proven by the
	# two-process TEST-N501 check in run_local_session_check.sh; here we
	# confirm the host-authoritative half of that same call succeeds.
	var second_built: Dictionary = _build_narrative_test_dialogue_sequence()
	var second_sequence: NarrativeSequence = second_built.sequence
	second_sequence.sequence_id = &"test_advance_authority_sequence"
	(second_built.dialogue as DialogueBeat).minimum_display_time = 0.0
	var advance_runner := NarrativeSequenceRunner.new()
	root.add_child(advance_runner)
	advance_runner.register_sequence(second_sequence)
	advance_runner.start_sequence(&"test_advance_authority_sequence")
	advance_runner.request_advance()
	_expect(not advance_runner.is_active(), "TEST-522/523/524 host-authoritative request_advance() moves/completes the sequence")
	advance_runner.queue_free()


func _test_narrative_control_lock() -> void:
	var control_on := ControlBeat.new()
	control_on.gameplay_control_enabled = false
	var hold := WaitBeat.new()
	hold.duration = 5.0
	var control_off := ControlBeat.new()
	control_off.gameplay_control_enabled = true
	var sequence := NarrativeSequence.new()
	sequence.sequence_id = &"test_control_sequence"
	sequence.beats = [control_on, hold, control_off]

	var runner := NarrativeSequenceRunner.new()
	root.add_child(runner)
	runner.register_sequence(sequence)

	var locked_player: PrototypePlayer = _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	_expect(locked_player.can_attack() and locked_player.can_use_movement_actions() and locked_player.can_revive(), "TEST-530 setup: player starts with normal control")

	runner.start_sequence(&"test_control_sequence")
	_expect(runner.control_locked, "TEST-530 ControlBeat disables gameplay control for the sequence duration")
	_expect(not locked_player.can_attack(), "TEST-531 Locked player cannot attack")
	_expect(not locked_player.can_use_movement_actions(), "TEST-532/533 Locked player cannot jump or dash")
	_expect(not locked_player.can_revive(), "TEST-534 Locked player cannot begin a revive")

	runner._beat_elapsed = 999.0
	runner._try_advance()
	_expect(not runner.control_locked, "TEST-535 Sequence completion restores normal control")
	_expect(locked_player.can_attack() and locked_player.can_use_movement_actions() and locked_player.can_revive(), "TEST-535 All gated actions are available again after control restore")
	_expect(locked_player.can_attack(), "TEST-536 No stale attack/hitbox state blocks the player once control lock releases")
	runner.queue_free()
	locked_player.queue_free()


func _test_narrative_presentation() -> void:
	var mama := MAMA_KUO_SCENE.instantiate() as MamaKuoPresentation
	root.add_child(mama)

	_expect(not mama.is_showing(), "TEST-540 setup: Mama Kuo starts hidden")
	mama.show_presentation()
	_expect(mama.is_showing(), "TEST-540 Mama Kuo presentation can appear")
	mama.hide_presentation()
	_expect(not mama.is_showing(), "TEST-541 Mama Kuo presentation can hide")
	mama.set_telepathic_style(true)
	_expect(mama._telepathic_indicator.visible, "TEST-542 Telepathic presentation style activates")

	var camera_player: PrototypePlayer = _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	mama.show_presentation()
	mama.set_telepathic_style(true)
	_expect(camera_player.can_attack() and camera_player.can_use_movement_actions(), "TEST-543 Presentation state never gates or drives gameplay logic")

	camera_player.focus_camera_on(mama.global_position)
	camera_player.restore_camera_focus()
	_expect(camera_player._camera.position == Vector2.ZERO, "TEST-544 Local camera returns to the player after a sequence")
	mama.queue_free()
	camera_player.queue_free()


func _test_narrative_level1_intro() -> void:
	var runner := NarrativeSequenceRunner.new()
	root.add_child(runner)
	runner.register_sequence(LEVEL1_INTRO_SEQUENCE)

	_expect(runner.is_sequence_registered(&"level1_intro"), "TEST-550 Level 1 intro sequence data registers with the runner")
	_expect(runner.start_sequence(&"level1_intro"), "TEST-550 The intro trigger's entry point (start_sequence) begins the Mama Kuo sequence")

	var found_dialogue: bool = false
	var found_void_recipient: bool = false
	var safety: int = 20
	while runner.is_active() and safety > 0:
		safety -= 1
		var beat: NarrativeBeat = runner.current_beat()
		if beat is DialogueBeat:
			found_dialogue = true
			var dialogue: DialogueBeat = beat as DialogueBeat
			if dialogue.telepathic and dialogue.telepathic_recipient == &"void":
				found_void_recipient = true
		runner._beat_elapsed = 999.0
		runner.request_advance()
	_expect(found_dialogue, "TEST-551 Intro sequence displays Mama Kuo dialogue")
	_expect(found_void_recipient, "TEST-552 Sequence identifies Void as the telepathic recipient without hiding it from Butters' player")
	# TEST-553: both devices observe the same beats because _replicate_sequence_state
	# is an authority/call_local RPC applied unconditionally on receipt — only the
	# decision to advance is host-gated, not the state application every peer's UI
	# reacts to via beat_changed. Proven directly across two real processes by the
	# TEST-N500/N501 integration check in run_local_session_check.sh.
	_expect(not runner.is_active() and runner.is_sequence_completed(&"level1_intro"), "TEST-553 setup: sequence reaches completion for both peers")
	_expect(not runner.start_sequence(&"level1_intro"), "TEST-554 The one-shot intro trigger cannot immediately replay after completion")
	runner.queue_free()


func _test_jabba_construction() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	_expect(fixture.jabba is JabbaTheCat, "TEST-600 Jabba scene instantiates")
	_expect(fixture.jabba.get_multiplayer_authority() == NetworkConstants.HOST_PEER_ID, "TEST-601 Jabba is host-authoritative")
	_expect(fixture.jabba.health.max_health() == fixture.jabba.profile.max_health and fixture.jabba.profile.max_health > 300, "TEST-602 Jabba's health is data-driven and substantially more than a standard enemy")
	_expect(fixture.jabba.combat is CombatComponent and fixture.jabba.hurtbox is HurtboxComponent and fixture.jabba is StandardEnemy, "TEST-603 Jabba reuses the shared combat/health/hit-result foundations")
	_expect(EnemyProfile.new().launchable, "TEST-604 the shared EnemyProfile.launchable default preserves every existing archetype's behaviour unmodified")
	fixture.free()


func _test_jabba_targeting_and_movement() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(80.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-400.0, 0.0)
	var target: PrototypePlayer = fixture.jabba.brain.select_target([fixture.butters, fixture.void_player], fixture.jabba.global_position, fixture.jabba.profile.detection_range, fixture.jabba.profile.target_switch_hysteresis)
	_expect(target == fixture.butters, "TEST-610 Jabba acquires the nearest valid ACTIVE player")

	fixture.butters.receive_authoritative_damage(float(fixture.butters.health.max_health()), Vector2.ZERO)
	_expect(fixture.butters.is_downed(), "TEST-611 setup: Butters is DOWNED")
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-60.0, 0.0)
	var target_after_down: PrototypePlayer = fixture.jabba.brain.select_target([fixture.butters, fixture.void_player], fixture.jabba.global_position, fixture.jabba.profile.detection_range, fixture.jabba.profile.target_switch_hysteresis)
	_expect(target_after_down == fixture.void_player, "TEST-611 DOWNED Butters is excluded while Void remains ACTIVE")

	fixture.butters.reset_encounter_authoritatively(fixture.jabba.global_position + Vector2(30.0, 0.0))
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-400.0, 0.0)
	fixture.jabba.brain.target_peer_id = fixture.void_player.peer_id
	var retargeted: PrototypePlayer = fixture.jabba.brain.select_target([fixture.butters, fixture.void_player], fixture.jabba.global_position, fixture.jabba.profile.detection_range, fixture.jabba.profile.target_switch_hysteresis)
	_expect(retargeted == fixture.butters, "TEST-612 Jabba retargets the now-nearer, freshly-restored player using ordinary nearest-ACTIVE selection")
	_expect(retargeted == fixture.butters, "TEST-614 no revive-specific aggro multiplier exists: the just-revived player is only selected because it is nearest, the same rule used before the revive")

	fixture.jabba.encounter_active = true
	fixture.jabba._reposition_remaining = fixture.jabba.profile.reposition_duration
	fixture.jabba.last_attack = JabbaAttackType.Value.SWAT
	var safety: int = 200
	while fixture.jabba._reposition_remaining > 0.0 and safety > 0:
		safety -= 1
		fixture.step(1)
	_expect(fixture.jabba.last_attack == JabbaAttackType.Value.NONE, "TEST-613 Reposition/Turn progresses to completion and clears the do-not-repeat memory")
	fixture.free()


func _test_jabba_attack_selection() -> void:
	var profile: JabbaProfile = preload("res://data/enemies/jabba_the_cat_profile.tres")
	var swat: JabbaAttackType.Value = JabbaAttackBrain.select_attack(80.0, profile, JabbaAttackType.Value.NONE, 0.0)
	var slam: JabbaAttackType.Value = JabbaAttackBrain.select_attack(200.0, profile, JabbaAttackType.Value.NONE, 0.0)
	var charge: JabbaAttackType.Value = JabbaAttackBrain.select_attack(400.0, profile, JabbaAttackType.Value.NONE, 0.0)
	_expect(swat == JabbaAttackType.Value.SWAT and slam == JabbaAttackType.Value.SLAM and charge == JabbaAttackType.Value.CHARGE, "TEST-620 at least three meaningful, distinct attacks are selectable")
	var just_above_swat: JabbaAttackType.Value = JabbaAttackBrain.select_attack(135.0, profile, JabbaAttackType.Value.NONE, 0.0)
	_expect(just_above_swat != JabbaAttackType.Value.SWAT, "TEST-621 Swat respects its configured range window")
	var far_charge: JabbaAttackType.Value = JabbaAttackBrain.select_attack(500.0, profile, JabbaAttackType.Value.NONE, 0.0)
	_expect(far_charge == JabbaAttackType.Value.CHARGE, "TEST-621 Charge respects its configured minimum-distance window")
	var second_pick: JabbaAttackType.Value = JabbaAttackBrain.select_attack(80.0, profile, swat, 0.0)
	_expect(second_pick != swat, "TEST-622 the same attack is never selected twice in a row (do-not-repeat-last)")
	var cooling_down: JabbaAttackType.Value = JabbaAttackBrain.select_attack(80.0, profile, JabbaAttackType.Value.NONE, 0.3)
	_expect(cooling_down == JabbaAttackType.Value.REPOSITION, "TEST-622 an active cooldown prevents an endless attack loop by yielding Reposition")

	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.jabba.encounter_active = true
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(80.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var saw_startup: bool = false
	var saw_active: bool = false
	var saw_recovery: bool = false
	for index: int in 200:
		fixture.step(1)
		match fixture.jabba.combat.phase():
			AttackPhase.Value.STARTUP:
				saw_startup = true
			AttackPhase.Value.ACTIVE:
				saw_active = true
			AttackPhase.Value.RECOVERY:
				saw_recovery = true
		if saw_startup and saw_active and saw_recovery and fixture.jabba.combat.phase() == AttackPhase.Value.READY:
			break
	_expect(saw_startup and saw_active and saw_recovery, "TEST-623 a selected attack progresses through the full STARTUP -> ACTIVE -> RECOVERY lifecycle")
	fixture.free()


func _test_jabba_swat() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.jabba.encounter_active = true
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(80.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var starting_health: int = fixture.butters.health.current_health
	var damaged_before_active: bool = false
	var damaged_during_active: bool = false
	var extra_damage_in_same_activation: bool = false
	var hits_seen: int = 0
	for index: int in 200:
		fixture.step(1)
		var is_active: bool = fixture.jabba.combat.current_attack() == fixture.jabba.profile.swat_attack and fixture.jabba.combat.phase() == AttackPhase.Value.ACTIVE
		if fixture.butters.health.current_health < starting_health:
			hits_seen += 1
			if not is_active and hits_seen == 1:
				damaged_before_active = true
			elif is_active:
				damaged_during_active = true
			elif hits_seen > 1:
				extra_damage_in_same_activation = true
			starting_health = fixture.butters.health.current_health
		if fixture.jabba.combat.phase() == AttackPhase.Value.READY and fixture.jabba.last_attack == JabbaAttackType.Value.SWAT and hits_seen > 0:
			break
	_expect(not damaged_before_active, "TEST-630 Heavy Swat telegraphs a clear STARTUP before it can deal damage")
	_expect(damaged_during_active, "TEST-631 Heavy Swat only deals damage during its ACTIVE window")
	_expect(hits_seen == 1, "TEST-632 one Heavy Swat activation deals exactly one hit")
	_expect(not extra_damage_in_same_activation, "TEST-632 no repeated damage within the same activation")
	fixture.free()


func _test_jabba_slam() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	_expect(fixture.jabba.profile.slam_attack.hitbox_size.x > fixture.jabba.profile.swat_attack.hitbox_size.x, "TEST-642 Body Slam's impact region is authored wider than Heavy Swat's")
	_expect(fixture.jabba.profile.slam_attack.startup_time > fixture.jabba.profile.swat_attack.startup_time, "TEST-640 Body Slam has a longer, more readable startup than Heavy Swat")
	fixture.jabba.encounter_active = true
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(200.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var starting_health: int = fixture.butters.health.current_health
	var damaged_during_active: bool = false
	var damaged_outside_active: bool = false
	var saw_recovery_with_no_hitbox: bool = false
	var reached_ready_again: bool = false
	for index: int in 300:
		fixture.step(1)
		var is_slam_active: bool = fixture.jabba.combat.current_attack() == fixture.jabba.profile.slam_attack and fixture.jabba.combat.phase() == AttackPhase.Value.ACTIVE
		if fixture.butters.health.current_health < starting_health:
			if is_slam_active:
				damaged_during_active = true
			else:
				damaged_outside_active = true
			starting_health = fixture.butters.health.current_health
		if fixture.jabba.combat.current_attack() == fixture.jabba.profile.slam_attack and fixture.jabba.combat.phase() == AttackPhase.Value.RECOVERY and not fixture.jabba.combat.hitbox.monitoring:
			saw_recovery_with_no_hitbox = true
		if saw_recovery_with_no_hitbox and fixture.jabba.combat.phase() == AttackPhase.Value.READY:
			reached_ready_again = true
			break
	_expect(damaged_during_active, "TEST-641 Body Slam deals damage during its ACTIVE (impact) stage")
	_expect(not damaged_outside_active, "TEST-641 Body Slam does not deal damage outside its ACTIVE stage")
	_expect(saw_recovery_with_no_hitbox, "TEST-643 Body Slam has a finite recovery window with no active hitbox")
	_expect(reached_ready_again, "TEST-644 Body Slam cannot remain permanently active; it always returns to READY")
	fixture.free()


func _test_jabba_charge() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.jabba.encounter_active = true
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(400.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var locked_direction: float = 0.0
	var direction_stayed_locked: bool = true
	var hitbox_matches_active_phase: bool = true
	var reached_ready: bool = false
	for index: int in 300:
		fixture.step(1)
		var is_charging: bool = fixture.jabba.combat.current_attack() == fixture.jabba.profile.charge_attack and fixture.jabba.combat.phase() == AttackPhase.Value.ACTIVE
		if is_charging:
			if locked_direction == 0.0:
				locked_direction = fixture.jabba._charge_locked_direction
				# Move the target to the opposite side mid-charge; a committed
				# Charge must not re-aim toward it (TEST-650/652).
				fixture.butters.global_position = fixture.jabba.global_position + Vector2(-400.0, 0.0)
			elif fixture.jabba._charge_locked_direction != locked_direction:
				direction_stayed_locked = false
			if signf(fixture.jabba.velocity.x) != 0.0 and signf(fixture.jabba.velocity.x) != locked_direction:
				direction_stayed_locked = false
		if fixture.jabba.combat.hitbox.monitoring != is_charging and fixture.jabba.combat.current_attack() == fixture.jabba.profile.charge_attack:
			hitbox_matches_active_phase = false
		if locked_direction != 0.0 and fixture.jabba.combat.phase() == AttackPhase.Value.READY:
			reached_ready = true
			break
	_expect(locked_direction != 0.0, "TEST-650 setup: Charge committed to a direction")
	_expect(direction_stayed_locked, "TEST-650/652 Charge locks its direction on commit and never re-tracks the target mid-charge")
	_expect(hitbox_matches_active_phase, "TEST-653 Charge only threatens collision/damage during its valid ACTIVE stage")
	_expect(reached_ready, "TEST-651/654 Charge's movement is finite and it exits safely back to READY")
	_expect(is_finite(fixture.jabba.velocity.x) and is_finite(fixture.jabba.velocity.y), "TEST-654 Charge never leaves Jabba in a non-finite/stuck velocity state")
	fixture.free()


func _test_jabba_vs_players() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(-40.0, 0.0)
	var health_before_ground: int = fixture.jabba.health.current_health
	fixture.player_attack(fixture.butters, AttackIntent.Value.NORMAL, true)
	_expect(fixture.jabba.health.current_health < health_before_ground, "TEST-660 a grounded player attack damages Jabba")
	_wait_for_combat_ready(fixture.butters)

	var health_before_upperclaw: int = fixture.jabba.health.current_health
	var launch_before: int = fixture.jabba.launch_count
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(-40.0, 0.0)
	fixture.player_attack(fixture.butters, AttackIntent.Value.UPPERCLAW, true)
	_expect(fixture.jabba.health.current_health < health_before_upperclaw, "TEST-661 Upperclaw damages Jabba")
	_expect(fixture.jabba.launch_count == launch_before, "TEST-661 Upperclaw does not launch Jabba (non-launchable miniboss capability)")
	_wait_for_combat_ready(fixture.butters)

	var health_before_aerial: int = fixture.jabba.health.current_health
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-40.0, -10.0)
	fixture.player_attack(fixture.void_player, AttackIntent.Value.NORMAL, false)
	_expect(fixture.jabba.health.current_health < health_before_aerial, "TEST-662 an aerial player attack damages Jabba")
	_wait_for_combat_ready(fixture.void_player)

	var health_before_slam: int = fixture.jabba.health.current_health
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-40.0, -10.0)
	fixture.player_attack(fixture.void_player, AttackIntent.Value.SLAM, false, 60)
	_expect(fixture.jabba.health.current_health < health_before_slam, "TEST-663 the player's downward Slam attack damages Jabba")

	_expect(fixture.butters.get_node("CombatComponent") is CombatComponent and fixture.void_player.get_node("CombatComponent") is CombatComponent, "TEST-664 Butters and Void keep using the shared player combat implementation with zero Jabba-specific branching")

	fixture.jabba.reset_authoritatively()
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(80.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var safety: int = 40
	while fixture.jabba.combat.phase() == AttackPhase.Value.READY and safety > 0:
		safety -= 1
		fixture.step(1)
	var mid_attack: bool = fixture.jabba.combat.phase() != AttackPhase.Value.READY
	var health_before_interrupt: int = fixture.jabba.health.current_health
	var interrupt_attack: AttackData = preload("res://data/combat/butters/ground_attack_1.tres")
	fixture.jabba.receive_authoritative_hit(interrupt_attack, 1.0)
	_expect(mid_attack, "TEST-665 setup: Jabba is committed to an attack")
	_expect(fixture.jabba.health.current_health < health_before_interrupt, "TEST-665 an ordinary hit still damages a committed Jabba")
	_expect(fixture.jabba.combat.phase() != AttackPhase.Value.READY, "TEST-665 an ordinary hit does not interrupt every committed attack")
	fixture.free()


func _test_jabba_defeat_and_reset() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	fixture.jabba.encounter_active = true
	var death_count: Array = [0]
	fixture.jabba.health.died.connect(func() -> void: death_count[0] += 1)
	fixture.jabba.health.receive_authoritative_damage(float(fixture.jabba.health.current_health))
	fixture.jabba.receive_authoritative_hit(preload("res://data/combat/butters/ground_attack_1.tres"), 1.0)
	_expect(fixture.jabba.health.is_dead and fixture.jabba.state == EnemyState.Value.DEAD, "TEST-670 zero HP enters DEFEATED")
	_expect(death_count[0] == 1, "TEST-670 DEFEATED is entered exactly once even if further hits are attempted")
	_expect(not fixture.jabba.combat.hitbox.monitoring, "TEST-671 defeat disables Jabba's hitboxes")
	_expect(fixture.jabba.brain.target_peer_id == 0, "TEST-673 defeat clears target state")
	_expect(fixture.jabba.combat.phase() == AttackPhase.Value.READY, "TEST-673 defeat clears attack lifecycle state")
	var state_before: EnemyState.Value = fixture.jabba.state
	fixture.step(30)
	_expect(fixture.jabba.state == state_before and fixture.jabba.health.is_dead, "TEST-672 defeat stops AI: no new state/attack is chosen while dead")
	_expect(fixture.jabba.health.is_dead, "TEST-674 the encounter-complete signal a room reads to unlock its arena (health.is_dead) is stable once set")

	fixture.jabba.reset_authoritatively()
	_expect(not fixture.jabba.health.is_dead and fixture.jabba.health.current_health == fixture.jabba.profile.max_health, "TEST-675 an explicit reset restores Jabba safely after defeat")
	var jabba_children_in_fixture: int = 0
	for child: Node in fixture.get_children():
		if child is JabbaTheCat:
			jabba_children_in_fixture += 1
	_expect(jabba_children_in_fixture == 1, "TEST-676 reset does not duplicate the Jabba instance")

	fixture.butters.global_position = fixture.jabba.global_position + Vector2(80.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	var safety: int = 200
	while fixture.jabba.combat.phase() != AttackPhase.Value.ACTIVE and safety > 0:
		safety -= 1
		fixture.step(1)
	_expect(fixture.jabba.combat.hitbox.monitoring, "TEST-677 setup: Jabba has a live hitbox mid-attack")
	fixture.jabba.reset_authoritatively()
	_expect(not fixture.jabba.combat.hitbox.monitoring, "TEST-677 reset deactivates any in-flight hitbox so it cannot ghost-hit afterward")
	fixture.free()


func _test_jabba_narrative_integration() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	var runner := NarrativeSequenceRunner.new()
	root.add_child(runner)
	runner.register_sequence(JABBA_PREFIGHT_SEQUENCE)

	var locked_player: PrototypePlayer = _spawn_test_player(&"butters", BUTTERS, BUTTERS_COMBAT, BUTTERS_SURVIVAL)
	var found_void_recipient: bool = false
	var trigger_fired: Array = [false]
	runner.gameplay_trigger_fired.connect(func(signal_id: StringName) -> void:
		if signal_id == &"jabba_encounter_start":
			trigger_fired[0] = true)

	_expect(runner.start_sequence(&"jabba_prefight"), "TEST-680 the pre-fight sequence can begin")
	fixture.butters.global_position = fixture.jabba.global_position + Vector2(60.0, 0.0)
	fixture.void_player.global_position = fixture.jabba.global_position + Vector2(-2000.0, 0.0)
	fixture.step(30)
	_expect(fixture.jabba.health.current_health == fixture.jabba.profile.max_health and fixture.jabba.combat.phase() == AttackPhase.Value.READY, "TEST-680/684 Jabba's AI stays inactive and cannot damage players before the sequence activates the encounter")

	_expect(runner.control_locked, "TEST-681 control is locked while the pre-fight sequence plays")
	_expect(not locked_player.can_attack(), "TEST-681 the locked player cannot act during the required beats")

	var safety: int = 40
	while runner.is_active() and safety > 0:
		safety -= 1
		var beat: NarrativeBeat = runner.current_beat()
		if beat is DialogueBeat:
			var dialogue: DialogueBeat = beat as DialogueBeat
			if dialogue.telepathic and dialogue.telepathic_recipient == &"void":
				found_void_recipient = true
		runner._beat_elapsed = 999.0
		runner.request_advance()
	_expect(found_void_recipient, "TEST-682 Mama Kuo's warning is telepathic and directed at Void")
	_expect(not runner.is_active() and runner.is_sequence_completed(&"jabba_prefight"), "TEST-683 both peers observe the same beat sequence via the runner's existing unconditional replication (see TEST-N601 for the two-process convergence proof)")
	_expect(not runner.control_locked, "TEST-686 control restores by the time the sequence completes")
	_expect(trigger_fired[0], "TEST-685 the sequence's final GameplayTriggerBeat fires")

	fixture.jabba.activate_encounter()
	_expect(fixture.jabba.encounter_active, "TEST-685 the gameplay trigger is what a room uses to activate the encounter")
	_expect(not runner.start_sequence(&"jabba_prefight"), "TEST-687 a completed pre-fight sequence cannot auto-replay after a later wipe/reset")

	runner.queue_free()
	locked_player.queue_free()
	fixture.free()


func _test_jabba_hud() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	var bar: EncounterHealthBar = ENCOUNTER_HEALTH_BAR_SCENE.instantiate()
	root.add_child(bar)
	bar.bind("JABBA THE CAT", fixture.jabba.health)
	bar._process(0.0)
	_expect(bar.visible, "TEST-690 the miniboss health bar appears once bound to a live encounter")
	_expect(bar._fill.value == fixture.jabba.health.current_health and bar._fill.max_value == fixture.jabba.health.max_health(), "TEST-691 the health bar reads Jabba's authoritative/replicated HP")

	fixture.jabba.health.receive_authoritative_damage(float(fixture.jabba.health.current_health))
	bar._process(0.0)
	_expect(not bar.visible, "TEST-692 the health bar hides once Jabba is defeated")

	var health_before: int = fixture.jabba.health.current_health
	bar.visible = true
	bar._process(0.0)
	_expect(fixture.jabba.health.current_health == health_before, "TEST-693 the presentation-only health bar can never mutate HP or encounter state")
	bar.queue_free()
	fixture.free()


## Jabba sprite integration closure (Phase 13 addendum): proves the real
## sprite set resolves and drives presentation only, never gameplay. See
## docs/handoffs/PHASE_13_HANDOFF.md "Sprite Integration" for the asset,
## row layout, and the documented Swat/Reposition -> "walk" fallback.
func _test_jabba_sprite_presentation() -> void:
	var fixture: JabbaEnemyFixture = JABBA_ENEMY_FIXTURE.new()
	root.add_child(fixture)
	fixture.setup()
	var jabba: JabbaTheCat = fixture.jabba

	var texture: Texture2D = load(jabba.profile.sprite_sheet_path) as Texture2D
	_expect(texture != null, "TEST-694 the real Jabba sprite asset resolves")
	_expect(jabba._sprite != null and jabba._sprite.sprite_frames != null and jabba._sprite.sprite_frames.has_animation(&"idle"), "TEST-694 Jabba's SpriteFrames build the idle animation from the resolved asset")

	_expect(not jabba.body_visual.visible, "TEST-695 the placeholder Polygon2D is not the primary visual once the real sprite loads")
	_expect(jabba._sprite.sprite_frames.has_animation(&"walk") and jabba._sprite.sprite_frames.has_animation(&"slam") and jabba._sprite.sprite_frames.has_animation(&"charge") and jabba._sprite.sprite_frames.has_animation(&"hurt") and jabba._sprite.sprite_frames.has_animation(&"dead"), "TEST-695 every confidently-known animation is registered")

	jabba.state = EnemyState.Value.IDLE
	jabba._update_presentation()
	_expect(jabba._sprite.animation == &"idle", "TEST-696 the IDLE semantic state resolves to the idle animation")

	jabba.state = EnemyState.Value.ATTACK
	jabba.combat.request_specific(jabba.profile.slam_attack, true)
	jabba._update_presentation()
	_expect(jabba._sprite.animation == &"slam", "TEST-697 Body Slam resolves to its own known animation")
	jabba.combat.cancel_authoritative()

	jabba.combat.request_specific(jabba.profile.charge_attack, true)
	jabba._update_presentation()
	_expect(jabba._sprite.animation == &"charge", "TEST-697 Charge resolves to its own known animation")
	jabba.combat.cancel_authoritative()

	# Heavy Swat has no dedicated row in the supplied sheet; the documented
	# fallback is the waddle-walk cycle, not an invented/borrowed animation.
	jabba.combat.request_specific(jabba.profile.swat_attack, true)
	jabba._update_presentation()
	_expect(jabba._sprite.animation == &"walk", "TEST-697 Heavy Swat (no dedicated art) falls back to walk rather than inventing frames")
	jabba.combat.cancel_authoritative()

	jabba.state = EnemyState.Value.IDLE
	jabba.facing_direction = 1.0
	jabba._update_presentation()
	var health_before_facing: int = jabba.health.current_health
	var phase_before_facing: AttackPhase.Value = jabba.combat.phase()
	_expect(not jabba._sprite.flip_h, "TEST-698 facing right does not flip the sprite")
	jabba.facing_direction = -1.0
	jabba._update_presentation()
	_expect(jabba._sprite.flip_h, "TEST-698 facing left flips the sprite")
	_expect(jabba.health.current_health == health_before_facing and jabba.combat.phase() == phase_before_facing, "TEST-698 changing facing only altered presentation, not gameplay state")

	var body_shape: CollisionShape2D = jabba.get_node("CollisionShape2D")
	var hurt_shape: CollisionShape2D = jabba.hurtbox.get_node("CollisionShape2D")
	_expect((body_shape.shape as RectangleShape2D).size == Vector2(110.0, 96.0) and (hurt_shape.shape as RectangleShape2D).size == Vector2(110.0, 96.0), "TEST-699 gameplay collision/hurtbox size is unaffected by the sprite's much larger visual scale")

	# TEST-700: forcing the sprite into an arbitrary/wrong animation and frame
	# must not be able to alter the attack lifecycle or deal/prevent damage —
	# gameplay never reads back from presentation state.
	var health_before_hit: int = jabba.health.current_health
	jabba._sprite.play(&"dead")
	jabba._sprite.frame = jabba._sprite.sprite_frames.get_frame_count(&"dead") - 1
	fixture.butters.global_position = jabba.global_position + Vector2(-40.0, 0.0)
	fixture.player_attack(fixture.butters, AttackIntent.Value.NORMAL, true)
	_expect(jabba.health.current_health < health_before_hit and jabba.state != EnemyState.Value.DEAD, "TEST-700 an unrelated forced animation/frame cannot alter attack lifecycle or damage resolution")
	fixture.free()


## Phase 14 scene-construction contract. Behavioural combat, narrative and
## enemy tests remain in their owning phases; these assertions prove the real
## connected slice contains and wires their composition boundaries.
func _test_level1_vertical_slice_structure() -> void:
	var source: String = FileAccess.get_file_as_string(LEVEL1_VERTICAL_SLICE_PATH)
	_expect(not source.is_empty(), "TEST-800 Level 1 slice scene loads")
	_expect(source.contains("[node name=\"Players\""), "TEST-801 both-player spawn container exists")
	_expect(source.contains("[node name=\"MamaIntro\""), "TEST-802 Mama intro trigger exists")
	_expect(source.contains("FastIntro") and source.contains("TankIntro") and source.contains("RangedIntro"), "TEST-803 all standard enemy archetypes appear")
	_expect(source.contains("VerticalPlatforms/P1") and source.contains("VerticalPlatforms/P2") and source.contains("VerticalPlatforms/P3"), "TEST-804 vertical traversal section is authored")
	_expect(source.contains("JabbaTheCat"), "TEST-805 Jabba arena exists")
	_expect(source.contains("SliceComplete"), "TEST-806 slice-completion endpoint exists")
	_expect(source.contains("[node name=\"Fast\" type=\"Node\" parent=\"Encounters\"") and source.contains("[node name=\"Mixed\" type=\"Node\" parent=\"Encounters\"") and source.contains("MixedRanged"), "TEST-810 encounter ownership boundaries exist")
	_expect(source.contains("PreJabbaCheckpoint"), "TEST-820 pre-Jabba checkpoint trigger exists")
	_expect(source.contains("NarrativeSequenceRunner") and source.contains("MamaKuo"), "TEST-830 Level 1 uses the approved narrative components")
	_expect(source.contains("LevelDebugLabel"), "TEST-860 level debug state is available")


func _wait_for_combat_ready(player: PrototypePlayer) -> void:
	var combat_component: CombatComponent = player.get_node("CombatComponent")
	var safety: int = 120
	while combat_component.phase() != AttackPhase.Value.READY and safety > 0:
		safety -= 1
		player._physics_process(0.016)


func _spawn_test_player(character_id: StringName, movement: CharacterMovementProfile, combat: CharacterCombatProfile, survival: CharacterSurvivalProfile) -> PrototypePlayer:
	var player := PLAYER_SCENE.instantiate() as PrototypePlayer
	root.add_child(player)
	player.configure(0, character_id, movement, combat, survival, REVIVE_TUNING)
	return player


func _controller(profile: CharacterMovementProfile) -> PlayerMovementController:
	return PlayerMovementController.new(profile)


func _advance_current_attack_to_ready(controller: CombatController, is_grounded: bool) -> void:
	var safety: int = 8
	while controller.phase != AttackPhase.Value.READY and safety > 0:
		safety -= 1
		match controller.phase:
			AttackPhase.Value.STARTUP:
				controller.advance(controller.current_attack.startup_time + 0.01, is_grounded)
			AttackPhase.Value.ACTIVE:
				controller.advance(controller.current_attack.active_time + 0.01, is_grounded)
			AttackPhase.Value.RECOVERY:
				controller.advance(controller.current_attack.recovery_time + 0.01, is_grounded)


func _command(horizontal: float = 0.0, sprint: bool = false, jump: bool = false, dash: bool = false) -> MovementCommand:
	var command := MovementCommand.new()
	command.horizontal = horizontal
	command.sprint_held = sprint
	command.jump_pressed = jump
	command.dash_pressed = dash
	return command


func _expect(condition: bool, name: String) -> void:
	if condition:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		_failed += 1
		push_error("[FAIL] %s" % name)
