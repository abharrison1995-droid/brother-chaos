extends Control

func _ready() -> void:
	# Preserve command-line test launches through the normal main scene.
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--host" or argument.begins_with("--join="):
			get_tree().change_scene_to_file.call_deferred("res://prototype/rooms/level1_vertical_slice.tscn")
			return
	var background := ColorRect.new()
	background.color = Color("101c30")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 520
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	var title := Label.new()
	title.text = "BROTHER CHAOS"
	title.add_theme_font_size_override("font_size", 46)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "LEVEL 1  /  THE POSSESSED TOWN\nMake your way to the RSPCA facility."
	column.add_child(subtitle)
	var host := Button.new()
	host.text = "Host LAN game • Butters"
	host.custom_minimum_size.y = 48
	column.add_child(host)
	var address := LineEdit.new()
	address.placeholder_text = "Host IP address (same Wi-Fi)"
	address.text = "127.0.0.1"
	column.add_child(address)
	var join := Button.new()
	join.text = "Join LAN game • Void"
	join.custom_minimum_size.y = 48
	column.add_child(join)
	var note := Label.new()
	note.text = "For two computers: enter the host's LAN IP.\nFor two windows on this computer: use 127.0.0.1.\nKeyboard prototype • Dialogue and layout are editable."
	column.add_child(note)
	host.pressed.connect(func() -> void: _launch(""))
	join.pressed.connect(func() -> void:
		if address.text.strip_edges().is_empty():
			note.text = "Enter the host's IP address first."
		else:
			_launch(address.text.strip_edges()))
	host.grab_focus()

func _launch(address: String) -> void:
	get_tree().set_meta(&"town_join_address", address)
	get_tree().change_scene_to_file("res://prototype/rooms/level1_vertical_slice.tscn")
