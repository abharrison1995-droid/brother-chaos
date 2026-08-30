class_name EncounterHealthBar
extends Control

## Presentation-only miniboss HP bar. Reads a target's already-replicated
## EnemyHealthComponent every frame; never mutates it and never drives
## encounter/gameplay logic. Reusable for the future Cat Catcher fight —
## nothing here is Jabba-specific.
@onready var _fill: ProgressBar = $Fill
@onready var _title: Label = $Title

var _health: EnemyHealthComponent


func bind(title_text: String, health: EnemyHealthComponent) -> void:
	_title.text = title_text
	_health = health
	visible = false


func _process(_delta: float) -> void:
	if _health == null:
		visible = false
		return
	if _health.is_dead:
		visible = false
		return
	visible = true
	_fill.max_value = _health.max_health()
	_fill.value = _health.current_health
