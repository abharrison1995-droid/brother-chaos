class_name WaitBeat
extends NarrativeBeat

## Host-timed pause with no player input required to end it. Unlike a
## DialogueBeat's minimum_display_time (which still needs an advance
## request), a WaitBeat auto-advances once `duration` elapses.
@export var duration: float = 0.5
