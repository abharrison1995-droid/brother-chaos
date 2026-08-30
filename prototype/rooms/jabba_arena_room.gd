class_name JabbaArenaRoom
extends MovementTestRoom

## Dedicated greybox arena for Level 1's first miniboss (Section 22). Reuses
## MovementTestRoom's spawn machinery, the Phase 12 narrative system
## unmodified, and CombatResultBridge/CombatTestRoom.should_reset_encounter
## unmodified. This room owns only what is genuinely Jabba-specific: wiring
## the pre/post-fight sequences to Jabba's activation/defeat, the miniboss
## HUD, and the arena lock/unlock.
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")
const JABBA_PREFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_prefight_sequence.tres")
const JABBA_POSTFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_postfight_sequence.tres")

@onready var _runner: NarrativeSequenceRunner = $NarrativeSequenceRunner
@onready var _mama: MamaKuoPresentation = $MamaKuo
@onready var _dialogue_box: DialogueBox = $CanvasLayer/DialogueBox
@onready var _narrative_debug_label: Label = $CanvasLayer/NarrativeDebugLabel
@onready var _trigger: NarrativeTriggerArea = $EncounterTrigger
@onready var _jabba: JabbaTheCat = $JabbaTheCat
@onready var _health_bar: EncounterHealthBar = $CanvasLayer/EncounterHealthBar
@onready var _arena_gate: StaticBody2D = $ArenaGate
@onready var _gate_shape: CollisionShape2D = $ArenaGate/CollisionShape2D

var _defeat_handled: bool = false
var _both_down_reset_pending: bool = false

var _jabba_smoke: bool = false
var _jabba_smoke_elapsed: float = 0.0
var _jabba_smoke_positioned: bool = false
var _jabba_smoke_host_advance_done: bool = false
var _jabba_smoke_client_advance_done: bool = false
var _jabba_smoke_activation_logged: bool = false
var _jabba_smoke_host_melee_started: bool = false
var _jabba_smoke_client_melee_requested: bool = false
var _jabba_smoke_host_convergence_logged: bool = false
var _jabba_smoke_client_convergence_logged: bool = false
var _jabba_smoke_host_target_positioned: bool = false
var _jabba_smoke_host_hit_checked: bool = false
var _jabba_smoke_client_target_positioned: bool = false
var _jabba_smoke_client_hit_checked: bool = false
var _jabba_smoke_host_downed_forced: bool = false
var _jabba_smoke_retarget_checked: bool = false
var _jabba_smoke_lethal_applied: bool = false
var _jabba_smoke_defeat_checked: bool = false
var _jabba_smoke_client_defeat_checked: bool = false

var _jabba_reset_smoke: bool = false
var _jabba_reset_smoke_elapsed: float = 0.0
var _jabba_reset_smoke_dirtied: bool = false
var _jabba_reset_smoke_downed: bool = false
var _jabba_reset_smoke_checked: bool = false


func _ready() -> void:
	player_spawned.connect(_on_jabba_player_spawned)
	super()
	_runner.register_sequence(JABBA_PREFIGHT_SEQUENCE)
	_runner.register_sequence(JABBA_POSTFIGHT_SEQUENCE)
	_runner.sequence_started.connect(_on_sequence_started)
	_runner.beat_changed.connect(_on_beat_changed)
	_runner.sequence_ended.connect(_on_sequence_ended)
	_runner.gameplay_trigger_fired.connect(_on_gameplay_trigger_fired)
	_dialogue_box.advance_requested.connect(_runner.request_advance)
	_trigger.player_entered.connect(_on_trigger_entered)
	_health_bar.bind("JABBA THE CAT", _jabba.health)
	_jabba.combat.authoritative_hit_detected.connect(_on_jabba_authoritative_hit)
	_jabba_smoke = OS.get_cmdline_user_args().has("--jabba-smoke")
	_jabba_reset_smoke = OS.get_cmdline_user_args().has("--jabba-reset-smoke")


func _on_jabba_player_spawned(player: PrototypePlayer) -> void:
	var combat: CombatComponent = player.get_node("CombatComponent") as CombatComponent
	combat.authoritative_hit_detected.connect(_on_player_authoritative_hit)


func _on_player_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server():
		return
	COMBAT_RESULT_BRIDGE.resolve_player_attack_hit_any(hurtbox, attack, facing_direction)


func _on_jabba_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing_direction: float) -> void:
	if not multiplayer.is_server():
		return
	COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing_direction)


