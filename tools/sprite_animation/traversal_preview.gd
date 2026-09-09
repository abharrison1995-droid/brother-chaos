extends Node2D
const CLIPS: Array[StringName] = [&"jump", &"fall", &"landing", &"dash"]
var _clip: StringName = &"jump"
var _paused: bool = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo: return
	if event.keycode >= KEY_1 and event.keycode <= KEY_4:
		_clip = CLIPS[event.keycode - KEY_1]
		_play()
	elif event.keycode == KEY_SPACE:
		_play()
	elif event.keycode == KEY_ENTER:
		_paused = not _paused
		for sprite: AnimatedSprite2D in [$Butters, $Void]:
			if _paused: sprite.pause()
			else: sprite.play()

func _play() -> void:
	_paused = false
	for sprite: AnimatedSprite2D in [$Butters, $Void]:
		sprite.stop()
		sprite.play(_clip)
