class_name GameplayTriggerBeat
extends NarrativeBeat

## Narrow, generic "sequence finished -> a gameplay system may proceed"
## signal (e.g. unlock a door, mark an intro complete, allow a later
## encounter to begin). It carries only an id; it implements no gameplay
## itself, so Phase 13's Jabba pre-fight can reuse this same beat type.
@export var signal_id: StringName = StringName()
