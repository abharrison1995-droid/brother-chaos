class_name NarrativeSequenceRunner
extends Node

## Narrowly-scoped, reusable narrative sequence player. It owns only: which
## sequence/beat is active, host-authoritative advancement, one-shot
## completion tracking, and the single gameplay control-lock flag every
## PrototypePlayer checks. It knows nothing about combat, health, quests, or
## networking session lifecycle. See
## docs/architecture/prototype_006_narrative_sequences.md.

signal sequence_started(sequence_id: StringName)
signal beat_changed(beat_index: int)
signal sequence_ended(sequence_id: StringName)
signal control_lock_changed(locked: bool)
signal gameplay_trigger_fired(signal_id: StringName)

var active_sequence_id: StringName = StringName()
var current_beat_index: int = -1
var control_locked: bool = false

var _registry: Dictionary[StringName, NarrativeSequence] = {}
var _completed_sequences: Dictionary[StringName, bool] = {}
var _beat_elapsed: float = 0.0


func register_sequence(sequence: NarrativeSequence) -> void:
	if sequence == null or sequence.sequence_id == StringName():
		return
	_registry[sequence.sequence_id] = sequence


func is_sequence_registered(sequence_id: StringName) -> bool:
	return _registry.has(sequence_id)


func is_sequence_completed(sequence_id: StringName) -> bool:
	return _completed_sequences.get(sequence_id, false)


func is_active() -> bool:
	return active_sequence_id != StringName()


func current_beat() -> NarrativeBeat:
	var sequence: NarrativeSequence = _registry.get(active_sequence_id)
	if sequence == null or current_beat_index < 0 or current_beat_index >= sequence.beats.size():
		return null
	return sequence.beats[current_beat_index]


func beat_count(sequence_id: StringName) -> int:
	var sequence: NarrativeSequence = _registry.get(sequence_id)
	return sequence.beats.size() if sequence != null else 0


## Host-authoritative entry point. Callers (e.g. a NarrativeTriggerArea) must
## still be host to reach here in practice, but this also self-guards so a
## stray client call can never forge a sequence start.
func start_sequence(sequence_id: StringName) -> bool:
	if not multiplayer.is_server():
		return false
	if is_active():
		return false
	if is_sequence_completed(sequence_id):
		return false
	if not _registry.has(sequence_id):
		return false
	_replicate_sequence_state.rpc(sequence_id, 0)
	return true


## Either player may call this (TEST-522); only the host actually decides
## whether the current beat may advance (TEST-523/524).
func request_advance() -> void:
	if multiplayer.is_server():
		_try_advance()
	else:
		_request_advance.rpc_id(NetworkConstants.HOST_PEER_ID)


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	_beat_elapsed += delta
	if not multiplayer.is_server():
		return
	var beat: NarrativeBeat = current_beat()
	if beat is WaitBeat and _beat_elapsed >= (beat as WaitBeat).duration:
		_try_advance()


@rpc("any_peer", "reliable")
func _request_advance() -> void:
	if not multiplayer.is_server():
		return
	_try_advance()


func _try_advance() -> void:
	if not is_active():
		return
	var beat: NarrativeBeat = current_beat()
	if beat is DialogueBeat and _beat_elapsed < (beat as DialogueBeat).minimum_display_time:
		return
	var sequence: NarrativeSequence = _registry[active_sequence_id]
	var next_index: int = current_beat_index + 1
	if next_index >= sequence.beats.size():
		_end_sequence()
		return
	_replicate_sequence_state.rpc(active_sequence_id, next_index)


func _end_sequence() -> void:
	var finished_id: StringName = active_sequence_id
	_completed_sequences[finished_id] = true
	_replicate_sequence_end.rpc(finished_id)


@rpc("authority", "call_local", "reliable")
func _replicate_sequence_state(sequence_id: StringName, beat_index: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	var was_inactive: bool = not is_active()
	active_sequence_id = sequence_id
	current_beat_index = beat_index
	_beat_elapsed = 0.0
	if was_inactive:
		sequence_started.emit(sequence_id)
	beat_changed.emit(beat_index)
	_apply_beat(current_beat())
	# Non-dialogue, non-wait beats (Control/CharacterPresentation/Camera/
	# GameplayTrigger) carry no player-facing wait condition, so the host
	# chains straight into the next beat in the same tick.
	if multiplayer.is_server() and _beat_auto_advances(current_beat()):
		_try_advance()


@rpc("authority", "call_local", "reliable")
func _replicate_sequence_end(sequence_id: StringName) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != NetworkConstants.HOST_PEER_ID:
		return
	active_sequence_id = StringName()
	current_beat_index = -1
	_beat_elapsed = 0.0
	# Force-restore control on sequence end even if an author forgot a
	# closing ControlBeat (Phase 12 brief item 19 safety net).
	_set_control_lock(false)
	sequence_ended.emit(sequence_id)


func _apply_beat(beat: NarrativeBeat) -> void:
	if beat is ControlBeat:
		_set_control_lock(not (beat as ControlBeat).gameplay_control_enabled)
	elif beat is GameplayTriggerBeat:
		gameplay_trigger_fired.emit((beat as GameplayTriggerBeat).signal_id)
	# DialogueBeat/CharacterPresentationBeat/CameraBeat/WaitBeat carry no
	# runner-owned side effect; rooms/UI react to beat_changed and inspect
	# current_beat() themselves (presentation must not drive gameplay logic,
	# and this runner must not import concrete presentation node types).


func _set_control_lock(locked: bool) -> void:
	if control_locked == locked:
		return
	control_locked = locked
	for node: Node in get_tree().get_nodes_in_group(&"session_players"):
		var player := node as PrototypePlayer
		if player == null:
			continue
		player.set_narrative_control_locked(locked)
		if locked and multiplayer.is_server():
			player.cancel_transient_actions_for_narrative_lock()
	control_lock_changed.emit(locked)


func is_control_locked() -> bool:
	return control_locked


func debug_state() -> Dictionary:
	var beat: NarrativeBeat = current_beat()
	var min_remaining: float = 0.0
	var speaker: String = ""
	if beat is DialogueBeat:
		min_remaining = maxf(0.0, (beat as DialogueBeat).minimum_display_time - _beat_elapsed)
		speaker = (beat as DialogueBeat).speaker_name
	return {
		"active": is_active(),
		"sequence_id": String(active_sequence_id),
		"beat_index": current_beat_index,
		"beat_count": beat_count(active_sequence_id),
		"beat_type": _beat_type_name(beat),
		"speaker": speaker,
		"control_locked": control_locked,
		"authority": "HOST" if multiplayer.is_server() else "CLIENT",
		"min_time_remaining": min_remaining,
	}


static func _beat_auto_advances(beat: NarrativeBeat) -> bool:
	return beat != null and not (beat is DialogueBeat) and not (beat is WaitBeat)


static func _beat_type_name(beat: NarrativeBeat) -> String:
	if beat is DialogueBeat:
		return "Dialogue"
	if beat is WaitBeat:
		return "Wait"
	if beat is ControlBeat:
		return "Control"
	if beat is CharacterPresentationBeat:
		return "CharacterPresentation"
	if beat is CameraBeat:
		return "Camera"
	if beat is GameplayTriggerBeat:
		return "GameplayTrigger"
	return ""
