class_name Level1IntroRoom
extends MovementTestRoom

## Human/manual test scene for the Phase 12 narrative foundation, and the
## reusable staging ground for the real future Level 1 introduction (Phase
## 12 brief items 42/43). Reuses MovementTestRoom's two-player host/client
## spawn machinery untouched; adds only narrative wiring on top of it.
const LEVEL1_INTRO_SEQUENCE: NarrativeSequence = preload("res://data/narrative/level1_intro_sequence.tres")

@onready var _runner: NarrativeSequenceRunner = $NarrativeSequenceRunner
@onready var _mama: MamaKuoPresentation = $MamaKuo
@onready var _dialogue_box: DialogueBox = $CanvasLayer/DialogueBox
@onready var _narrative_debug_label: Label = $CanvasLayer/NarrativeDebugLabel
@onready var _trigger: NarrativeTriggerArea = $IntroTrigger

var _intro_smoke: bool = false
var _intro_smoke_elapsed: float = 0.0
var _intro_smoke_positioned: bool = false
var _intro_smoke_host_advance_1_done: bool = false
var _intro_smoke_client_advance_done: bool = false
var _intro_smoke_host_advance_2_done: bool = false
var _intro_smoke_host_advance_3_done: bool = false
var _intro_smoke_host_advance_4_done: bool = false
var _intro_smoke_restart_attempted: bool = false


func _ready() -> void:
	super()
	_runner.register_sequence(LEVEL1_INTRO_SEQUENCE)
	_runner.sequence_started.connect(_on_sequence_started)
	_runner.beat_changed.connect(_on_beat_changed)
	_runner.sequence_ended.connect(_on_sequence_ended)
	_runner.control_lock_changed.connect(_on_control_lock_changed)
	_runner.gameplay_trigger_fired.connect(_on_gameplay_trigger_fired)
	_dialogue_box.advance_requested.connect(_runner.request_advance)
	_trigger.player_entered.connect(_on_trigger_entered)
	_intro_smoke = OS.get_cmdline_user_args().has("--narrative-intro-smoke")


func _process(_delta: float) -> void:
	_refresh_narrative_debug_label()


func _physics_process(delta: float) -> void:
	if _intro_smoke:
		_run_intro_smoke(delta)


func _on_trigger_entered(_player: PrototypePlayer) -> void:
	if multiplayer.is_server():
		_runner.start_sequence(&"level1_intro")


func _on_sequence_started(sequence_id: StringName) -> void:
	print("[NARRATIVE] Sequence started: %s" % sequence_id)


func _on_beat_changed(beat_index: int) -> void:
	var beat: NarrativeBeat = _runner.current_beat()
	print("[NARRATIVE] Beat changed: index=%d type=%s" % [beat_index, NarrativeSequenceRunner._beat_type_name(beat)])
	if beat is DialogueBeat:
		var dialogue: DialogueBeat = beat as DialogueBeat
		_dialogue_box.show_dialogue(dialogue)
		if dialogue.telepathic:
			print("[NARRATIVE] Dialogue telepathic: recipient=%s" % dialogue.telepathic_recipient)
	else:
		_dialogue_box.hide_dialogue()
	if beat is CharacterPresentationBeat:
		_apply_character_presentation(beat as CharacterPresentationBeat)
	elif beat is CameraBeat:
		_apply_camera_beat(beat as CameraBeat)


func _on_control_lock_changed(locked: bool) -> void:
	print("[NARRATIVE] Control lock: %s" % locked)


func _on_sequence_ended(sequence_id: StringName) -> void:
	_dialogue_box.hide_dialogue()
	_mama.hide_presentation()
	print("[NARRATIVE] Sequence ended: %s" % sequence_id)


func _on_gameplay_trigger_fired(signal_id: StringName) -> void:
	print("[NARRATIVE] Gameplay trigger fired: %s" % signal_id)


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


func _local_player() -> PrototypePlayer:
	return _spawned_players.get(multiplayer.get_unique_id())


func _refresh_narrative_debug_label() -> void:
	var state: Dictionary = _runner.debug_state()
	_narrative_debug_label.text = "Narrative active: %s\nSequence: %s\nBeat: %d / %d\nBeat type: %s\nSpeaker: %s\nControl locked: %s\nAuthority: %s\nMinimum time remaining: %.1f" % [
		state.active,
		state.sequence_id,
		state.beat_index + 1,
		state.beat_count,
		state.beat_type,
		state.speaker,
		state.control_locked,
		state.authority,
		state.min_time_remaining,
	]


## Scripted, deterministic two-player narrative smoke test driving the
## sequence past every dialogue beat with a mix of host- and client-issued
## advance requests (TEST-N500-506); see run_local_session_check.sh.
func _run_intro_smoke(delta: float) -> void:
	# Only the initial handshake needs both players present; once the
	# timeline has started, host-side steps must keep firing even if the
	# client disconnects mid-sequence (TEST-N507 safe-disconnect coverage).
	if not _intro_smoke_positioned and _spawned_players.size() != NetworkConstants.MAX_PLAYERS:
		return
	_intro_smoke_elapsed += delta
	if multiplayer.is_server() and not _intro_smoke_positioned and _intro_smoke_elapsed >= 0.5:
		_intro_smoke_positioned = true
		var host_player: PrototypePlayer = _spawned_players.get(NetworkConstants.HOST_PEER_ID)
		if host_player != null:
			host_player.global_position = _trigger.global_position
		print("[NARRATIVE] Intro smoke: host walked into trigger")
	if multiplayer.is_server() and not _intro_smoke_host_advance_1_done and _intro_smoke_elapsed >= 1.7:
		_intro_smoke_host_advance_1_done = true
		_runner.request_advance()
		print("[NARRATIVE] Intro smoke: host advance 1 requested")
	if not multiplayer.is_server() and not _intro_smoke_client_advance_done and _intro_smoke_elapsed >= 2.9:
		_intro_smoke_client_advance_done = true
		_runner.request_advance()
		print("[NARRATIVE] Intro smoke: client advance requested")
	if multiplayer.is_server() and not _intro_smoke_host_advance_2_done and _intro_smoke_elapsed >= 4.1:
		_intro_smoke_host_advance_2_done = true
		_runner.request_advance()
		print("[NARRATIVE] Intro smoke: host advance 2 requested")
	if multiplayer.is_server() and not _intro_smoke_host_advance_3_done and _intro_smoke_elapsed >= 5.3:
		_intro_smoke_host_advance_3_done = true
		_runner.request_advance()
		print("[NARRATIVE] Intro smoke: host advance 3 requested")
	# A 4th host-only nudge is required to reach the sequence's final,
	# auto-chaining beat whenever the 2.9s client advance never happens (the
	# client disconnected before it fired) - the host must be able to finish
	# the sequence alone (TEST-N507). When the client's advance already fired,
	# the sequence has already completed by 6.5s and this is a harmless no-op.
	if multiplayer.is_server() and not _intro_smoke_host_advance_4_done and _intro_smoke_elapsed >= 6.5:
		_intro_smoke_host_advance_4_done = true
		_runner.request_advance()
		print("[NARRATIVE] Intro smoke: host advance 4 requested")
	if multiplayer.is_server() and not _intro_smoke_restart_attempted and _intro_smoke_elapsed >= 7.7:
		_intro_smoke_restart_attempted = true
		var restarted: bool = _runner.start_sequence(&"level1_intro")
		print("[NARRATIVE] Intro smoke: post-completion restart attempt started=%s" % restarted)
