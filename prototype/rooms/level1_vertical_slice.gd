class_name Level1VerticalSlice
extends MovementTestRoom

## Phase 14 connected greybox. This scene composes approved systems and keeps
## level progression host-owned; it intentionally is not a generic director.
const COMBAT_RESULT_BRIDGE: Script = preload("res://core/combat/combat_result_bridge.gd")
const INTRO_SEQUENCE: NarrativeSequence = preload("res://data/narrative/level1_intro_sequence.tres")
const JABBA_PREFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_prefight_sequence.tres")
const JABBA_POSTFIGHT_SEQUENCE: NarrativeSequence = preload("res://data/narrative/jabba_postfight_sequence.tres")

@onready var runner: NarrativeSequenceRunner = $NarrativeSequenceRunner
@onready var mama: MamaKuoPresentation = $MamaKuo
@onready var dialogue_box: DialogueBox = $CanvasLayer/DialogueBox
@onready var debug_label: Label = $CanvasLayer/LevelDebugLabel
@onready var jabba: JabbaTheCat = $JabbaTheCat
@onready var jabba_health_bar: EncounterHealthBar = $CanvasLayer/EncounterHealthBar
@onready var projectiles: Node2D = $Projectiles
@onready var encounters: Dictionary[StringName, EncounterRegion] = {
	&"fast": $Encounters/Fast,
	&"tank": $Encounters/Tank,
	&"mixed": $Encounters/Mixed,
	&"ranged": $Encounters/Ranged,
	&"mixed_ranged": $Encounters/MixedRanged,
}

var checkpoint_id: StringName = &"start"
var slice_complete: bool = false
var _both_down_reset_pending: bool = false
var _jabba_defeat_handled: bool = false
var _level_smoke: bool = false
var _level_smoke_elapsed: float = 0.0
var _level_smoke_step: int = 0


func _ready() -> void:
	player_spawned.connect(_on_level_player_spawned)
	super()
	runner.register_sequence(INTRO_SEQUENCE)
	runner.register_sequence(JABBA_PREFIGHT_SEQUENCE)
	runner.register_sequence(JABBA_POSTFIGHT_SEQUENCE)
	runner.beat_changed.connect(_on_beat_changed)
	runner.sequence_ended.connect(_on_sequence_ended)
	runner.gameplay_trigger_fired.connect(_on_gameplay_trigger)
	dialogue_box.advance_requested.connect(runner.request_advance)
	$Triggers/MamaIntro.player_entered.connect(_on_mama_intro_trigger)
	$Triggers/Fast.player_entered.connect(func(_player: PrototypePlayer) -> void: _activate_encounter(&"fast"))
	$Triggers/Tank.player_entered.connect(func(_player: PrototypePlayer) -> void: _activate_encounter(&"tank"))
	$Triggers/Mixed.player_entered.connect(func(_player: PrototypePlayer) -> void: _activate_encounter(&"mixed"))
	$Triggers/Ranged.player_entered.connect(func(_player: PrototypePlayer) -> void: _activate_encounter(&"ranged"))
	$Triggers/MixedRanged.player_entered.connect(func(_player: PrototypePlayer) -> void: _activate_encounter(&"mixed_ranged"))
	$Triggers/Jabba.player_entered.connect(_on_jabba_trigger)
	$Triggers/SliceComplete.player_entered.connect(_on_slice_complete_trigger)
	$Triggers/PreJabbaCheckpoint.player_entered.connect(func(_player: PrototypePlayer) -> void: activate_pre_jabba_checkpoint())
	for region: EncounterRegion in encounters.values():
		region.completed.connect(_on_encounter_completed)
		for enemy: StandardEnemy in region.enemies():
			if enemy is RangedStreetCat:
				(enemy as RangedStreetCat).set_projectile_container(projectiles)
	jabba.combat.authoritative_hit_detected.connect(_on_enemy_authoritative_hit)
	jabba_health_bar.bind("JABBA THE CAT", jabba.health)
	_level_smoke = OS.get_cmdline_user_args().has("--level1-smoke")
	_refresh_debug()


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server() and _spawned_players.size() == NetworkConstants.MAX_PLAYERS:
		_handle_both_downed_reset()
	if multiplayer.is_server() and jabba.health.is_dead and not _jabba_defeat_handled:
		_jabba_defeat_handled = true
		if not runner.is_sequence_completed(&"jabba_postfight"):
			runner.start_sequence(&"jabba_postfight")
	if _level_smoke:
		_run_level_smoke(_delta)
	_refresh_debug()


