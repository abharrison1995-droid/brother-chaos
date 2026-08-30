class_name CameraBeat
extends NarrativeBeat

## Minimal sequence-level camera hook. Each device keeps its own local
## camera (Phase 12 brief item 21) — this never names or moves a single
## shared Camera2D. `focus_character_id` is a semantic id (e.g. &"mama_kuo")
## that the room resolves to a local presentation node's position; the beat
## itself carries no world coordinates.
@export var focus_character_id: StringName = StringName()
@export var restore_local_player: bool = false