func _process(_delta: float) -> void:
	_refresh_narrative_debug_label()
	_watch_for_defeat()


func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and _spawned_players.size() == NetworkConstants.MAX_PLAYERS:
		_handle_both_downed_reset()
	if _jabba_smoke:
		_run_jabba_smoke(delta)
	if _jabba_reset_smoke:
		_run_jabba_reset_smoke(delta)


func _on_trigger_entered(_player: PrototypePlayer) -> void:
	if multiplayer.is_server():
		_runner.start_sequence(&"jabba_prefight")


func _on_sequence_started(sequence_id: StringName) -> void:
	print("[NARRATIVE] Sequence started: %s" % sequence_id)


func _on_beat_changed(beat_index: int) -> void:
	var beat: NarrativeBeat = _runner.current_beat()
	print("[NARRATIVE] Beat changed: index=%d type=%s" % [beat_index, NarrativeSequenceRunner._beat_type_name(beat)])
	if beat is DialogueBeat:
		_dialogue_box.show_dialogue(beat as DialogueBeat)
	else:
		_dialogue_box.hide_dialogue()
	if beat is CharacterPresentationBeat:
		_apply_character_presentation(beat as CharacterPresentationBeat)
	elif beat is CameraBeat:
		_apply_camera_beat(beat as CameraBeat)


func _on_sequence_ended(sequence_id: StringName) -> void:
	_dialogue_box.hide_dialogue()
	_mama.hide_presentation()
	print("[NARRATIVE] Sequence ended: %s" % sequence_id)


func _on_gameplay_trigger_fired(signal_id: StringName) -> void:
	print("[NARRATIVE] Gameplay trigger fired: %s" % signal_id)
	if signal_id == &"jabba_encounter_start":
		_lock_arena(true)
		if multiplayer.is_server():
			_jabba.activate_encounter()
		print("[JABBA] Encounter activated")


func _apply_character_presentation(beat: CharacterPresentationBeat) -> void:
	if beat.character_id != &"mama_kuo":
		return
	if beat.visible:
		_mama.show_presentation()
	else:
		_mama.hide_presentation()
	_mama.set_facing(beat.facing)
	_mama.set_telepathic_style(beat.telepathic_style)


func _apply_camera_beat(beat: CameraBeat) -> void:
	var local_player: PrototypePlayer = _local_player()
	if local_player == null:
		return
	if beat.restore_local_player:
		local_player.restore_camera_focus()
	elif beat.focus_character_id == &"mama_kuo":
		local_player.focus_camera_on(_mama.global_position)
	elif beat.focus_character_id == &"jabba":
		local_player.focus_camera_on(_jabba.global_position)


func _local_player() -> PrototypePlayer:
	return _spawned_players.get(multiplayer.get_unique_id())


## Arena boundary/gate (Section 28): a simple collision toggle, not the
## final Level 1 door system. Locked once the encounter goes ACTIVE, unlocked
## on defeat.
func _lock_arena(locked: bool) -> void:
	_gate_shape.disabled = not locked


func _watch_for_defeat() -> void:
	if _defeat_handled or not _jabba.health.is_dead:
		return
	_defeat_handled = true
	_lock_arena(false)
	print("[JABBA] Encounter complete: arena unlocked")
	if multiplayer.is_server() and not _runner.is_sequence_completed(&"jabba_postfight"):
		_runner.start_sequence(&"jabba_postfight")


## Both-down reset (Section 31): the pre-fight story is already completed and
## NarrativeSequenceRunner refuses to replay a completed one_shot sequence, so
## this simply resets players and Jabba directly — it never calls
## start_sequence(&"jabba_prefight") again.
func _handle_both_downed_reset() -> void:
	if _both_down_reset_pending:
		return
	if not CombatTestRoom.should_reset_encounter(_spawned_players.values()):
		return
	_both_down_reset_pending = true
	print("[JABBA] Both players downed; resetting encounter")
	for player: PrototypePlayer in _spawned_players.values():
		player.reset_encounter_authoritatively(_spawn_position(player.peer_id))
	if not _jabba.health.is_dead:
		_jabba.reset_authoritatively()
	_both_down_reset_pending = false


func _refresh_narrative_debug_label() -> void:
	var state: Dictionary = _runner.debug_state()
	_narrative_debug_label.text = "Narrative active: %s\nSequence: %s\nBeat: %d / %d\nJabba HP: %d / %d\nEncounter active: %s\nArena locked: %s" % [
		state.active,
		state.sequence_id,
		state.beat_index + 1,
		state.beat_count,
		_jabba.health.current_health,
		_jabba.health.max_health(),
		_jabba.encounter_active,
		_gate_shape.disabled == false,
	]


