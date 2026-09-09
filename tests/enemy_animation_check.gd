extends SceneTree
const DIRECTORY: String = "res://assets/sprite-cleanup/enemies-v2/"
var failed: int = 0
var passed: int = 0

func _initialize() -> void:
	for identity: String in ["scrapper_noir", "siam_bruiser", "biscuit_spitter", "jabba"]:
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(DIRECTORY + identity + "-animations.png"))
		_check(image.get_size() == Vector2i(1536, 640), identity + " sheet dimensions")
		_check(image.detect_alpha() != Image.ALPHA_NONE, identity + " actual alpha transparency")
		var matte_pixels: int = 0
		var clipped: int = 0
		var opaque_pixels: int = 0
		for y: int in range(image.get_height()):
			for x: int in range(image.get_width()):
				var c: Color = image.get_pixel(x, y)
				if c.a < 0.1: continue
				opaque_pixels += 1
				if minf(c.r, c.b) - c.g >= 0.065 and c.g < 0.22: matte_pixels += 1
				if x % 128 == 0 or x % 128 == 127 or y % 128 == 0 or y % 128 == 127: clipped += 1
		_check(opaque_pixels > 1000 and clipped == 0, identity + " visible art with cell-edge padding")
		_check(matte_pixels == 0, identity + " no magenta matte pixels")
		for row: int in range(5):
			var hashes: Dictionary[int, bool] = {}
			for frame: int in range(12):
				var cell: Image = image.get_region(Rect2i(frame * 128, row * 128, 128, 128))
				hashes[hash(cell.get_data())] = true
			_check(hashes.size() >= 4, identity + " actual pose variation row %d (%d unique)" % [row, hashes.size()])
		var frames := load(DIRECTORY + identity + "-animations.tres") as SpriteFrames
		for animation: StringName in [&"idle", &"walk", &"attack", &"hurt", &"dead"]:
			_check(frames != null and frames.get_frame_count(animation) == 12 and frames.get_animation_loop(animation) == (animation in [&"idle", &"walk"]), identity + " loadable loop: " + animation)
			if frames == null: continue
			var atlas := frames.get_frame_texture(animation, 11) as AtlasTexture
			_check(atlas != null and atlas.region == Rect2(1408, ([&"idle", &"walk", &"attack", &"hurt", &"dead"].find(animation)) * 128, 128, 128), identity + " final atlas cell: " + animation)
	print("[ANIMATION] %d passed, %d failed" % [passed, failed])
	quit(failed)

func _check(condition: bool, description: String) -> void:
	if condition: passed += 1
	else: failed += 1
	print("[ANIMATION] %s %s" % ["PASS" if condition else "FAIL", description])

