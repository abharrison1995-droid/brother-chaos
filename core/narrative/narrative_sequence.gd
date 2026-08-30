class_name NarrativeSequence
extends Resource

## An ordered, data-driven list of beats. Story content (Level 1's Mama Kuo
## RSPCA introduction, later Jabba beats) lives in .tres resources built from
## this and NarrativeBeat subtypes; none of it is hard-coded in GDScript.
@export var sequence_id: StringName = StringName()
@export var beats: Array[NarrativeBeat] = []

## When true (the default), NarrativeSequenceRunner will not let this
## sequence start again once it has completed once this session (Phase 12
## brief item 27). This is a runtime, in-memory flag only — no save data.
@export var one_shot: bool = true