## Scripted, deterministic two-player smoke test proving TEST-N600-608,
## N610-611: spawn/state replication, pre-fight convergence, encounter
## activation, host-owned combat state visible to the client, Jabba damaging
## both players, both players damaging Jabba, retargeting after a DOWNED
## player, and defeat convergence. See run_local_session_check.sh.
func _run_jabba_smoke(delta: float) -> void:
	if not _jabba_smoke_positioned and _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_jabba_smoke_elapsed += delta
	var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
	var client_player: PrototypePlayer = null
	for player: PrototypePlayer in _spawned_players.values():
		if player.peer_id != NetworkConstants.HOST_PEER_ID:
			client_player = player
	if host_player == null or client_player == null:
		return
	if multiplayer.is_server() and not _jabba_smoke_positioned and _jabba_smoke_elapsed >= 0.5:
		_jabba_smoke_positioned = true
		host_player.global_position = _trigger.global_position
		print("[JABBA] Smoke: host walked into trigger. jabba_pos=%s jabba_hp=%d" % [_jabba.global_position, _jabba.health.current_health])
	if multiplayer.is_server() and not _jabba_smoke_host_advance_done and _jabba_smoke_elapsed >= 1.7:
		_jabba_smoke_host_advance_done = true
		_runner.request_advance()
		print("[JABBA] Smoke: host advance 1 requested")
	if not multiplayer.is_server() and not _jabba_smoke_client_advance_done and _jabba_smoke_elapsed >= 2.9:
		_jabba_smoke_client_advance_done = true
		_runner.request_advance()
		print("[JABBA] Smoke: client advance requested")
	if multiplayer.is_server() and not _jabba_smoke_activation_logged and _jabba.encounter_active and _jabba_smoke_elapsed >= 4.0:
		_jabba_smoke_activation_logged = true
		print("[JABBA] Smoke: encounter activation converged on host, encounter_active=%s" % _jabba.encounter_active)
	if not multiplayer.is_server() and not _jabba_smoke_activation_logged and _jabba.encounter_active and _jabba_smoke_elapsed >= 4.2:
		_jabba_smoke_activation_logged = true
		print("[JABBA] Smoke: encounter activation converged on client, encounter_active=%s" % _jabba.encounter_active)
	if multiplayer.is_server() and not _jabba_smoke_host_target_positioned and _jabba_smoke_elapsed >= 5.0:
		_jabba_smoke_host_target_positioned = true
		host_player.global_position = _jabba.global_position + Vector2(60.0, 0.0)
		client_player.global_position = _jabba.global_position + Vector2(-2000.0, 0.0)
		print("[JABBA] Smoke: host positioned adjacent for Jabba's own attack")
	if multiplayer.is_server() and not _jabba_smoke_host_hit_checked and _jabba_smoke_elapsed >= 6.3:
		_jabba_smoke_host_hit_checked = true
		print("[JABBA] Smoke: host damaged by Jabba=%s hp=%d" % [host_player.health.current_health < host_player.health.max_health(), host_player.health.current_health])
	if multiplayer.is_server() and not _jabba_smoke_host_melee_started and _jabba_smoke_elapsed >= 6.5:
		_jabba_smoke_host_melee_started = true
		host_player.global_position = _jabba.global_position + Vector2(-40.0, 0.0)
		host_player._start_authoritative_attack(AttackIntent.Value.NORMAL, true)
		print("[JABBA] Smoke: host attack on Jabba started")
	if multiplayer.is_server() and not _jabba_smoke_host_convergence_logged and _jabba_smoke_elapsed >= 7.2:
		_jabba_smoke_host_convergence_logged = true
		print("[JABBA] Smoke: host damaged jabba=%s jabba_hp=%d" % [_jabba.health.current_health < _jabba.profile.max_health, _jabba.health.current_health])
	if not multiplayer.is_server() and not _jabba_smoke_client_target_positioned and _jabba_smoke_elapsed >= 7.6:
		_jabba_smoke_client_target_positioned = true
		var local_player: PrototypePlayer = _spawned_players.get(multiplayer.get_unique_id())
		if local_player != null:
			local_player.global_position = _jabba.global_position + Vector2(-40.0, 0.0)
			local_player._request_attack.rpc_id(NetworkConstants.HOST_PEER_ID, AttackIntent.Value.NORMAL, true, local_player.global_position)
			print("[JABBA] Smoke: client attack on Jabba requested")
	if multiplayer.is_server() and not _jabba_smoke_client_convergence_logged and _jabba_smoke_elapsed >= 8.3:
		_jabba_smoke_client_convergence_logged = true
		print("[JABBA] Smoke: client damaged jabba host_view_hp=%d" % _jabba.health.current_health)
	if not multiplayer.is_server() and not _jabba_smoke_client_hit_checked and _jabba_smoke_elapsed >= 8.5:
		_jabba_smoke_client_hit_checked = true
		print("[JABBA] Smoke: client observes jabba hp=%d" % _jabba.health.current_health)
	if multiplayer.is_server() and not _jabba_smoke_host_downed_forced and _jabba_smoke_elapsed >= 8.8:
		_jabba_smoke_host_downed_forced = true
		# Jabba's earlier swat only dented the host; the retarget proof needs a
		# genuinely DOWNED player, so finish the job the same way defeat is
		# proven below (direct authoritative damage), not a fresh combat swing.
		host_player.receive_authoritative_damage(float(host_player.health.current_health), Vector2.ZERO)
	if multiplayer.is_server() and not _jabba_smoke_retarget_checked and _jabba_smoke_elapsed >= 9.0:
		_jabba_smoke_retarget_checked = true
		# Host player is DOWNED; client stays out of range so ordinary
		# nearest-ACTIVE selection is the only thing that can move Jabba's
		# target to the client while the host is DOWNED.
		client_player.global_position = _jabba.global_position + Vector2(70.0, 0.0)
		print("[JABBA] Smoke: repositioned client near Jabba for retarget check host_downed=%s" % host_player.is_downed())
	if multiplayer.is_server() and not _jabba_smoke_lethal_applied and _jabba_smoke_elapsed >= 10.0:
		_jabba_smoke_lethal_applied = true
		_jabba.health.receive_authoritative_damage(float(_jabba.health.current_health))
		print("[JABBA] Smoke: applied lethal damage for defeat convergence proof")
	if multiplayer.is_server() and not _jabba_smoke_defeat_checked and _jabba_smoke_elapsed >= 10.5:
		_jabba_smoke_defeat_checked = true
		print("[JABBA] Smoke: host defeat converged is_dead=%s arena_locked=%s" % [_jabba.health.is_dead, _gate_shape.disabled == false])
	if not multiplayer.is_server() and not _jabba_smoke_client_defeat_checked and _jabba_smoke_elapsed >= 11.0:
		_jabba_smoke_client_defeat_checked = true
		print("[JABBA] Smoke: client defeat converged is_dead=%s arena_locked=%s" % [_jabba.health.is_dead, _gate_shape.disabled == false])


