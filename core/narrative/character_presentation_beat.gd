class_name CharacterPresentationBeat
extends NarrativeBeat

## Semantic presentation instruction for a narrative character (e.g. Mama
## Kuo). Rooms translate `character_id`/`animation_name` into whatever
## concrete presentation node they own; this beat never touches sprite
## frames/atlas indexes directly (Phase 12 brief item 23).
@export var character_id: StringName = StringName()
@export var visible: bool = true
@export var animation_name: StringName = StringName()

## Facing direction hint: -1.0 / 1.0, or 0.0 for "leave as-is".
@export var facing: float = 0.0

## Simple placeholder screen-space treatment distinguishing telepathic
## presence; not final VFX (Phase 12 brief item 10).
@export var telepathic_style: bool = false