func _on_level_player_spawned(player: PrototypePlayer) -> void:
	var camera := player.get_node("LocalCamera") as Camera2D
	camera.limit_left = 0
	camera.limit_right = 7000
	camera.offset = Vector2(0, -100)
	var combat := player.get_node("CombatComponent") as CombatComponent
	combat.authoritative_hit_detected.connect(_on_player_authoritative_hit)


func _on_player_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	if multiplayer.is_server():
		COMBAT_RESULT_BRIDGE.resolve_player_attack_hit_any(hurtbox, attack, facing)


func _on_enemy_authoritative_hit(hurtbox: HurtboxComponent, attack: AttackData, facing: float) -> void:
	if multiplayer.is_server():
		COMBAT_RESULT_BRIDGE.resolve_enemy_attack_hit(hurtbox, attack, facing)


func _on_mama_intro_trigger(_player: PrototypePlayer) -> void:
	if multiplayer.is_server():
		runner.start_sequence(&"level1_intro")


func _activate_encounter(encounter_id: StringName) -> void:
	if multiplayer.is_server() and encounters[encounter_id].activate_authoritatively():
		print("[LEVEL1] Encounter activated: %s" % encounter_id)


func _on_encounter_completed(encounter_id: StringName) -> void:
	print("[LEVEL1] Encounter completed: %s" % encounter_id)


func _on_jabba_trigger(_player: PrototypePlayer) -> void:
	if multiplayer.is_server() and not jabba.health.is_dead:
		runner.start_sequence(&"jabba_prefight")


func _on_gameplay_trigger(signal_id: StringName) -> void:
	if signal_id == &"level1_intro_complete":
		_set_checkpoint_authoritatively(&"after_mama")
	elif signal_id == &"jabba_encounter_start":
		jabba.activate_encounter()
		print("[LEVEL1] Jabba encounter activated")


func _on_beat_changed(_index: int) -> void:
	var beat: NarrativeBeat = runner.current_beat()
	if beat is DialogueBeat:
		dialogue_box.show_dialogue(beat as DialogueBeat)
	else:
		dialogue_box.hide_dialogue()
	if beat is CharacterPresentationBeat:
		var presentation := beat as CharacterPresentationBeat
		if presentation.character_id == &"mama_kuo":
			if presentation.visible: mama.show_presentation()
			else: mama.hide_presentation()
			mama.set_facing(presentation.facing)
			mama.set_telepathic_style(presentation.telepathic_style)
	if beat is CameraBeat:
		_apply_camera_beat(beat as CameraBeat)


func _on_sequence_ended(_sequence_id: StringName) -> void:
	dialogue_box.hide_dialogue()
	mama.hide_presentation()


func _apply_camera_beat(beat: CameraBeat) -> void:
	var player := _spawned_players.get(multiplayer.get_unique_id()) as PrototypePlayer
	if player == null: return
	if beat.restore_local_player: player.restore_camera_focus()
	elif beat.focus_character_id == &"mama_kuo": player.focus_camera_on(mama.global_position)
	elif beat.focus_character_id == &"jabba": player.focus_camera_on(jabba.global_position)


func _set_checkpoint_authoritatively(new_checkpoint: StringName) -> void:
	if multiplayer.is_server() and checkpoint_id != new_checkpoint:
		_replicate_checkpoint.rpc(new_checkpoint)


@rpc("authority", "call_local", "reliable")
func _replicate_checkpoint(new_checkpoint: StringName) -> void:
	checkpoint_id = new_checkpoint
	print("[LEVEL1] Checkpoint reached: %s" % checkpoint_id)


func _handle_both_downed_reset() -> void:
	if _both_down_reset_pending or not CombatTestRoom.should_reset_encounter(_spawned_players.values()): return
	_both_down_reset_pending = true
	for player: PrototypePlayer in _spawned_players.values():
		player.reset_encounter_authoritatively(_checkpoint_spawn(player.peer_id))
	for region: EncounterRegion in encounters.values():
		region.reset_authoritatively()
	if jabba.encounter_active and not jabba.health.is_dead:
		jabba.reset_authoritatively()
	_both_down_reset_pending = false
	print("[LEVEL1] Both-down reset checkpoint=%s" % checkpoint_id)


func _checkpoint_spawn(peer_id: int) -> Vector2:
	var offset := 0.0 if peer_id == NetworkConstants.HOST_PEER_ID else 110.0
	if checkpoint_id == &"pre_jabba": return Vector2(5250.0 + offset, 390.0)
	if checkpoint_id == &"after_mama": return Vector2(1050.0 + offset, 390.0)
	return Vector2(320.0 + offset, 390.0)


func _on_slice_complete_trigger(_player: PrototypePlayer) -> void:
	if multiplayer.is_server() and jabba.health.is_dead:
		_replicate_slice_complete.rpc()


