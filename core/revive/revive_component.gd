class_name ReviveComponent
extends Node

signal channel_changed(target_peer_id: int, progress: float, channeling: bool)

var tuning: ReviveTuning
var target_peer_id: int = 0
var progress: float = 0.0
var is_channeling: bool = false


func configure(new_tuning: ReviveTuning) -> void:
	tuning = new_tuning
	reset()


func begin_or_continue(candidate: PrototypePlayer, target: PrototypePlayer, holding: bool, delta: float) -> bool:
	if not holding or not is_valid_pair(candidate, target):
		reset()
		return false
	target_peer_id = target.peer_id
	is_channeling = true
	progress = minf(progress + delta, tuning.channel_duration)
	channel_changed.emit(target_peer_id, progress, true)
	return progress >= tuning.channel_duration


func reset() -> void:
	if target_peer_id != 0 or not is_zero_approx(progress) or is_channeling:
		target_peer_id = 0
		progress = 0.0
		is_channeling = false
		channel_changed.emit(0, 0.0, false)


func apply_replicated_state(new_target_peer_id: int, new_progress: float, new_channeling: bool) -> void:
	target_peer_id = new_target_peer_id
	progress = new_progress
	is_channeling = new_channeling
	channel_changed.emit(target_peer_id, progress, is_channeling)


func cancel_if_target(disconnected_peer_id: int) -> void:
	if target_peer_id == disconnected_peer_id:
		reset()


func progress_fraction() -> float:
	return progress / tuning.channel_duration if tuning != null and tuning.channel_duration > 0.0 else 0.0


func is_valid_pair(reviver: PrototypePlayer, target: PrototypePlayer) -> bool:
	return reviver != null \
		and target != null \
		and tuning != null \
		and reviver != target \
		and not reviver.is_downed() \
		and target.is_downed() \
		and reviver.global_position.distance_to(target.global_position) <= tuning.range
