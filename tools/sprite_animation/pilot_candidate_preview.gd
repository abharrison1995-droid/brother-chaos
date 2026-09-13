extends SceneTree
## Isolated candidate preview. Argument: metadata JSON path; append --check for CI.
var metadata: Dictionary
var sprite: Sprite2D
var label: Label
var elapsed := 0.0
var checking := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	checking = "--check" in args
	var json_path := ""
	for arg in args:
		if not arg.begins_with("--"):
			json_path = arg
			break
	if json_path.is_empty():
		push_error("metadata JSON path required")
		quit(2)
		return
	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		push_error("cannot open metadata: " + json_path)
		quit(2)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_error("invalid metadata JSON")
		quit(2)
		return
	metadata = parsed
	if not _validate_metadata():
		quit(2)
		return
	var atlas_path := json_path.get_base_dir() + "/" + str(metadata.clip_id) + "-sheet.png"
	var image := Image.load_from_file(ProjectSettings.globalize_path(atlas_path))
	if image == null:
		push_error("cannot load atlas: " + atlas_path)
		quit(2)
		return
	if image.get_width() != int(metadata.cell_size) * int(metadata.columns) or image.get_height() != int(metadata.cell_size) * int(metadata.rows):
		push_error("atlas dimensions do not match metadata")
		quit(2)
		return
	sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = false
	sprite.region_enabled = true
	var floor_position := Vector2(400, 400)
	sprite.position = floor_position - Vector2(metadata.output_ground[0], metadata.output_ground[1])
	root.add_child(sprite)
	var floor := Line2D.new()
	floor.points = PackedVector2Array([Vector2(0, floor_position.y), Vector2(800, floor_position.y)])
	floor.width = 2.0
	floor.default_color = Color("d5a45e")
	root.add_child(floor)
	label = Label.new()
	label.position = Vector2(16, 16)
	root.add_child(label)
	if checking or DisplayServer.get_name() == "headless":
		_update_frame(float(metadata.trim_duration))
		print("[PILOT PREVIEW CHECK] clip=%s frames=%d last_region=%s duration=%.3f" % [metadata.clip_id, metadata.frames.size(), sprite.region_rect, metadata.trim_duration])
		quit(0)

func _validate_metadata() -> bool:
	for key in ["clip_id", "cell_size", "columns", "rows", "fps", "trim_start", "trim_duration", "contact_timestamp", "timing_seconds", "output_ground", "frames"]:
		if not metadata.has(key):
			push_error("metadata missing: " + key)
			return false
	if not metadata.frames is Array:
		push_error("frames must be an array")
		return false
	var count: int = metadata.frames.size()
	for field in ["cell_size", "columns", "rows"]:
		var dimension := float(metadata[field])
		if not is_finite(dimension) or dimension <= 0 or int(dimension) != dimension:
			push_error("invalid positive integer dimension: " + field)
			return false
	var capacity: int = int(metadata.columns) * int(metadata.rows)
	if count <= 0 or count > capacity or not is_finite(float(metadata.trim_duration)) or float(metadata.trim_duration) <= 0.0 or not is_finite(float(metadata.trim_start)) or not is_finite(float(metadata.fps)) or float(metadata.fps) <= 0.0:
		push_error("invalid frame count, atlas capacity, fps, or duration")
		return false
	var is_loop := bool(metadata.get("loop", false))
	if is_loop:
		if metadata.timing_seconds != null or metadata.contact_timestamp != null:
			push_error("looping clips must not declare attack timing or contact")
			return false
	else:
		if not metadata.timing_seconds is Dictionary:
			push_error("timing_seconds must be an object")
			return false
		for field in ["startup", "active", "recovery", "contact"]:
			if not metadata.timing_seconds.has(field) or not is_finite(float(metadata.timing_seconds[field])) or float(metadata.timing_seconds[field]) < 0.0:
				push_error("invalid timing field: " + field)
				return false
		if abs(float(metadata.timing_seconds.startup) + float(metadata.timing_seconds.active) + float(metadata.timing_seconds.recovery) - float(metadata.trim_duration)) > 0.02 or float(metadata.timing_seconds.contact) < float(metadata.timing_seconds.startup) or float(metadata.timing_seconds.contact) > float(metadata.timing_seconds.startup) + float(metadata.timing_seconds.active):
			push_error("timing phases or contact are outside clip")
			return false
		if not metadata.has("contact_timestamp") or not is_finite(float(metadata.contact_timestamp)) or abs(float(metadata.contact_timestamp) - float(metadata.trim_start) - float(metadata.timing_seconds.contact)) > 0.02:
			push_error("invalid contact timestamp")
			return false
	if not metadata.output_ground is Array or metadata.output_ground.size() != 2 or not is_finite(float(metadata.output_ground[0])) or not is_finite(float(metadata.output_ground[1])) or float(metadata.output_ground[0]) < 0.0 or float(metadata.output_ground[1]) < 0.0 or float(metadata.output_ground[0]) > float(metadata.cell_size) or float(metadata.output_ground[1]) > float(metadata.cell_size):
		push_error("invalid output ground")
		return false
	for i in range(count):
		if not metadata.frames[i] is Dictionary or not metadata.frames[i].has("frame") or not metadata.frames[i].has("clip_time") or int(metadata.frames[i].frame) != i or not is_finite(float(metadata.frames[i].clip_time)) or abs(float(metadata.frames[i].clip_time) - float(i) * float(metadata.trim_duration) / float(count)) > 0.02:
			push_error("invalid frame timing at index %d" % i)
			return false
	var last := count - 1
	var expected_rect := Vector2(last % int(metadata.columns), last / int(metadata.columns)) * int(metadata.cell_size)
	if expected_rect.x < 0 or expected_rect.y < 0:
		push_error("invalid last frame atlas coordinate")
		return false
	return true

func _process(delta: float) -> bool:
	if sprite == null:
		return true
	elapsed = fmod(elapsed + delta, float(metadata.trim_duration))
	_update_frame(elapsed)
	if Input.is_key_pressed(KEY_ESCAPE):
		quit(0)
	return true

func _update_frame(time: float) -> void:
	var count: int = metadata.frames.size()
	var duration: float = float(metadata.trim_duration)
	var index: int = mini(int(floor(clampf(time, 0.0, duration) / duration * count)), count - 1)
	var cell: int = int(metadata.cell_size)
	var columns: int = int(metadata.columns)
	sprite.region_rect = Rect2((index % columns) * cell, (index / columns) * cell, cell, cell)
	if bool(metadata.get("loop", false)):
		label.text = "%s  loop  elapsed=%.3f" % [metadata.clip_id, time]
		return
	var startup: float = float(metadata.timing_seconds.startup)
	var active: float = float(metadata.timing_seconds.active)
	var phase := "recovery"
	if time < startup: phase = "startup"
	elif time < startup + active: phase = "active"
	label.text = "%s  phase=%s  elapsed=%.3f  contact=%.3f" % [metadata.clip_id, phase, time, float(metadata.contact_timestamp) - float(metadata.trim_start)]