@rpc("authority", "call_local", "reliable")
func _replicate_slice_complete() -> void:
	if slice_complete:
		return
	slice_complete = true
	for player: Node in get_node("Players").get_children():
		if player is PrototypePlayer:
			player.play_victory_presentation()
	print("[LEVEL1] LEVEL 1 PROTOTYPE COMPLETE")


func activate_pre_jabba_checkpoint() -> void:
	_set_checkpoint_authoritatively(&"pre_jabba")


func _refresh_debug() -> void:
	if not is_instance_valid(debug_label): return
	var encounter_bits: Array[String] = []
	for encounter_id: StringName in encounters:
		var region: EncounterRegion = encounters[encounter_id]
		encounter_bits.append("%s:%s/%s" % [encounter_id, region.is_active, region.is_completed])
	debug_label.text = "Checkpoint: %s | Players: %d\nEncounters: %s\nNarrative: %s | Jabba: active=%s dead=%s | Complete=%s" % [checkpoint_id, _spawned_players.size(), ", ".join(encounter_bits), runner.debug_state().sequence_id, jabba.encounter_active, jabba.health.is_dead, slice_complete]


## Controlled progression smoke for the real two-process Level 1 scene. It
## uses the same public level ownership boundaries as play, but kills enemies
## directly after activation so this network test remains deterministic rather
## than attempting to balance a full boss fight in CI.
func _run_level_smoke(delta: float) -> void:
	if not multiplayer.is_server() or _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_level_smoke_elapsed += delta
	if _level_smoke_step == 0 and _level_smoke_elapsed >= 0.5:
		_level_smoke_step = 1
		runner.start_sequence(&"level1_intro")
		print("[LEVEL1] Smoke intro started")
	elif _level_smoke_step == 1 and _level_smoke_elapsed >= 1.8:
		_level_smoke_step = 2
		runner.request_advance()
	elif _level_smoke_step == 2 and _level_smoke_elapsed >= 3.0:
		_level_smoke_step = 3
		runner.request_advance()
	elif _level_smoke_step == 3 and _level_smoke_elapsed >= 4.2:
		_level_smoke_step = 4
		runner.request_advance()
	elif _level_smoke_step == 4 and _level_smoke_elapsed >= 5.4:
		_level_smoke_step = 5
		runner.request_advance()
	elif _level_smoke_step == 5 and _level_smoke_elapsed >= 6.1:
		_level_smoke_step = 6
		_activate_encounter(&"fast")
		_damage_encounter_for_smoke(&"fast")
	elif _level_smoke_step == 6 and _level_smoke_elapsed >= 6.8:
		_level_smoke_step = 7
		_activate_encounter(&"tank")
		_damage_encounter_for_smoke(&"tank")
	elif _level_smoke_step == 7 and _level_smoke_elapsed >= 7.5:
		_level_smoke_step = 8
		_activate_encounter(&"mixed")
		_damage_encounter_for_smoke(&"mixed")
	elif _level_smoke_step == 8 and _level_smoke_elapsed >= 8.2:
		_level_smoke_step = 9
		_activate_encounter(&"ranged")
		_damage_encounter_for_smoke(&"ranged")
	elif _level_smoke_step == 9 and _level_smoke_elapsed >= 8.9:
		_level_smoke_step = 10
		_activate_encounter(&"mixed_ranged")
		_damage_encounter_for_smoke(&"mixed_ranged")
	elif _level_smoke_step == 10 and _level_smoke_elapsed >= 9.6:
		_level_smoke_step = 11
		_set_checkpoint_authoritatively(&"pre_jabba")
		runner.start_sequence(&"jabba_prefight")
		print("[LEVEL1] Smoke Jabba pre-fight started")
	elif _level_smoke_step == 11 and _level_smoke_elapsed >= 11.0:
		_level_smoke_step = 12
		runner.request_advance()
	elif _level_smoke_step == 12 and _level_smoke_elapsed >= 12.4:
		_level_smoke_step = 13
		runner.request_advance()
	elif _level_smoke_step == 13 and _level_smoke_elapsed >= 14.5:
		_level_smoke_step = 14
		if jabba.encounter_active:
			jabba.health.receive_authoritative_damage(float(jabba.health.max_health()))
			print("[LEVEL1] Smoke Jabba defeated")
	elif _level_smoke_step == 14 and _level_smoke_elapsed >= 15.7:
		_level_smoke_step = 15
		_replicate_slice_complete.rpc()


func _damage_encounter_for_smoke(encounter_id: StringName) -> void:
	for enemy: StandardEnemy in encounters[encounter_id].enemies():
		var health := enemy.get("health") as EnemyHealthComponent
		if health != null:
			health.receive_authoritative_damage(float(health.max_health()))
