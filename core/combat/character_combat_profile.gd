class_name CharacterCombatProfile
extends Resource

## Shared combat execution reads this typed resource for every ordinary attack.
@export var character_id: StringName
@export var grounded_combo: Array[AttackData] = []
@export var upperclaw: AttackData
@export var aerial_normal: AttackData
@export var slam: AttackData
