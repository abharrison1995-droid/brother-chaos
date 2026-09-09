extends Node
## Local HUD and cosmetic dressing. Gameplay stays in Level1VerticalSlice.
const POSSESSION: Script = preload("res://prototype/enemies/possession_visual.gd")
var _room: Level1VerticalSlice
var _heading: Label
var _health: Label
var _hint: Label
var _backdrop: ColorRect
var _show_help: bool = false

func _ready() -> void:
	_room = get_parent() as Level1VerticalSlice
	set_process(false)
	await _room.ready
	_room.get_node("SectionLabels").hide()
	_room.get_node("CanvasLayer/Status").hide()
	_room.debug_label.hide()
	_room.jabba_health_bar.set_process(false)
	_room.jabba_health_bar.position = Vector2(800, 80)
	for enemy: Node in _room.get_node("Enemies").get_children() + [_room.jabba]:
		var label := enemy.get_node_or_null("DebugLabel") as CanvasItem
		if label != null: label.hide()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.08, 0.13, 0.86)
	backdrop.size = Vector2(1152, 198)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(backdrop)
	_backdrop = backdrop
	_room.jabba_health_bar.reparent(canvas)
	_heading = _label(canvas, Vector2(24, 18), 23)
	_health = _label(canvas, Vector2(24, 78), 17)
	_hint = _label(canvas, Vector2(24, 122), 15)
	var back := Button.new()
	back.text = "Leave level"
	back.position = Vector2(1030, 20)
	canvas.add_child(back)
	back.pressed.connect(func() -> void:
		NetworkSession.shutdown()
		get_tree().change_scene_to_file("res://prototype/rooms/town_menu.tscn"))
	var help := Button.new()
	help.text = "Controls"
	help.position = Vector2(940, 20)
	canvas.add_child(help)
	help.pressed.connect(func() -> void: _show_help = not _show_help)
	for enemy: Node in _room.get_node("Enemies").get_children():
		var effect := Node2D.new()
		effect.set_script(POSSESSION)
		enemy.add_child(effect)
	_add_sign(Vector2(350, 294), "OLD TOWN", 22)
	_add_sign(Vector2(3200, 294), "HIGH STREET", 22)
	_add_sign(Vector2(5060, 190), "RSPCA  →", 24)
	_add_sign(Vector2(5470, 78), "RSPCA  /  ANIMAL CARE", 26)
	_add_sign(Vector2(6240, 113), "HOLDING WING", 18)
	set_process(true)

func _label(parent: Node, at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("e2e7d6"))
	label.add_theme_color_override("font_shadow_color", Color("101c30"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label

func _add_sign(at: Vector2, words: String, size: int) -> void:
	_label(_room, at, size).text = words

func _process(_delta: float) -> void:
	var local: PrototypePlayer
	var lines: PackedStringArray = []
	for node: Node in _room.get_node("Players").get_children():
		var player := node as PrototypePlayer
		if player == null:
			continue
		player.get_node("DebugLabel").hide()
		player.get_node("BodyVisual").hide()
		if player.is_locally_controlled():
			local = player
		lines.append("%s  %d/%d%s" % [player.character_id.capitalize(), player.health.current_health, player.health.max_health(), "  DOWNED — hold E nearby to revive" if player.is_downed() else ""])
	_health.text = "\n".join(lines)
	_hint.visible = _show_help or (local != null and local.revive.is_channeling)
	_backdrop.size.y = 174 if _hint.visible else 120
	_room.jabba_health_bar.visible = _room.jabba.encounter_active and not _room.jabba.health.is_dead
	var boss_fill := _room.jabba_health_bar.get_node("Fill") as ProgressBar
	boss_fill.max_value = _room.jabba.health.max_health()
	boss_fill.value = _room.jabba.health.current_health
	if not NetworkSession.is_active():
		_heading.text = "Connection ended\nReturn to the menu to start a new session."
		return
	if local == null:
		_heading.text = "Connecting to town…"
		return
	var x: float = local.global_position.x
	var area: String = "OLD TOWN" if x < 1700 else ("ROOFTOP LANE" if x < 2950 else ("HIGH STREET" if x < 4300 else ("FACILITY APPROACH" if x < 5400 else "RSPCA • HOLDING WING")))
	var objective: String = "Fight through the possessed cats. Reach the RSPCA facility."
	if x >= 5400:
		objective = "Defeat Jabba and reach the far end of the holding wing."
	if _room.slice_complete:
		objective = "LEVEL 1 COMPLETE • The next chapter awaits your design."
	_heading.text = "%s\n%s" % [area, objective]
	_hint.text = "A/D move • Shift sprint • Space jump/double jump • K dash • J attack • ↑+J Upperclaw • ↓+J aerial slam"
	if local.revive.is_channeling:
		_hint.text = "Reviving brother… %d%%" % int(local.revive.progress_fraction() * 100)
	elif NetworkSession.player_count() < 2:
		_health.text += "\nLAN host ready • Waiting for your brother"
