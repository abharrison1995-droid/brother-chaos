extends Node2D
var _running: bool = false
var _paused: bool = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_SPACE:
		_running = not _running
		_apply()
	elif event.keycode == KEY_ENTER:
		_paused = not _paused
		_apply()

func _apply() -> void:
	for sprite: AnimatedSprite2D in [$Butters, $Void]:
		sprite.play(&"run" if _running else &"idle")
		if _paused: sprite.pause()
