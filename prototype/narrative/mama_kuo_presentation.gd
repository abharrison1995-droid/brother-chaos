class_name MamaKuoPresentation
extends Node2D

## Pure presentation entity for Mama Kuo. Narrative/sequence logic never
## depends on this node's sprite frames or animation state (Phase 12 brief
## items 9/23) — NarrativeSequenceRunner does not even reference this class;
## the room translates CharacterPresentationBeat data into calls here.
const SPRITE_SHEET_PATH: String = "res://assets/sprites/mama_kuo_master_spritesheet_128x128.png"
const SPRITE_CELL_SIZE: int = 128
const IDLE_FRAME_COUNT: int = 8
const IDLE_FPS: float = 6.0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _telepathic_indicator: Label = $TelepathicIndicator


func _ready() -> void:
	_setup_sprite()
	set_telepathic_style(false)
	hide()


func _setup_sprite() -> void:
	if _sprite == null:
		return
	var texture: Texture2D = load(SPRITE_SHEET_PATH) as Texture2D
	if texture == null:
		return
	var frames := SpriteFrames.new()
	if not frames.has_animation("idle"):
		frames.add_animation("idle")
	frames.set_animation_speed("idle", IDLE_FPS)
	frames.set_animation_loop("idle", true)
	for column in range(IDLE_FRAME_COUNT):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(column * SPRITE_CELL_SIZE, 0, SPRITE_CELL_SIZE, SPRITE_CELL_SIZE)
		frames.add_frame("idle", atlas)
	_sprite.sprite_frames = frames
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
