class_name HitRegistry
extends RefCounted

## Per-activation duplicate-hit protection. Future multi-hit attacks can opt
## into a different registry policy without weakening ordinary melee strikes.
var _activation_id: int = -1
var _target_ids: Dictionary[int, bool] = {}


func begin_activation(activation_id: int) -> void:
	if activation_id == _activation_id:
		return
	_activation_id = activation_id
	_target_ids.clear()


func register_once(target: Object) -> bool:
	var target_id: int = target.get_instance_id()
	if _target_ids.has(target_id):
		return false
	_target_ids[target_id] = true
	return true
