class_name CatCatcherPresentation
extends Node2D
## Canonical visual actor for future story/encounter placement; contains no boss AI.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	sprite.sprite_frames = ApprovedSpriteLibrary.frames(&"cat_catcher")
	sprite.play(&"idle")

func play_presentation(animation: StringName) -> void:
	if sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)

func set_facing(direction: float) -> void:
	if direction != 0.0: sprite.flip_h = direction < 0.0
