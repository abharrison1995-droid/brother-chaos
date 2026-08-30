class_name ControlBeat
extends NarrativeBeat

## Restricts or restores ordinary player control for the duration of the
## sequence that follows, until the next ControlBeat says otherwise (or the
## sequence ends, which always force-restores control as a safety net).
@export var gameplay_control_enabled: bool = true