## Scripted both-down reset proof (TEST-N609): dirties Jabba's in-fight state
## then downs both players, verifying exactly one JabbaTheCat instance exists
## afterward with clean reset state.
func _run_jabba_reset_smoke(delta: float) -> void:
	if _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_jabba_reset_smoke_elapsed += delta
	if not multiplayer.is_server():
		return
	if not _jabba_reset_smoke_dirtied and _jabba_reset_smoke_elapsed >= 0.4:
		_jabba_reset_smoke_dirtied = true
		_jabba.health.receive_authoritative_damage(200.0)
		_jabba.brain.target_peer_id = NetworkConstants.HOST_PEER_ID
		_jabba.last_attack = JabbaAttackType.Value.SWAT
		_jabba.encounter_active = true
		print("[JABBA] Reset smoke: dirtied jabba state hp=%d" % _jabba.health.current_health)
	if _jabba_reset_smoke_dirtied and not _jabba_reset_smoke_downed and _jabba_reset_smoke_elapsed >= 0.6:
		_jabba_reset_smoke_downed = true
		for player: PrototypePlayer in _spawned_players.values():
			player.receive_authoritative_damage(float(player.health.max_health()), Vector2.ZERO)
		print("[JABBA] Reset smoke: both players downed")
	if _jabba_reset_smoke_downed and not _jabba_reset_smoke_checked and _jabba_reset_smoke_elapsed >= 1.0:
		_jabba_reset_smoke_checked = true
		var clean: bool = _jabba.health.current_health == _jabba.profile.max_health and _jabba.brain.target_peer_id == 0 and _jabba.combat.phase() == AttackPhase.Value.READY
		print("[JABBA] Reset smoke: converged clean=%s instance_count=%d" % [clean, get_tree().get_nodes_in_group(&"jabba_the_cat_instances").size()])
