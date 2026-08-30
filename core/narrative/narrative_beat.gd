class_name NarrativeBeat
extends Resource

## Base type for one atomic step in a NarrativeSequence. Concrete beats
## (DialogueBeat, WaitBeat, ControlBeat, CharacterPresentationBeat, CameraBeat,
## GameplayTriggerBeat) subclass this. NarrativeSequenceRunner dispatches on
## `is`/`as` type checks against these subclasses, never on a string tag, so
## there is no separate generic scripting/interpreter layer to maintain.
## See docs/architecture/prototype_006_narrative_sequences.md.
@export var debug_label: String = ""
