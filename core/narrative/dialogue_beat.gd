class_name DialogueBeat
extends NarrativeBeat

## One line of data-driven dialogue. Story content lives entirely here, in
## .tres resources, never hard-coded inside NarrativeSequenceRunner or room
## scripts (Phase 12 brief item 26).
@export var speaker_id: StringName = StringName()
@export var speaker_name: String = ""
@export_multiline var text: String = ""

## Optional presentation reference. Never read by gameplay/sequencing logic —
## the runner does not know this field exists; only dialogue UI touches it.
@export var portrait: Texture2D

## True when this line is telepathic. `telepathic_recipient` names who it is
## directed at (e.g. &"void") so presentation can make that explicit; both
## players still see the same dialogue (Phase 12 brief items 2/10).
@export var telepathic: bool = false
@export var telepathic_recipient: StringName = StringName()

## Advance is rejected by the host until this many seconds have shown the
## beat, even though either player may request it (TEST-520/521). 0 = no
## minimum. Prototype-tunable, not locked canon.
@export var minimum_display_time: float = 0.0
