class_name EnemySpriteSetup
extends RefCounted

## Shared, data-driven master-spritesheet loader for standard enemy archetypes.
## Mirrors PrototypePlayer's own sprite-cell convention (128x128 cells) so the
## same art pipeline serves players and enemies. Never referenced by gameplay
## logic — only by each archetype's own presentation code.
const CELL_SIZE: int = 128


static func build(profile: EnemyProfile) -> SpriteFrames:
	if profile != null and not profile.approved_sprite_id.is_empty():
		return ApprovedSpriteLibrary.frames(profile.approved_sprite_id)
	var sf := SpriteFrames.new()
	if profile == null or profile.sprite_sheet_path.is_empty():
		return sf
	var texture: Texture2D = load(profile.sprite_sheet_path) as Texture2D
	if texture == null:
		return sf
	_add_anim(sf, texture, "idle", profile.sprite_idle_row, profile.sprite_idle_frames, 6.0, true)
	_add_anim(sf, texture, "walk", profile.sprite_walk_row, profile.sprite_walk_frames, 12.0, true)
	_add_anim(sf, texture, "attack", profile.sprite_attack_row, profile.sprite_attack_frames, 14.0, false)
	_add_anim(sf, texture, "hurt", profile.sprite_hurt_row, profile.sprite_hurt_frames, 10.0, false)
	_add_anim(sf, texture, "dead", profile.sprite_dead_row, profile.sprite_dead_frames, 8.0, false)
	return sf


## Single-animation variant for small standalone presentations (e.g. a
## projectile) that do not need a full per-state animation set.
static func build_single(sheet_path: String, row: int, frame_count: int, fps: float, loop: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sheet_path.is_empty():
		return sf
	var texture: Texture2D = load(sheet_path) as Texture2D
	if texture == null:
		return sf
	_add_anim(sf, texture, "default", row, frame_count, fps, loop)
	return sf


static func _add_anim(sf: SpriteFrames, texture: Texture2D, anim_name: String, row: int, frame_count: int, fps: float, loop: bool) -> void:
	if frame_count <= 0:
		return
	if not sf.has_animation(anim_name):
		sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for col: int in range(frame_count):
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = texture
		atlas_tex.region = Rect2(col * CELL_SIZE, row * CELL_SIZE, CELL_SIZE, CELL_SIZE)
		sf.add_frame(anim_name, atlas_tex)
