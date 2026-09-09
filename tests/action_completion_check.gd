extends SceneTree
const DIRECTORY: String = "res://assets/sprite-cleanup/action-completion-v1/"
var failed: int = 0
var passed: int = 0
func _initialize() -> void:
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY+"clips.json"))
	for identity: String in definitions:
		var definition: Dictionary = definitions[identity]
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(DIRECTORY+identity+"-animations.png"))
		check(image != null and image.get_size() == Vector2i(1536,128*definition.clips.size()), identity+" atlas dimensions")
		if image == null: continue
		check(image.detect_alpha() != Image.ALPHA_NONE,identity+" alpha transparency")
		var matte: int = 0
		var edges: int = 0
		for y: int in range(image.get_height()):
			for x: int in range(image.get_width()):
				var c: Color = image.get_pixel(x,y)
				if c.a < .1: continue
				if minf(c.r,c.b)-c.g > .28: matte += 1
				if x%128 in [0,127] or y%128 in [0,127]: edges += 1
		check(matte == 0,identity+" no matte fringes")
		check(edges == 0,identity+" frame padding")
		var frames := load(DIRECTORY+identity+"-animations.tres") as SpriteFrames
		check(frames != null and frames.get_animation_names().size() == definition.clips.size(),identity+" resource has ten clips")
		for row: int in range(definition.clips.size()):
			var clip: String = definition.clips[row]
			var hashes: Dictionary = {}
			var visibility_valid: bool = true
			var strip: Image = Image.load_from_file(ProjectSettings.globalize_path(DIRECTORY+identity+"-"+clip+".png"))
			check(strip != null and strip.get_size() == Vector2i(1536,128),identity+" strip "+clip)
			for frame: int in range(12):
				var cell: Image = image.get_region(Rect2i(frame*128,row*128,128,128))
				hashes[hash(cell.get_data())] = true
				var empty_expected: bool = (clip == "appear" and frame == 0) or (clip == "disappear" and frame == 11)
				if cell.get_used_rect().has_area() == empty_expected: visibility_valid = false
			check(visibility_valid,identity+" visibility "+clip)
			check(hashes.size() >= 4,identity+" distinct poses "+clip)
			if frames != null:
				check(frames.get_frame_count(clip) == 12 and frames.get_animation_loop(clip) == definition.loops[row] and frames.get_animation_speed(clip) == definition.fps[row],identity+" playback "+clip)
				var atlas := frames.get_frame_texture(clip,11) as AtlasTexture
				check(atlas != null and atlas.region == Rect2(1408,row*128,128,128),identity+" final atlas cell "+clip)
	print("[STORY ANIMATION] %d passed, %d failed" % [passed,failed])
	quit(failed)
func check(condition: bool, description: String) -> void:
	if condition: passed += 1
	else:
		failed += 1
		push_error(description)


