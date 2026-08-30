class_name DialogueBox
extends CanvasLayer

## Prototype dialogue UI. Presentation only — it never advances a beat on
## its own authority, only requests advancement (Phase 12 brief item 14/15).
signal advance_requested

@onready var _panel: Panel = $Panel
@onready var _speaker_label: Label = $Panel/SpeakerLabel
@onready var _text_label: Label = $Panel/TextLabel
@onready var _telepathic_label: Label = $Panel/TelepathicLabel
@onready var _advance_button: Button = $Panel/AdvanceButton


func _ready() -> void:
	hide()
	_advance_button.pressed.connect(_on_advance_pressed)


func show_dialogue(beat: DialogueBeat) -> void:
	if beat == null:
		hide_dialogue()
		return
	_speaker_label.text = beat.speaker_name
	_text_label.text = beat.text
	_telepathic_label.visible = beat.telepathic
	if beat.telepathic:
		_telepathic_label.text = "TELEPATHIC -> %s" % String(beat.telepathic_recipient).capitalize() if beat.telepathic_recipient != StringName() else "TELEPATHIC"
	show()


func hide_dialogue() -> void:
	hide()


func _on_advance_pressed() -> void:
	advance_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"dialogue_advance"):
		advance_requested.emit()
		get_viewport().set_input_as_handled()
