class_name ApprovedSpriteLibrary
extends RefCounted
## Canonical artwork; all active actions use the new sprite sets.
const ROOT: String = "res://assets/sprite-cleanup/"
const CHARACTERS: Dictionary = {
	&"scrapper_noir": "enemies-v2/scrapper_noir-animations.tres",
	&"siam_bruiser": "enemies-v2/siam_bruiser-animations.tres",
	&"biscuit_spitter": "enemies-v2/biscuit_spitter-animations.tres",
	&"jabba": "enemies-v2/jabba-animations.tres",
	&"mama_kuo": "mama-kuo-v3/mama_kuo-animations.tres",
	&"cat_catcher": "characters-v2/cat_catcher-animations.tres",
	&"biscuit_projectile": "action-completion-v1/biscuit_projectile-animations.tres",
}

static func frames(character: StringName) -> SpriteFrames:
	assert(CHARACTERS.has(character), "Unknown approved sprite identity")
	var result: SpriteFrames = (load(ROOT + CHARACTERS[character]) as SpriteFrames).duplicate() as SpriteFrames
	if character == &"jabba":
		copy_clip(result,result,&"attack",&"slam")
		overlay(result,load(ROOT+"action-completion-v1/jabba-animations.tres") as SpriteFrames)
	return result

static func copy_clip(target: SpriteFrames, source: SpriteFrames, clip: StringName, renamed: StringName = &"") -> void:
	var name: StringName = clip if renamed.is_empty() else renamed
	if target.has_animation(name): target.remove_animation(name)
	target.add_animation(name)
	target.set_animation_speed(name, source.get_animation_speed(clip))
	target.set_animation_loop(name, source.get_animation_loop(clip))
	for i: int in range(source.get_frame_count(clip)):
		target.add_frame(name,source.get_frame_texture(clip,i),source.get_frame_duration(clip,i))

static func overlay(target: SpriteFrames, source: SpriteFrames) -> void:
	for clip: StringName in source.get_animation_names():
		copy_clip(target,source,clip)

static func apply_player(target: SpriteFrames, character: String) -> void:
	overlay(target,load(ROOT+"animation-v1/"+character+"-locomotion.tres") as SpriteFrames)
	overlay(target,load(ROOT+"animation-v2/"+character+"-traversal.tres") as SpriteFrames)
	overlay(target,load(ROOT+"action-completion-v1/"+character+"-animations.tres") as SpriteFrames)

static func align_feet(sprite: AnimatedSprite2D, floor_y: float, legacy_y: float) -> void:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame) as AtlasTexture
	var approved: bool = texture != null and texture.atlas.resource_path.begins_with(ROOT)
	# Approved cells have their ground line at y=108, 44 pixels below their centre.
	sprite.position.y = floor_y-44.0*sprite.scale.y if approved else legacy_y
