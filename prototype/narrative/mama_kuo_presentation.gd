class_name MamaKuoPresentation
extends Node2D

## Pure presentation entity for Mama Kuo. Narrative/sequence logic never
## depends on this node's sprite frames or animation state (Phase 12 brief
## items 9/23) — NarrativeSequenceRunner does not even reference this class;
## the room translates CharacterPresentationBeat data into calls here.

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _telepathic_indicator: Label = $TelepathicIndicator


func _ready() -> void:
	_setup_sprite()
	set_telepathic_style(false)
	hide()


func _setup_sprite() -> void:
	if _sprite == null:
		return
	_sprite.sprite_frames = ApprovedSpriteLibrary.frames(&"mama_kuo")
	_sprite.play("idle")


func show_presentation() -> void:
	show()


func hide_presentation() -> void:
	hide()


func is_showing() -> bool:
	return visible


func set_facing(direction: float) -> void:
	if _sprite != null and direction != 0.0:
		_sprite.flip_h = direction < 0.0


func set_telepathic_style(enabled: bool) -> void:
	if _telepathic_indicator != null:
		_telepathic_indicator.visible = enabled
	if _sprite != null:
		_sprite.modulate = Color(0.75, 0.65, 1.0, 1.0) if enabled else Color.WHITE
		_sprite.play(&"telepathy" if enabled else &"idle")


func play_presentation(animation: StringName) -> void:
	if _sprite != null and _sprite.sprite_frames.has_animation(animation):
		_sprite.play(animation)

